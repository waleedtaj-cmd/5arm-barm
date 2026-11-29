import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/providers/app_providers.dart';
import '../../../shared/widgets/pos_widgets.dart';
import '../../inventory/providers/inventory_provider.dart';
import '../../bills/providers/bills_provider.dart';
import '../providers/dashboard_provider.dart';
import '../../settings/providers/store_identity_provider.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(dashboardSummaryProvider);
    final best = ref.watch(bestSellersProvider);
    final storeName = ref.watch(storeDisplayNameProvider);
    void go(int index) => ref.read(navIndexProvider.notifier).state = index;
    return Scaffold(
      appBar: AppBar(
        title: Tooltip(
          message: storeName,
          child: Text(
            storeName,
            key: const ValueKey('dashboard-store-name'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        actions: [
          IconButton(
            tooltip: context.tr('settings'),
            onPressed: () => go(4),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(inventoryProvider);
          ref.invalidate(billsProvider);
          ref.invalidate(dashboardSummaryProvider);
          await ref.read(dashboardSummaryProvider.future);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('today'),
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(context.tr('offline')),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => go(2),
                      icon: const Icon(Icons.add_shopping_cart),
                      label: Text(context.tr('startSale')),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            summary.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => LoadError(
                onRetry: () => ref.invalidate(dashboardSummaryProvider),
              ),
              data: (m) => LayoutBuilder(
                builder: (context, c) {
                  final width = (c.maxWidth - 12) / 2;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _Metric(
                        width: width,
                        title: context.tr('sales'),
                        value: AppConfig.formatMoney(m['sales'] as num),
                        icon: Icons.payments_outlined,
                      ),
                      _Metric(
                        width: width,
                        title: context.tr('billCount'),
                        value: '${m['bills']}',
                        icon: Icons.receipt_long_outlined,
                        onTap: () => go(3),
                      ),
                      _Metric(
                        width: c.maxWidth,
                        title: context.tr('profit'),
                        value: AppConfig.formatMoney(m['profit'] as num),
                        icon: Icons.trending_up,
                      ),
                      _Metric(
                        width: width,
                        title: context.tr('low'),
                        value: '${m['lowStock']}',
                        icon: Icons.warning_amber_rounded,
                        onTap: () {
                          ref
                                  .read(inventoryStockFilterProvider.notifier)
                                  .state =
                              'low';
                          go(1);
                        },
                      ),
                      _Metric(
                        width: width,
                        title: context.tr('out'),
                        value: '${m['outOfStock']}',
                        icon: Icons.inventory_2_outlined,
                        onTap: () {
                          ref
                                  .read(inventoryStockFilterProvider.notifier)
                                  .state =
                              'out';
                          go(1);
                        },
                      ),
                    ],
                  );
                },
              ),
            ),
            SectionTitle(context.tr('quick')),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.inventory_2_outlined),
                  label: Text(context.tr('inventory')),
                  onPressed: () => go(1),
                ),
                ActionChip(
                  avatar: const Icon(Icons.warning_amber),
                  label: Text(context.tr('low')),
                  onPressed: () {
                    ref.read(inventoryStockFilterProvider.notifier).state =
                        'low';
                    go(1);
                  },
                ),
                ActionChip(
                  avatar: const Icon(Icons.remove_shopping_cart_outlined),
                  label: Text(context.tr('out')),
                  onPressed: () {
                    ref.read(inventoryStockFilterProvider.notifier).state =
                        'out';
                    go(1);
                  },
                ),
              ],
            ),
            SectionTitle(context.tr('best'), subtitle: context.tr('bestHint')),
            best.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => LoadError(
                onRetry: () {
                  ref.invalidate(inventoryProvider);
                  ref.invalidate(billsProvider);
                },
              ),
              data: (products) => products.isEmpty
                  ? Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(context.tr('noBest')),
                      ),
                    )
                  : Column(
                      children: products
                          .map(
                            (p) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Card(
                                child: ListTile(
                                  leading: const Icon(Icons.sell_outlined),
                                  title: Text(p.name),
                                  subtitle: Text(
                                    '${context.strings.category(p.category)} • ${context.tr('stock')}: ${p.quantity}',
                                  ),
                                  trailing: Text(
                                    AppConfig.formatMoney(p.price),
                                  ),
                                  onTap: () => go(2),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final double width;
  final String title, value;
  final IconData icon;
  final VoidCallback? onTap;
  const _Metric({
    required this.width,
    required this.title,
    required this.value,
    required this.icon,
    this.onTap,
  });
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 12),
              Text(title, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 4),
              Text(
                value,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
