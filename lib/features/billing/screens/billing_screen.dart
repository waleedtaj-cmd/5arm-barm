import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../providers/billing_provider.dart';
import '../widgets/cart_panel.dart';
import '../widgets/product_catalog.dart';
import '../widgets/payment_dialog.dart';
import '../../bills/providers/bills_provider.dart';
import '../../inventory/providers/inventory_provider.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/config/app_config.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/providers/app_providers.dart';
import '../../../models/bill.dart';
import '../../../models/product.dart';
import '../../../shared/services/pdf_service.dart';
import '../../../shared/widgets/barcode_scanner_screen.dart';
import '../../../shared/widgets/pos_widgets.dart';

class BillingScreen extends ConsumerStatefulWidget {
  const BillingScreen({super.key});
  @override
  ConsumerState<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends ConsumerState<BillingScreen> {
  bool _processing = false;
  int _tab = 0;

  Future<void> _add(Product product) async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_processing) {
      return;
    }
    try {
      final added = await ref.read(cartProvider.notifier).addItem(product);
      if (mounted) {
        showMessage(context, context.tr(added ? 'added' : 'stockLimit'));
      }
    } catch (_) {
      if (mounted) {
        showMessage(context, context.tr('error'));
      }
    }
  }

  Future<void> _scan() async {
    final barcode = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const BarcodeScannerScreen()),
    );
    if (barcode == null || !mounted) {
      return;
    }
    try {
      final product = await ref
          .read(inventoryProvider.notifier)
          .getByBarcode(barcode);
      if (!mounted) {
        return;
      }
      if (product == null) {
        showMessage(context, context.tr('notFound'));
        return;
      }
      await _add(product);
    } catch (_) {
      if (mounted) {
        showMessage(context, context.tr('error'));
      }
    }
  }

  Future<void> _checkout() async {
    if (_processing) {
      return;
    }
    final items = ref.read(cartProvider);
    if (items.isEmpty) {
      return;
    }
    final cart = ref.read(cartProvider.notifier);
    ref.read(saleInProgressProvider.notifier).state = true;
    cart.setLocked(true);
    setState(() => _processing = true);
    try {
      final subtotal = items.fold<double>(
        0,
        (sum, item) => sum + item.subtotal,
      );
      final options = await showDialog<PaymentOptions>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PaymentDialog(subtotal: subtotal),
      );
      if (options == null || !mounted) {
        return;
      }
      final bill = Bill(
        billNumber: 'BILL-${const Uuid().v4().substring(0, 8).toUpperCase()}',
        items: items
            .map(
              (i) => BillItem(
                barcode: i.barcode,
                name: i.name,
                price: i.price,
                costPrice: i.costPrice,
                quantity: i.quantity,
              ),
            )
            .toList(),
        subtotal: subtotal,
        discountAmount: options.discount,
        taxAmount: options.tax,
        totalAmount: options.total,
        paymentMethod: options.method,
        createdAt: DateTime.now(),
      );
      // Keep the existing atomic sale/stock transaction as the final authority.
      await DatabaseHelper.instance.completeSale(bill);
      ref.invalidate(inventoryProvider);
      ref.invalidate(billsProvider);
      ref.invalidate(dashboardSummaryProvider);
      cart.clearCart();
      if (!mounted) {
        return;
      }
      showMessage(context, context.tr('saleSaved'));
      setState(() => _tab = 0);
      try {
        await PdfService.generateAndOpenBill(bill);
      } catch (_) {
        if (mounted) {
          showMessage(context, context.tr('printError'));
        }
      }
    } catch (_) {
      if (mounted) {
        showMessage(context, context.tr('saleError'));
      }
      ref.invalidate(inventoryProvider);
    } finally {
      cart.setLocked(false);
      ref.read(saleInProgressProvider.notifier).state = false;
      if (mounted) {
        setState(() => _processing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(cartProvider);
    final total = ref.watch(cartTotalProvider);
    final count = items.fold<int>(0, (sum, i) => sum + i.quantity);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('startSale')),
        actions: [
          IconButton(
            tooltip: context.tr('scan'),
            onPressed: _processing ? null : _scan,
            icon: const Icon(Icons.qr_code_scanner),
          ),
          if (items.isNotEmpty)
            IconButton(
              tooltip: context.tr('clear'),
              onPressed: _processing
                  ? null
                  : () async {
                      if (await confirmAction(
                            context,
                            context.tr('clear'),
                            context.tr('clearHint'),
                          ) &&
                          mounted) {
                        ref.read(cartProvider.notifier).clearCart();
                      }
                    },
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, c) {
          final wide = c.maxWidth >= 800;
          final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
          final compact = keyboardOpen || c.maxHeight < 360;
          final catalog = ProductCatalog(onAdd: _add, enabled: !_processing);
          final cart = CartPanel(enabled: !_processing);
          return Column(
            children: [
              if (!wide && !keyboardOpen && c.maxHeight >= 240)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<int>(
                      segments: [
                        ButtonSegment(
                          value: 0,
                          icon: const Icon(Icons.grid_view),
                          label: Text(context.tr('inventory')),
                        ),
                        ButtonSegment(
                          value: 1,
                          icon: const Icon(Icons.shopping_cart_outlined),
                          label: Text('${context.tr('cart')} ($count)'),
                        ),
                      ],
                      selected: {_tab},
                      onSelectionChanged: (v) => setState(() => _tab = v.first),
                    ),
                  ),
                ),
              Expanded(
                child: wide
                    ? Row(
                        children: [
                          Expanded(child: catalog),
                          const VerticalDivider(width: 1),
                          SizedBox(width: 360, child: cart),
                        ],
                      )
                    : IndexedStack(index: _tab, children: [catalog, cart]),
              ),
              if (c.maxHeight >= 180)
                Material(
                  color: Theme.of(context).colorScheme.surface,
                  elevation: 8,
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: EdgeInsets.all(compact ? 8 : 16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (!compact)
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              spacing: 20,
                              runSpacing: 4,
                              children: [
                                Text(
                                  '${context.tr('total')} • $count ${context.tr('items')}',
                                ),
                                Text(
                                  AppConfig.formatMoney(total),
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          if (!compact) const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: items.isEmpty || _processing
                                  ? null
                                  : _checkout,
                              icon: _processing
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.check_circle_outline),
                              label: Text(context.tr('checkout')),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
