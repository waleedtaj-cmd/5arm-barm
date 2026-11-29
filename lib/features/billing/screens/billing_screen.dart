import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../providers/billing_provider.dart';
import '../../bills/providers/bills_provider.dart';
import '../../inventory/providers/inventory_provider.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/config/app_config.dart';
import '../../../core/providers/app_providers.dart';
import '../../../models/bill.dart';
import '../../../shared/services/pdf_service.dart';
import 'package:uuid/uuid.dart';

class BillingScreen extends ConsumerStatefulWidget {
  const BillingScreen({super.key});

  @override
  ConsumerState<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends ConsumerState<BillingScreen> {
  bool _isScanning = false;
  bool _isProcessing = false;
  MobileScannerController? _scannerController;
  String? _lastScanned;

  @override
  void dispose() {
    _scannerController?.dispose();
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

  Future<void> _onBarcodeDetected(BarcodeCapture capture) async {
    final barcode = capture.barcodes.firstOrNull?.rawValue;
    if (barcode == null || barcode.isEmpty || barcode == _lastScanned || _isProcessing) return;
    setState(() { _isProcessing = true; _lastScanned = barcode; });
    try {
      final product = await ref.read(inventoryProvider.notifier).getByBarcode(barcode);
      if (!mounted) return;
      if (product == null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Product not found for barcode: $barcode'), backgroundColor: Colors.red));
      } else if (product.quantity <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${product.name} is out of stock'), backgroundColor: Colors.orange));
      } else {
        final added = await ref.read(cartProvider.notifier).addItem(product);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(added ? '${product.name} added to cart' : '${product.name} — maximum stock reached'),
            backgroundColor: added ? Colors.green : Colors.orange,
            duration: const Duration(seconds: 1),
          ));
        }
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Barcode lookup failed: $error'), backgroundColor: Colors.red));
    } finally {
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted) setState(() { _isProcessing = false; _lastScanned = null; });
    }
  }

  Future<void> _checkout() async {
    final items = ref.read(cartProvider);
    if (items.isEmpty || _isProcessing) return;
    setState(() => _isProcessing = true);
    try {
      final subtotal = items.fold<double>(0, (sum, item) => sum + item.subtotal);
      final discountController = TextEditingController(text: '0');
      var discountType = 'fixed';
      var paymentMethod = 'Cash';
      final options = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
          title: const Text('Complete payment'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Subtotal: ${subtotal.toStringAsFixed(2)}'),
            const SizedBox(height: 12),
            TextField(controller: discountController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Discount amount')),
            DropdownButtonFormField<String>(
              initialValue: discountType,
              decoration: const InputDecoration(labelText: 'Discount type'),
              items: const [DropdownMenuItem(value: 'fixed', child: Text('Fixed amount')), DropdownMenuItem(value: 'percent', child: Text('Percentage'))],
              onChanged: (v) => setDialogState(() => discountType = v ?? 'fixed'),
            ),
            DropdownButtonFormField<String>(
              initialValue: paymentMethod,
              decoration: const InputDecoration(labelText: 'Payment method'),
              items: const ['Cash', 'Card', 'Bank transfer', 'Wallet'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
              onChanged: (v) => setDialogState(() => paymentMethod = v ?? 'Cash'),
            ),
            const SizedBox(height: 8),
            Text('Tax rate: ${AppConfig.taxPercent.toStringAsFixed(2)}%'),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            FilledButton(onPressed: () {
              final entered = double.tryParse(discountController.text.trim()) ?? 0;
              if (entered < 0 || (discountType == 'percent' && entered > 100)) return;
              final discount = (discountType == 'percent' ? subtotal * entered / 100 : entered).clamp(0, subtotal).toDouble();
              final taxable = subtotal - discount;
              final tax = taxable * AppConfig.taxPercent / 100;
              Navigator.pop(dialogContext, {'discount': discount, 'tax': tax, 'total': taxable + tax, 'payment': paymentMethod});
            }, child: const Text('Confirm')),
          ],
        )),
      );
      discountController.dispose();
      if (options == null) return;
      final billNumber = 'BILL-${const Uuid().v4().substring(0, 8).toUpperCase()}';
      final bill = Bill(
        billNumber: billNumber,
        items: items.map((item) => BillItem(
          barcode: item.barcode, name: item.name, price: item.price,
          costPrice: item.costPrice, quantity: item.quantity,
        )).toList(),
        subtotal: subtotal,
        discountAmount: options['discount'] as double,
        taxAmount: options['tax'] as double,
        totalAmount: options['total'] as double,
        paymentMethod: options['payment'] as String,
        createdAt: DateTime.now(),
      );
      await DatabaseHelper.instance.completeSale(bill);
      ref.invalidate(inventoryProvider);
      ref.invalidate(billsProvider);
      ref.read(cartProvider.notifier).clearCart();
      if (_isScanning) {
        _scannerController?.dispose();
        _scannerController = null;
        if (mounted) setState(() => _isScanning = false);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sale completed successfully'), backgroundColor: Colors.green),
        );
      }
      try {
        await PdfService.generateAndOpenBill(
          bill,
          storeName: ref.read(storeNameProvider),
        );
      } catch (printError) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Sale saved, but receipt could not be opened: $printError')),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartItems = ref.watch(cartProvider);
    final total = ref.watch(cartTotalProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Billing'),
        actions: [
          if (cartItems.isNotEmpty)
            TextButton.icon(
              onPressed: () => ref.read(cartProvider.notifier).clearCart(),
              icon: const Icon(Icons.clear_all, color: Colors.white),
              label: const Text('Clear', style: TextStyle(color: Colors.white)),
            ),
        ],
      ),
      body: Column(
        children: [
          // ── Scanner toggle ─────────────────────────────
          Padding(
            padding: const EdgeInsets.all(16),
            child: GestureDetector(
              onTap: _toggleScanner,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: _isScanning ? 220 : 60,
                decoration: BoxDecoration(
                  color: _isScanning ? Colors.black : const Color(0xFF2563EB),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: _isScanning
                    ? Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: _scannerController == null
                                ? const Center(
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                    ),
                                  )
                                : MobileScanner(
                                    controller: _scannerController!,
                                    onDetect: _onBarcodeDetected,
                                    errorBuilder: (context, error) {
                                      return Container(
                                        color: Colors.black,
                                        child: Center(
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              const Icon(
                                                Icons.error,
                                                color: Colors.red,
                                                size: 40,
                                              ),
                                              const SizedBox(height: 8),
                                              Text(
                                                error.errorDetails?.message ??
                                                    'Camera error. Check permissions.',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 12,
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
                                                            DetectionSpeed
                                                                .noDuplicates,
                                                        facing:
                                                            CameraFacing.back,
                                                      );
                                                  setState(() {});
                                                },
                                                child: const Text('Retry'),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: GestureDetector(
                              onTap: _toggleScanner,
                              child: const CircleAvatar(
                                backgroundColor: Colors.black54,
                                child: Icon(Icons.close, color: Colors.white),
                              ),
                            ),
                          ),
                          if (_isProcessing)
                            const Center(
                              child: CircularProgressIndicator(
                                color: Colors.white,
                              ),
                            ),
                        ],
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.qr_code_scanner, color: Colors.white),
                          SizedBox(width: 8),
                          Text(
                            'Tap to Scan Barcode',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),

          // ── Cart items ─────────────────────────────────
          Expanded(
            child: cartItems.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.shopping_cart_outlined,
                          size: 64,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Cart is empty',
                          style: TextStyle(color: Colors.grey, fontSize: 16),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Scan a product to add it',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: cartItems.length,
                    // ← fixed: use two different names
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final item = cartItems[index];
                      return _CartItemCard(item: item);
                    },
                  ),
          ),

          // ── Total & Checkout ───────────────────────────
          if (cartItems.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        AppConfig.formatMoney(total),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2563EB),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _checkout,
                      icon: const Icon(Icons.receipt),
                      label: const Text(
                        'Checkout & Generate Bill',
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ── Cart Item Card ─────────────────────────────────────────
class _CartItemCard extends ConsumerWidget {
  final BillItem item;
  const _CartItemCard({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.read(cartProvider.notifier);
    final stock = cart.availableStock(item.barcode);
    final inCart = cart.inCartQty(item.barcode);
    final atMax = inCart >= stock;

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    PdfService.formatBidiText(item.name),
                    textDirection: PdfService.containsArabic(item.name)
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text('${AppConfig.formatMoney(item.price)} each',
                      textDirection: TextDirection.ltr,
                      style:
                          const TextStyle(color: Colors.grey, fontSize: 12)),
                  // stock indicator
                  Text(
                    'Stock: $stock  |  In cart: $inCart',
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontSize: 11,
                      color: atMax ? Colors.orange : Colors.grey,
                      fontWeight:
                          atMax ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
            // Qty controls
            Row(
              children: [
                IconButton(
                  onPressed: () => ref
                      .read(cartProvider.notifier)
                      .decrementItem(item.barcode),
                  icon: const Icon(Icons.remove_circle_outline),
                  color: Colors.red,
                ),
                Text('${item.quantity}',
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
                IconButton(
                  // grey out + disable when at stock limit
                  onPressed: atMax
                      ? null
                      : () {
                          final ok = ref
                              .read(cartProvider.notifier)
                              .incrementItem(item.barcode);
                          if (!ok) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                    '${item.name} — only $stock in stock'),
                                backgroundColor: Colors.orange,
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          }
                        },
                  icon: Icon(
                    Icons.add_circle_outline,
                    color: atMax ? Colors.grey : Colors.green,
                  ),
                ),
              ],
            ),
            // Subtotal
            SizedBox(
              width: 75,
              child: Text(
                AppConfig.formatMoney(item.subtotal),
                textDirection: TextDirection.ltr,
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2563EB)),
                textAlign: TextAlign.right,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
