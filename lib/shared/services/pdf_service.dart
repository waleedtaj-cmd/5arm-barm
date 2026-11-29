import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../../core/config/app_config.dart';
import '../../models/bill.dart';
import '../../core/database/database_helper.dart';

class PdfService {
  static final RegExp _arabicRegex = RegExp(
    r'[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\uFB50-\uFDFF\uFE70-\uFEFF]',
  );
  static final RegExp _latinOrDigitRunRegex = RegExp(
    r'[A-Za-z0-9][A-Za-z0-9\s.,:/#%&()*+\-_]*[A-Za-z0-9%]|[A-Za-z0-9]+',
  );

  static bool containsArabic(String text) => _arabicRegex.hasMatch(text);

  static pw.TextDirection textDirectionFor(String text) =>
      containsArabic(text) ? pw.TextDirection.rtl : pw.TextDirection.ltr;

  /// Preserves left-to-right ordering of English words and numbers even when
  /// rendered inside an Arabic / RTL context.
  static String formatBidiText(String text) {
    if (!containsArabic(text)) {
      return text;
    }
    final wrapped = text.replaceAllMapped(
      _latinOrDigitRunRegex,
      (match) => '\u202A${match[0]}\u202C',
    );
    return '\u200F$wrapped';
  }

  static String resolveStoreName(String? storeName) {
    final trimmed = storeName?.trim() ?? '';
    return trimmed.isEmpty ? AppConfig.businessName : trimmed;
  }

  static pw.Document buildDocument(
    Bill bill, {
    String paperSize = '80',
    String? storeName,
  }) {
    final pdf = pw.Document();
    final is58mm = paperSize == '58';
    final pageFormat = is58mm ? PdfPageFormat.roll57 : PdfPageFormat.roll80;
    final dateText = DateFormat('yyyy-MM-dd  HH:mm').format(bill.createdAt);
    final currency = AppConfig.currencySymbol;
    final heading = resolveStoreName(storeName);

    pdf.addPage(pw.MultiPage(
      pageFormat: pageFormat,
      textDirection: pw.TextDirection.ltr,
      margin: pw.EdgeInsets.all(is58mm ? 5 : 8),
      build: (context) => [
        pw.Center(
          child: _text(
            heading,
            style: pw.TextStyle(
              fontSize: is58mm ? 13 : 16,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        if (AppConfig.receiptHeader.isNotEmpty)
          pw.Center(child: _text(AppConfig.receiptHeader)),
        pw.SizedBox(height: 5),
        pw.Center(child: _text('SALES RECEIPT')),
        pw.Divider(),
        _line('Bill', bill.billNumber),
        _line('Date', dateText),
        _line('Payment', bill.paymentMethod),
        pw.Divider(),
        pw.Row(children: [
          pw.Expanded(flex: 4, child: _text('Item')),
          pw.Expanded(
            child: _text('Qty', textAlign: pw.TextAlign.center),
          ),
          pw.Expanded(
            flex: 2,
            child: _text('Amount', textAlign: pw.TextAlign.right),
          ),
        ]),
        pw.Divider(),
        ...bill.items.map((item) => pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 3),
          child: pw.Row(children: [
            pw.Expanded(
              flex: 4,
              child: _text(item.name, maxLines: 2),
            ),
            pw.Expanded(
              child: _text(
                item.quantity.toString(),
                textAlign: pw.TextAlign.center,
              ),
            ),
            pw.Expanded(
              flex: 2,
              child: _text(
                '$currency ${item.subtotal.toStringAsFixed(2)}',
                textAlign: pw.TextAlign.right,
              ),
            ),
          ]),
        )),
        pw.Divider(),
        _line('Subtotal', '$currency ${bill.subtotal.toStringAsFixed(2)}'),
        if (bill.discountAmount > 0)
          _line('Discount', '- $currency ${bill.discountAmount.toStringAsFixed(2)}'),
        if (bill.taxAmount > 0)
          _line('Tax', '$currency ${bill.taxAmount.toStringAsFixed(2)}'),
        pw.Divider(thickness: 1.5),
        _line('TOTAL', '$currency ${bill.totalAmount.toStringAsFixed(2)}', bold: true),
        pw.SizedBox(height: 16),
        pw.Center(child: _text(AppConfig.receiptFooter)),
      ],
    ));

    return pdf;
  }

  static Future<void> generateAndOpenBill(
    Bill bill, {
    String? paperSize,
    String? storeName,
  }) async {
    final selectedSize = paperSize ?? await DatabaseHelper.instance.getSetting('receipt_paper_size', defaultValue: '80');
    final configuredStoreName = storeName ?? await DatabaseHelper.instance.getSetting('store_name', defaultValue: AppConfig.businessName);
    final pdf = buildDocument(
      bill,
      paperSize: selectedSize,
      storeName: configuredStoreName,
    );

    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
      name: '${bill.billNumber}.pdf',
    );
  }

  static pw.Widget _text(
    String text, {
    pw.TextStyle? style,
    pw.TextAlign? textAlign,
    int? maxLines,
  }) =>
      pw.Text(
        formatBidiText(text),
        style: style,
        textAlign: textAlign,
        textDirection: textDirectionFor(text),
        maxLines: maxLines,
      );

  static pw.Widget _line(String label, String value, {bool bold = false}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            _text(
              label,
              style: pw.TextStyle(
                fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              ),
            ),
            _text(
              value,
              textAlign: pw.TextAlign.right,
              style: pw.TextStyle(
                fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              ),
            ),
          ],
        ),
      );
}
