import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/pos_widgets.dart';
import '../providers/billing_provider.dart';

class CartPanel extends ConsumerWidget {
  final bool enabled;
  const CartPanel({super.key, required this.enabled});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(cartProvider);
    if (items.isEmpty) {
      return EmptyState(
        icon: Icons.shopping_cart_outlined,
        title: context.tr('emptyCart'),
        message: context.tr('emptyCartHint'),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = items[index];
        final cart = ref.read(cartProvider.notifier);
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      tooltip: context.tr('remove'),
                      onPressed: enabled
                          ? () => cart.removeItem(item.barcode)
                          : null,
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
                Text(
                  '${context.tr('unitPrice')}: ${AppConfig.formatMoney(item.price)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  '${context.tr('stock')}: ${cart.availableStock(item.barcode)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: context.tr('decrease'),
                          onPressed: enabled
                              ? () => cart.decrementItem(item.barcode)
                              : null,
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Text(
                          '${item.quantity}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        IconButton(
                          tooltip: context.tr('increase'),
                          onPressed: !enabled
                              ? null
                              : () async {
                                  try {
                                    final ok = await cart.incrementItem(
                                      item.barcode,
                                    );
                                    if (context.mounted && !ok) {
                                      showMessage(
                                        context,
                                        context.tr('stockLimit'),
                                      );
                                    }
                                  } catch (_) {
                                    if (context.mounted) {
                                      showMessage(context, context.tr('error'));
                                    }
                                  }
                                },
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
                    Text(
                      AppConfig.formatMoney(item.subtotal),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
