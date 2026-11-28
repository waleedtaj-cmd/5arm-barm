import 'package:material_ui/material_ui.dart';
import '../../../core/localization/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:uuid/uuid.dart';
import '../providers/inventory_provider.dart';
import '../../../models/product.dart';
import '../../../core/config/app_config.dart';

class AddProductScreen extends ConsumerStatefulWidget {
  final Product? existingProduct;
  const AddProductScreen({super.key, this.existingProduct});

  @override
  ConsumerState<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends ConsumerState<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _barcodeController = TextEditingController();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _costPriceController = TextEditingController();
  final _categoryController = TextEditingController(text: 'General');
  final _quantityController = TextEditingController();

  MobileScannerController? _scannerController;
  bool _isScanning = false;
  bool _isSaving = false;

  bool get isEditing => widget.existingProduct != null;

  @override
  void initState() {
    super.initState();
    if (isEditing) {
      final p = widget.existingProduct!;
      _barcodeController.text = p.barcode;
      _nameController.text = p.name;
      _priceController.text = p.price.toString();
      _costPriceController.text = p.costPrice.toString();
      _categoryController.text = p.category;
      _quantityController.text = p.quantity.toString();
    }
  }

  @override
  void dispose() {
    _scannerController?.dispose();
    _barcodeController.dispose();
    _nameController.dispose();
    _priceController.dispose();
    _costPriceController.dispose();
    _categoryController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  void _toggleScanner() {
    if (_isScanning) {
      _scannerController?.dispose();
      _scannerController = null;
      setState(() => _isScanning = false);
    } else {
      _scannerController = MobileScannerController(
        detectionSpeed: DetectionSpeed.noDuplicates,
        facing: CameraFacing.back,
        torchEnabled: false,
      );
      setState(() => _isScanning = true);
    }
  }

  void _onBarcodeDetected(BarcodeCapture capture) {
    final barcode = capture.barcodes.firstOrNull?.rawValue;
    if (barcode != null && barcode.isNotEmpty) {
      _scannerController?.dispose();
      _scannerController = null;
      setState(() {
        _barcodeController.text = barcode;
        _isScanning = false;
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;
    setState(() => _isSaving = true);
    try {
      final product = Product(
        id: widget.existingProduct?.id,
        barcode: _barcodeController.text.trim().isEmpty
            ? 'MANUAL-${const Uuid().v4()}'
            : _barcodeController.text.trim(),
        name: _nameController.text.trim(),
        price: double.parse(_priceController.text.trim()),
        costPrice: double.tryParse(_costPriceController.text.trim()) ?? 0,
        category: _categoryController.text.trim().isEmpty ? 'General' : _categoryController.text.trim(),
        quantity: int.parse(_quantityController.text.trim()),
      );
      if (isEditing) {
        await ref.read(inventoryProvider.notifier).updateProduct(product);
      } else {
        await ref.read(inventoryProvider.notifier).addProduct(product);
      }
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr(context, 'Could not save product: $error')), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, isEditing ? 'Edit Product' : 'Add Product'))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Barcode field ──────────────────────────
              Text(tr(context, 'Barcode (optional)'),
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _barcodeController,
                      decoration: InputDecoration(
                        hintText: tr(context, 'Leave empty if no barcode'),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        prefixIcon: const Icon(Icons.qr_code),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: _toggleScanner,
                    child: Icon(
                      _isScanning ? Icons.close : Icons.qr_code_scanner,
                    ),
                  ),
                ],
              ),

              // ── Scanner view ──────────────────────────
              if (_isScanning) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    height: 220,
                    child: _scannerController == null
                        ? const Center(child: CircularProgressIndicator())
                        : MobileScanner(
                            controller: _scannerController!,
                            onDetect: _onBarcodeDetected,
                            errorBuilder: (context, error) {
                              return Container(
                                color: Colors.black,
                                child: Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.error,
                                        color: Colors.red,
                                        size: 40,
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        tr(context, error.errorDetails?.message ??
                                            'Camera error. Check permissions.'),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 13,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                      const SizedBox(height: 12),
                                      ElevatedButton(
                                        onPressed: () {
                                          _scannerController?.dispose();
                                          _scannerController =
                                              MobileScannerController(
                                                detectionSpeed:
                                                    DetectionSpeed.noDuplicates,
                                                facing: CameraFacing.back,
                                              );
                                          setState(() {});
                                        },
                                        child: Text(tr(context, 'Retry')),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ),
                const SizedBox(height: 4),
                Center(
                  child: Text(tr(context, 'Point camera at barcode'),
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // ── Name field ────────────────────────────
              Text(tr(context, 'Product Name'),
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  hintText: tr(context, 'e.g. Coca Cola 500ml'),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  prefixIcon: const Icon(Icons.label),
                ),
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),

              const SizedBox(height: 16),

              Text(tr(context, 'Cost price (optional)'), style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              TextFormField(controller: _costPriceController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(hintText: tr(context, '0.00')), validator: (v) { if (v == null || v.trim().isEmpty) return null; final n = double.tryParse(v); return n == null || n < 0 ? tr(context, 'Enter a valid cost') : null; }),
              const SizedBox(height: 16),
              Text(tr(context, 'Category'), style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              TextFormField(controller: _categoryController, decoration: InputDecoration(hintText: tr(context, 'e.g. Grocery'))),
              const SizedBox(height: 16),
              // ── Price & Quantity ──────────────────────
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr(context, 'Price (${AppConfig.currencyCode})'),
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _priceController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            hintText: tr(context, '0.00'),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            prefixIcon: const Icon(Icons.currency_exchange),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Required';
                            if (double.tryParse(v) == null || double.parse(v) < 0) return tr(context, 'Enter a valid price');
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr(context, 'Quantity'),
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _quantityController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            hintText: tr(context, '0'),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            prefixIcon: const Icon(Icons.numbers),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Required';
                            if (int.tryParse(v) == null || int.parse(v) < 0) return tr(context, 'Enter a valid quantity');
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 32),

              // ── Save button ───────────────────────────
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _isSaving ? null : _save,
                  child: _isSaving
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          isEditing ? 'Update Product' : 'Save Product',
                          style: const TextStyle(fontSize: 16),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
