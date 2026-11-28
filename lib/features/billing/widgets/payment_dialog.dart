import 'package:material_ui/material_ui.dart';
import '../../../core/config/app_config.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/utils/number_input.dart';

class PaymentOptions {
  final double discount, tax, total;
  final String method;
  const PaymentOptions(this.discount, this.tax, this.total, this.method);
}

class PaymentDialog extends StatefulWidget {
  final double subtotal;
  const PaymentDialog({super.key, required this.subtotal});
  @override
  State<PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<PaymentDialog> {
  final _discount = TextEditingController(text: '0');
  String _type = 'fixed';
  String _method = 'Cash';
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    _discount.addListener(_discountChanged);
  }

  void _discountChanged() => setState(() {});

  @override
  void dispose() {
    _discount.removeListener(_discountChanged);
    _discount.dispose();
    super.dispose();
  }

  PaymentOptions? _currentOptions() {
    final entered = double.tryParse(normalizeNumber(_discount.text));
    if (entered == null ||
        !entered.isFinite ||
        entered < 0 ||
        entered > (_type == 'percent' ? 100 : widget.subtotal)) {
      return null;
    }
    final discount = _type == 'percent'
        ? widget.subtotal * entered / 100
        : entered;
    final tax = (widget.subtotal - discount) * AppConfig.taxPercent / 100;
    return PaymentOptions(
      discount,
      tax,
      widget.subtotal - discount + tax,
      _method,
    );
  }

  @override
  Widget build(BuildContext context) {
    final options = _currentOptions();
    final valid = options != null;
    final tax = options?.tax ?? widget.subtotal * AppConfig.taxPercent / 100;
    final total = options?.total ?? widget.subtotal + tax;
    return AlertDialog(
      title: Text(context.tr('paymentTitle')),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${context.tr('subtotal')}: ${AppConfig.formatMoney(widget.subtotal)}',
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _discount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: context.tr('discount'),
                  errorText: _submitted && !valid
                      ? context.tr('invalidDiscount')
                      : null,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _type,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: context.tr('discountType'),
                ),
                items: ['fixed', 'percent']
                    .map(
                      (v) => DropdownMenuItem(
                        value: v,
                        child: Text(context.tr(v)),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _type = v ?? 'fixed'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _method,
                isExpanded: true,
                decoration: InputDecoration(labelText: context.tr('payment')),
                items: ['Cash', 'Card', 'Bank transfer', 'Wallet']
                    .map(
                      (v) => DropdownMenuItem(
                        value: v,
                        child: Text(context.strings.payment(v)),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _method = v ?? 'Cash'),
              ),
              const SizedBox(height: 16),
              Text(
                '${context.tr('tax')} (${AppConfig.taxPercent}%): ${AppConfig.formatMoney(tax)}',
              ),
              const Divider(),
              Text(
                '${context.tr('total')}: ${AppConfig.formatMoney(total)}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('cancel')),
        ),
        FilledButton(
          onPressed: () {
            // Read the live controller again: input can change after the last
            // rendered frame but before a fast confirmation tap.
            final current = _currentOptions();
            setState(() => _submitted = true);
            if (current != null) {
              Navigator.pop(context, current);
            }
          },
          child: Text(context.tr('confirm')),
        ),
      ],
    );
  }
}
