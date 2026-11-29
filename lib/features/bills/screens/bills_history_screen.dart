import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../providers/bills_provider.dart';
import '../../../models/bill.dart';
import '../../../core/config/app_config.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../shared/services/pdf_service.dart';
import '../../../shared/widgets/pos_widgets.dart';

class BillsHistoryScreen extends ConsumerStatefulWidget {
  const BillsHistoryScreen({super.key});
  @override
  ConsumerState<BillsHistoryScreen> createState() => _BillsHistoryScreenState();
}

class _BillsHistoryScreenState extends ConsumerState<BillsHistoryScreen> {
  String _search = '';
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(context.tr('bills')),
      actions: [
        IconButton(
          tooltip: context.tr('refresh'),
          onPressed: () => ref.invalidate(billsProvider),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: context.tr('searchBills'),
            ),
          ),
        ),
        Expanded(
          child: ref
              .watch(billsProvider)
              .when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) =>
                    LoadError(onRetry: () => ref.invalidate(billsProvider)),
                data: (bills) {
                  final visible = bills
                      .where(
                        (b) =>
                            b.billNumber.toLowerCase().contains(_search) ||
                            b.createdAt.toIso8601String().contains(_search) ||
                            _date(context, b).toLowerCase().contains(_search) ||
                            b.items.any(
                              (i) => i.name.toLowerCase().contains(_search),
                            ),
                      )
                      .toList();
                  if (visible.isEmpty) {
                    return EmptyState(
                      icon: Icons.receipt_long_outlined,
                      title: context.tr(
                        bills.isEmpty ? 'noBills' : 'noMatches',
                      ),
                      message: context.tr(
                        bills.isEmpty ? 'noBillsHint' : 'trySearch',
                      ),
                    );
                  }
                  return RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(billsProvider);
                      await ref.read(billsProvider.future);
                    },
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      itemCount: visible.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final bill = visible[i];
                        return Card(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => BillDetailScreen(bill: bill),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.receipt_long_outlined),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          bill.billNumber,
                                          textDirection: TextDirection.ltr,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const Icon(Icons.chevron_left),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _date(context, bill),
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 16,
                                    runSpacing: 4,
                                    children: [
                                      Text(
                                        AppConfig.formatMoney(bill.totalAmount),
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.primary,
                                        ),
                                      ),
                                      Text(
                                        '${bill.items.fold<int>(0, (s, i) => s + i.quantity)} ${context.tr('items')} • ${context.strings.payment(bill.paymentMethod)}',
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
                  );
                },
              ),
        ),
      ],
    ),
  );
}

String _date(BuildContext context, Bill bill) => DateFormat(
  'dd MMM yyyy • HH:mm',
  Localizations.localeOf(context).languageCode,
).format(bill.createdAt);

class BillDetailScreen extends StatefulWidget {
  final Bill bill;
  const BillDetailScreen({super.key, required this.bill});
  @override
  State<BillDetailScreen> createState() => _BillDetailScreenState();
}

class _BillDetailScreenState extends State<BillDetailScreen> {
  bool _printing = false;
  @override
  Widget build(BuildContext context) {
    final bill = widget.bill;
    Widget amount(String key, double value, {bool bold = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(context.tr(key))),
          Text(
            AppConfig.formatMoney(value),
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('receipt'))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bill.billNumber,
                        textDirection: TextDirection.ltr,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(_date(context, bill)),
                      Text(
                        '${context.tr('payment')}: ${context.strings.payment(bill.paymentMethod)}',
                      ),
                      const Divider(height: 32),
                      ...bill.items.map(
                        (item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Wrap(
                                spacing: 16,
                                children: [
                                  Text(
                                    '${item.quantity} × ${AppConfig.formatMoney(item.price)}',
                                  ),
                                  Text(AppConfig.formatMoney(item.subtotal)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Divider(),
                      amount('subtotal', bill.subtotal),
                      amount('discount', -bill.discountAmount),
                      amount('tax', bill.taxAmount),
                      const Divider(),
                      amount('total', bill.totalAmount, bold: true),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _printing
                    ? null
                    : () async {
                        setState(() => _printing = true);
                        try {
                          await PdfService.generateAndOpenBill(bill);
                        } catch (_) {
                          if (context.mounted) {
                            showMessage(context, context.tr('printError'));
                          }
                        } finally {
                          if (mounted) {
                            setState(() => _printing = false);
                          }
                        }
                      },
                icon: const Icon(Icons.print_outlined),
                label: Text(context.tr('print')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
