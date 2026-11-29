import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_helper.dart';
import '../../../models/product.dart';
import '../../inventory/providers/inventory_provider.dart';
import '../../bills/providers/bills_provider.dart';

final dashboardSummaryProvider = FutureProvider<Map<String, dynamic>>((ref) {
  ref.watch(inventoryProvider);
  ref.watch(billsProvider);
  return DatabaseHelper.instance.getDashboardSummary();
});

/// Actual sold quantities, joined to the current catalog by barcode.
/// Deleted or unavailable products are never offered as sale shortcuts.
final bestSellersProvider = Provider<AsyncValue<List<Product>>>((ref) {
  final inventory = ref.watch(inventoryProvider);
  final bills = ref.watch(billsProvider);
  return bills.when(
    loading: () => const AsyncLoading(),
    error: (error, stack) => AsyncError(error, stack),
    data: (history) => inventory.whenData((products) {
      final counts = <String, int>{};
      for (final bill in history) {
        for (final item in bill.items) {
          counts.update(
            item.barcode,
            (v) => v + item.quantity,
            ifAbsent: () => item.quantity,
          );
        }
      }
      final ranked =
          products
              .where((p) => p.quantity > 0 && (counts[p.barcode] ?? 0) > 0)
              .toList()
            ..sort((a, b) {
              final byCount = counts[b.barcode]!.compareTo(counts[a.barcode]!);
              return byCount == 0 ? a.name.compareTo(b.name) : byCount;
            });
      return ranked.take(6).toList();
    }),
  );
});
