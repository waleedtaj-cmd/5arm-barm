import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../models/product.dart';
import '../../../shared/widgets/pos_widgets.dart';
import '../../inventory/providers/inventory_provider.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../providers/billing_provider.dart';

class ProductCatalog extends ConsumerStatefulWidget {
  final Future<void> Function(Product) onAdd;
  final bool enabled;
  const ProductCatalog({super.key, required this.onAdd, required this.enabled});
  @override
  ConsumerState<ProductCatalog> createState() => _ProductCatalogState();
}

class _ProductCatalogState extends ConsumerState<ProductCatalog> {
  String _search = '';
  String? _category;
  @override
  Widget build(BuildContext context) {
    final inventory = ref.watch(inventoryProvider);
    final best = ref.watch(bestSellersProvider).asData?.value ?? <Product>[];
    ref.watch(cartProvider);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => FocusManager.instance.primaryFocus?.unfocus(),
            onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: context.tr('searchProducts'),
            ),
          ),
        ),
        Expanded(
          child: inventory.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) =>
                LoadError(onRetry: () => ref.invalidate(inventoryProvider)),
            data: (products) {
              final categories =
                  products.map((p) => p.category).toSet().toList()..sort();
              final selected = categories.contains(_category)
                  ? _category
                  : null;
              final visible = products
                  .where(
                    (p) =>
                        (selected == null || p.category == selected) &&
                        (p.name.toLowerCase().contains(_search) ||
                            p.barcode.toLowerCase().contains(_search) ||
                            p.category.toLowerCase().contains(_search) ||
                            context.strings
                                .category(p.category)
                                .contains(_search)),
                  )
                  .toList();
              if (products.isEmpty) {
                return EmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: context.tr('noProducts'),
                  message: context.tr('addFirst'),
                );
              }
              return CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 8),
                            child: ChoiceChip(
                              label: Text(context.tr('all')),
                              selected: selected == null,
                              onSelected: (_) =>
                                  setState(() => _category = null),
                            ),
                          ),
                          ...categories.map(
                            (c) => Padding(
                              padding: const EdgeInsetsDirectional.only(end: 8),
                              child: ChoiceChip(
                                label: Text(context.strings.category(c)),
                                selected: selected == c,
                                onSelected: (_) =>
                                    setState(() => _category = c),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_search.isEmpty && selected == null && best.isNotEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SectionTitle(context.tr('best')),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: best
                                  .map(
                                    (p) => ActionChip(
                                      avatar: const Icon(Icons.bolt, size: 18),
                                      label: Text(p.name),
                                      onPressed:
                                          widget.enabled &&
                                              ref
                                                      .read(
                                                        cartProvider.notifier,
                                                      )
                                                      .inCartQty(p.barcode) <
                                                  p.quantity
                                          ? () => widget.onAdd(p)
                                          : null,
                                    ),
                                  )
                                  .toList(),
                            ),
                            const SizedBox(height: 12),
                          ],
                        ),
                      ),
                    ),
                  if (visible.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyState(
                        icon: Icons.search_off,
                        title: context.tr('noMatches'),
                        message: context.tr('trySearch'),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.all(16),
                      sliver: SliverGrid.builder(
                        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 270,
                          mainAxisExtent:
                              210 *
                              math.max(
                                1,
                                MediaQuery.textScalerOf(context).scale(14) / 14,
                              ),
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                        ),
                        itemCount: visible.length,
                        itemBuilder: (context, i) {
                          final p = visible[i];
                          final inCart = ref
                              .read(cartProvider.notifier)
                              .inCartQty(p.barcode);
                          final canAdd = widget.enabled && p.quantity > inCart;
                          return Card(
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: canAdd ? () => widget.onAdd(p) : null,
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.inventory_2_outlined,
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.primary,
                                        ),
                                        const Spacer(),
                                        if (inCart > 0)
                                          Badge(
                                            label: Text('$inCart'),
                                            child: const Icon(
                                              Icons.shopping_bag_outlined,
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      p.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      p.quantity <= 0
                                          ? context.tr('out')
                                          : '${context.tr(p.quantity <= AppConfig.lowStockThreshold ? 'low' : 'available')}: ${p.quantity}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: p.quantity <= 0
                                            ? Theme.of(
                                                context,
                                              ).colorScheme.error
                                            : null,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            AppConfig.formatMoney(p.price),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        Icon(
                                          canAdd
                                              ? Icons.add_circle
                                              : Icons.block,
                                          color: canAdd
                                              ? Theme.of(
                                                  context,
                                                ).colorScheme.primary
                                              : Theme.of(context).disabledColor,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
