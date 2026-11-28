import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/inventory_provider.dart';
import '../../../models/product.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/utils/number_input.dart';
import '../../../shared/widgets/barcode_scanner_screen.dart';
import '../../../shared/widgets/pos_widgets.dart';

class AddProductScreen extends ConsumerStatefulWidget {
  final Product? existingProduct;
  const AddProductScreen({super.key, this.existingProduct});
  @override
  ConsumerState<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends ConsumerState<AddProductScreen> {
  final _form = GlobalKey<FormState>();
  final _barcode = TextEditingController();
  final _name = TextEditingController();
  final _price = TextEditingController();
  final _cost = TextEditingController();
  final _category = TextEditingController();
  final _quantity = TextEditingController();
  bool _saving = false;
  bool get _editing => widget.existingProduct != null;
  @override
  void initState() {
    super.initState();
    final p = widget.existingProduct;
    if (p != null) {
      _barcode.text = p.barcode;
      _name.text = p.name;
      _price.text = '${p.price}';
      _cost.text = '${p.costPrice}';
      _category.text = p.category == 'General' ? '' : p.category;
      _quantity.text = '${p.quantity}';
    }
  }

  @override
  void dispose() {
    for (final c in [_barcode, _name, _price, _cost, _category, _quantity]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _number(String? raw, {bool integer = false, bool optional = false}) {
    final value = normalizeNumber(raw ?? '');
    if (value.isEmpty) {
      return optional ? null : context.tr('required');
    }
    final n = integer ? int.tryParse(value) : double.tryParse(value);
    return n == null || !n.isFinite || n < 0 ? context.tr('validNumber') : null;
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) {
      return;
    }
    setState(() => _saving = true);
    try {
      final product = Product(
        id: widget.existingProduct?.id,
        barcode: _barcode.text.trim(),
        name: _name.text.trim(),
        price: double.parse(normalizeNumber(_price.text)),
        costPrice: double.tryParse(normalizeNumber(_cost.text)) ?? 0,
        category: _category.text.trim().isEmpty
            ? 'General'
            : _category.text.trim(),
        quantity: int.parse(normalizeNumber(_quantity.text)),
      );
      if (_editing) {
        await ref.read(inventoryProvider.notifier).updateProduct(product);
      } else {
        await ref.read(inventoryProvider.notifier).addProduct(product);
      }
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) {
        showMessage(context, context.tr('error'));
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(context.tr(_editing ? 'editProduct' : 'addProduct')),
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _barcode,
                enabled: !_saving,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                  labelText: context.tr('barcode'),
                  hintText: context.tr('scanType'),
                  suffixIcon: IconButton(
                    tooltip: context.tr('scan'),
                    onPressed: _saving
                        ? null
                        : () async {
                            final barcode = await Navigator.push<String>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const BarcodeScannerScreen(),
                              ),
                            );
                            if (mounted && barcode != null) {
                              _barcode.text = barcode;
                            }
                          },
                    icon: const Icon(Icons.qr_code_scanner),
                  ),
                ),
                validator: (v) => v == null || v.trim().isEmpty
                    ? context.tr('required')
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _name,
                enabled: !_saving,
                decoration: InputDecoration(
                  labelText: context.tr('name'),
                  prefixIcon: const Icon(Icons.label_outline),
                ),
                validator: (v) => v == null || v.trim().isEmpty
                    ? context.tr('required')
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _category,
                enabled: !_saving,
                decoration: InputDecoration(
                  labelText: context.tr('category'),
                  hintText: context.tr('general'),
                  prefixIcon: const Icon(Icons.category_outlined),
                ),
              ),
              SectionTitle(context.tr('price')),
              TextFormField(
                controller: _price,
                enabled: !_saving,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: context.tr('price')),
                validator: (v) => _number(v),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _cost,
                enabled: !_saving,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: context.tr('cost')),
                validator: (v) => _number(v, optional: true),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _quantity,
                enabled: !_saving,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: context.tr('quantity')),
                validator: (v) => _number(v, integer: true),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check),
                label: Text(context.tr(_editing ? 'update' : 'save')),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
