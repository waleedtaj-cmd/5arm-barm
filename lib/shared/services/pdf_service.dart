import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../../core/config/app_config.dart';
import '../../models/bill.dart';

class PdfService {
  // Thermal receipt paper (80mm) is the default. Pass compact: false for A4.
  static Future<void> generateAndOpenBill(Bill bill, {bool compact = true}) async {
    final pdf = pw.Document();
    final pageFormat = compact ? PdfPageFormat.roll80 : PdfPageFormat.a4;
    final dateText = DateFormat('yyyy-MM-dd  HH:mm').format(bill.createdAt);
    final currency = AppConfig.currencySymbol;

    pdf.addPage(pw.MultiPage(
      pageFormat: pageFormat,
      margin: pw.EdgeInsets.all(compact ? 8 : 28),
      build: (context) => [
        pw.Center(
          child: pw.Text(
            AppConfig.businessName,
            style: pw.TextStyle(
              fontSize: compact ? 16 : 24,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        if (AppConfig.receiptHeader.isNotEmpty)
          pw.Center(child: pw.Text(AppConfig.receiptHeader)),
        pw.SizedBox(height: 5),
        pw.Center(child: pw.Text('SALES RECEIPT')),
        pw.Divider(),
        _line('Bill', bill.billNumber),
        _line('Date', dateText),
        _line('Payment', bill.paymentMethod),
        pw.Divider(),
        pw.Row(children: [
          pw.Expanded(flex: 4, child: pw.Text('Item')),
          pw.Expanded(child: pw.Text('Qty', textAlign: pw.TextAlign.center)),
          pw.Expanded(
            flex: 2,
            child: pw.Text('Amount', textAlign: pw.TextAlign.right),
          ),
        ]),
        pw.Divider(),
        ...bill.items.map((item) => pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 3),
          child: pw.Row(children: [
            pw.Expanded(flex: 4, child: pw.Text(item.name, maxLines: 2)),
            pw.Expanded(
              child: pw.Text(
                item.quantity.toString(),
                textAlign: pw.TextAlign.center,
              ),
            ),
            pw.Expanded(
              flex: 2,
              child: pw.Text(
                currency + ' ' + item.subtotal.toStringAsFixed(2),
                textAlign: pw.TextAlign.right,
              ),
            ),
          ]),
        )),
        pw.Divider(),
        _line('Subtotal', currency + ' ' + bill.subtotal.toStringAsFixed(2)),
        if (bill.discountAmount > 0)
          _line('Discount', '- ' + currency + ' ' + bill.discountAmount.toStringAsFixed(2)),
        if (bill.taxAmount > 0)
          _line('Tax', currency + ' ' + bill.taxAmount.toStringAsFixed(2)),
        pw.Divider(thickness: 1.5),
        _line(
          'TOTAL',
          currency + ' ' + bill.totalAmount.toStringAsFixed(2),
          bold: true,
        ),
        pw.SizedBox(height: 16),
        pw.Center(child: pw.Text(AppConfig.receiptFooter)),
      ],
    ));

    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
      name: bill.billNumber + '.pdf',
    );
  }

  static pw.Widget _line(String label, String value, {bool bold = false}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              label,
              style: pw.TextStyle(
                fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              ),
            ),
            pw.Text(
              value,
              style: pw.TextStyle(
                fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              ),
            ),
          ],
        ),
      );
}
