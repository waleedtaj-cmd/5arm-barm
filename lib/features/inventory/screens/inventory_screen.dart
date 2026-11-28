import 'package:material_ui/material_ui.dart';
import '../../../core/localization/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/inventory_provider.dart';
import '../../../models/product.dart';
import '../../../core/config/app_config.dart';
import 'add_product_screen.dart';

class InventoryScreen extends ConsumerWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inventory = ref.watch(inventoryProvider);
    final search = ref.watch(inventorySearchProvider).trim().toLowerCase();
    final filter = ref.watch(inventoryStockFilterProvider);
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'Inventory'))),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            onChanged: (value) => ref.read(inventorySearchProvider.notifier).state = value,
            decoration: InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: tr(context, 'Search by name, barcode or category'),
              border: OutlineInputBorder(),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(children: [
            _FilterChip(label: tr(context, 'All items'), value: 'all', selected: filter, onSelected: (v) => ref.read(inventoryStockFilterProvider.notifier).state = v),
            _FilterChip(label: tr(context, 'Low stock'), value: 'low', selected: filter, onSelected: (v) => ref.read(inventoryStockFilterProvider.notifier).state = v),
            _FilterChip(label: tr(context, 'Out of stock'), value: 'out', selected: filter, onSelected: (v) => ref.read(inventoryStockFilterProvider.notifier).state = v),
          ]),
        ),
        Expanded(child: inventory.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text(tr(context, 'Could not load inventory: $e'))),
          data: (products) {
            final visible = products.where((p) {
              final matchesText = search.isEmpty ||
                p.name.toLowerCase().contains(search) ||
                p.barcode.toLowerCase().contains(search) ||
                p.category.toLowerCase().contains(search);
              final matchesStock = filter == 'low'
                ? p.quantity > 0 && p.quantity <= AppConfig.lowStockThreshold
                : filter == 'out' ? p.quantity == 0 : true;
              return matchesText && matchesStock;
            }).toList();
            if (visible.isEmpty) {
              return Center(child: Text(products.isEmpty ? tr(context, 'No products yet. Add your first product.') : tr(context, 'No matching products')));
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: visible.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) => _ProductCard(product: visible[index]),
            );
          },
        )),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddProductScreen())),
        icon: const Icon(Icons.add),
        label: Text(tr(context, 'Add product')),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label, value, selected;
  final ValueChanged<String> onSelected;
  const _FilterChip({required this.label, required this.value, required this.selected, required this.onSelected});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 6),
    child: ChoiceChip(label: Text(label), selected: selected == value, onSelected: (_) => onSelected(value)),
  );
}

class _ProductCard extends ConsumerWidget {
  final Product product;
  const _ProductCard({required this.product});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final out = product.quantity == 0;
    final low = product.quantity > 0 && product.quantity <= AppConfig.lowStockThreshold;
    final color = out ? Colors.red : low ? Colors.orange : Colors.green;
    final barcodeLabel = product.barcode.startsWith('MANUAL-') ? tr(context, 'No barcode') : product.barcode;
    return Card(child: ListTile(
      leading: CircleAvatar(backgroundColor: color.withValues(alpha: .12), child: Icon(Icons.inventory_2, color: color)),
      title: Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(tr(context, '${product.category} • $barcodeLabel\n${AppConfig.formatMoney(product.price)}  |  Stock: ${product.quantity}'), maxLines: 2, overflow: TextOverflow.ellipsis),
      isThreeLine: true,
      trailing: PopupMenuButton<String>(
        onSelected: (value) async {
          if (value == 'edit') {
            await Navigator.push(context, MaterialPageRoute(builder: (_) => AddProductScreen(existingProduct: product)));
          } else if (value == 'delete' && product.id != null) {
            final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
              title: Text(tr(context, 'Delete product?')),
              content: Text(tr(context, 'Delete "${product.name}" from inventory?')),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr(context, 'Cancel'))),
                FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr(context, 'Delete'))),
              ],
            ));
            if (ok == true) await ref.read(inventoryProvider.notifier).deleteProduct(product.id!);
          }
        },
        itemBuilder: (_) => [
          PopupMenuItem(value: 'edit', child: Text(tr(context, 'Edit'))),
          PopupMenuItem(value: 'delete', child: Text(tr(context, 'Delete'))),
        ],
      ),
    ));
  }
}
