import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/inventory_provider.dart';
import '../../../models/product.dart';
import '../../../core/config/app_config.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/pos_widgets.dart';
import 'add_product_screen.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});
  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  String? _category;
  @override
  Widget build(BuildContext context) {
    final inventory = ref.watch(inventoryProvider);
    final search = ref.watch(inventorySearchProvider).trim().toLowerCase();
    final filter = ref.watch(inventoryStockFilterProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('inventory')),
        actions: [
          IconButton(
            tooltip: context.tr('refresh'),
            onPressed: () => ref.invalidate(inventoryProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextFormField(
              initialValue: ref.read(inventorySearchProvider),
              onChanged: (v) =>
                  ref.read(inventorySearchProvider.notifier).state = v,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: context.tr('searchProducts'),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                for (final f in ['all', 'low', 'out'])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(context.tr(f)),
                      selected: filter == f,
                      onSelected: (_) =>
                          ref
                                  .read(inventoryStockFilterProvider.notifier)
                                  .state =
                              f,
                    ),
                  ),
              ],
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
                final category = categories.contains(_category)
                    ? _category
                    : null;
                final visible = products.where((p) {
                  final matchesText =
                      p.name.toLowerCase().contains(search) ||
                      p.barcode.toLowerCase().contains(search) ||
                      context.strings
                          .category(p.category)
                          .toLowerCase()
                          .contains(search);
                  final matchesStock = filter == 'low'
                      ? p.quantity > 0 &&
                            p.quantity <= AppConfig.lowStockThreshold
                      : filter == 'out'
                      ? p.quantity <= 0
                      : true;
                  return matchesText &&
                      matchesStock &&
                      (category == null || p.category == category);
                }).toList();
                return Column(
                  children: [
                    if (categories.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        child: DropdownButtonFormField<String>(
                          key: ValueKey(category),
                          initialValue: category ?? '',
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: context.tr('category'),
                          ),
                          items: [
                            DropdownMenuItem(
                              value: '',
                              child: Text(context.tr('all')),
                            ),
                            ...categories.map(
                              (c) => DropdownMenuItem(
                                value: c,
                                child: Text(context.strings.category(c)),
                              ),
                            ),
                          ],
                          onChanged: (v) =>
                              setState(() => _category = v == '' ? null : v),
                        ),
                      ),
                    Expanded(
                      child: visible.isEmpty
                          ? EmptyState(
                              icon: Icons.inventory_2_outlined,
                              title: context.tr(
                                products.isEmpty ? 'noProducts' : 'noMatches',
                              ),
                              message: context.tr(
                                products.isEmpty ? 'addFirst' : 'trySearch',
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: () async {
                                ref.invalidate(inventoryProvider);
                                await ref.read(inventoryProvider.future);
                              },
                              child: ListView.separated(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  16,
                                  16,
                                  96,
                                ),
                                itemCount: visible.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (_, i) =>
                                    _ProductCard(product: visible[i]),
                              ),
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddProductScreen()),
        ),
        icon: const Icon(Icons.add),
        label: Text(context.tr('addProduct')),
      ),
    );
  }
}

class _ProductCard extends ConsumerWidget {
  final Product product;
  const _ProductCard({required this.product});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = product.quantity <= 0
        ? 'out'
        : product.quantity <= AppConfig.lowStockThreshold
        ? 'low'
        : 'available';
    final scheme = Theme.of(context).colorScheme;
    final color = status == 'out'
        ? scheme.error
        : status == 'low'
        ? (Theme.of(context).brightness == Brightness.light
              ? const Color(0xFF855100)
              : const Color(0xFFFFCB78))
        : scheme.primary;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: color.withValues(alpha: .12),
                  child: Icon(Icons.inventory_2_outlined, color: color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        context.strings.category(product.category),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: context.tr('editProduct'),
                  onSelected: (value) async {
                    if (value == 'edit') {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              AddProductScreen(existingProduct: product),
                        ),
                      );
                    } else if (product.id != null &&
                        await confirmAction(
                          context,
                          context.tr('deleteProduct'),
                          '${product.name}\n${context.tr('deleteHint')}',
                        )) {
                      try {
                        await ref
                            .read(inventoryProvider.notifier)
                            .deleteProduct(product.id!);
                      } catch (_) {
                        if (context.mounted) {
                          showMessage(context, context.tr('error'));
                        }
                      }
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'edit',
                      child: Text(context.tr('edit')),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(context.tr('delete')),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              product.barcode,
              textDirection: TextDirection.ltr,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                Text(
                  AppConfig.formatMoney(product.price),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  '${context.tr(status)}: ${product.quantity}',
                  style: TextStyle(color: color, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
