import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../../core/config/app_config.dart';
import '../../core/l10n/app_strings.dart';
import '../../models/bill.dart';

class PdfService {
  static Future<void> generateAndOpenBill(
    Bill bill, {
    String paperSize = 'a4',
    String languageCode = 'ar',
  }) async {
    final pdf = pw.Document();
    final isArabic = languageCode == 'ar';
    final compact = paperSize != 'a4';
    final pageFormat = switch (paperSize) {
      'roll58' => PdfPageFormat(
          58 * PdfPageFormat.mm,
          2000 * PdfPageFormat.mm,
          marginAll: 4 * PdfPageFormat.mm,
        ),
      'roll80' => PdfPageFormat.roll80,
      _ => PdfPageFormat.a4,
    };
    final dateText = DateFormat('yyyy-MM-dd  HH:mm').format(bill.createdAt);
    final currency = AppConfig.currencySymbol;
    final baseFont = isArabic ? await PdfGoogleFonts.notoSansArabicRegular() : await PdfGoogleFonts.robotoRegular();
    final boldFont = isArabic ? await PdfGoogleFonts.notoSansArabicBold() : await PdfGoogleFonts.robotoBold();
    final theme = pw.ThemeData.withFont(base: baseFont, bold: boldFont);
    String tr(String value) => AppStrings.translate(value, languageCode);
    final size = compact ? 9.0 : 11.0;

    pdf.addPage(pw.Page(
      pageFormat: pageFormat,
      theme: theme,
      margin: pw.EdgeInsets.all(compact ? 5 : 28),
      build: (context) => pw.Directionality(
        textDirection: isArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Center(child: pw.Text(AppConfig.businessName,
                style: pw.TextStyle(fontSize: compact ? 15 : 24, fontWeight: pw.FontWeight.bold))),
            if (AppConfig.receiptHeader.isNotEmpty)
              pw.Center(child: pw.Text(AppConfig.receiptHeader, style: pw.TextStyle(fontSize: size))),
            pw.SizedBox(height: 5),
            pw.Center(child: pw.Text(tr('Sales receipt'), style: pw.TextStyle(fontSize: size + 1, fontWeight: pw.FontWeight.bold))),
            pw.Divider(),
            _line(tr('Bill'), bill.billNumber, size: size),
            _line(tr('Date'), dateText, size: size),
            _line(tr('Payment'), tr(bill.paymentMethod), size: size),
            pw.Divider(),
            pw.Row(children: [
              pw.Expanded(flex: 4, child: pw.Text(tr('Item'), style: pw.TextStyle(fontSize: size, fontWeight: pw.FontWeight.bold))),
              pw.Expanded(child: pw.Text(tr('Qty'), textAlign: pw.TextAlign.center, style: pw.TextStyle(fontSize: size, fontWeight: pw.FontWeight.bold))),
              pw.Expanded(flex: 2, child: pw.Text(tr('Amount'), textAlign: pw.TextAlign.right, style: pw.TextStyle(fontSize: size, fontWeight: pw.FontWeight.bold))),
            ]),
            pw.Divider(),
            ...bill.items.map((item) => pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 3),
              child: pw.Row(children: [
                pw.Expanded(flex: 4, child: pw.Text(item.name, style: pw.TextStyle(fontSize: size), maxLines: 2)),
                pw.Expanded(child: pw.Text(item.quantity.toString(), textAlign: pw.TextAlign.center, style: pw.TextStyle(fontSize: size))),
                pw.Expanded(flex: 2, child: pw.Text('$currency ${item.subtotal.toStringAsFixed(2)}', textAlign: pw.TextAlign.end, style: pw.TextStyle(fontSize: size))),
              ]),
            )),
            pw.Divider(),
            _line(tr('Subtotal'), '$currency ${bill.subtotal.toStringAsFixed(2)}', size: size),
            if (bill.discountAmount > 0)
              _line(tr('Discount'), '- $currency ${bill.discountAmount.toStringAsFixed(2)}', size: size),
            if (bill.taxAmount > 0)
              _line(tr('Tax'), '$currency ${bill.taxAmount.toStringAsFixed(2)}', size: size),
            pw.Divider(thickness: 1.5),
            _line(tr('Total'), '$currency ${bill.totalAmount.toStringAsFixed(2)}', bold: true, size: size + 1),
            pw.SizedBox(height: 16),
            pw.Center(child: pw.Text(tr(AppConfig.receiptFooter), style: pw.TextStyle(fontSize: size))),
          ],
        ),
      ),
    ));
    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
      name: '${bill.billNumber}.pdf',
    );
  }

  static pw.Widget _line(String label, String value, {bool bold = false, double size = 10}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Expanded(child: pw.Text(label, style: pw.TextStyle(fontSize: size, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal))),
          pw.Expanded(child: pw.Text(value, textAlign: pw.TextAlign.end, style: pw.TextStyle(fontSize: size, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal))),
        ]),
      );
}
