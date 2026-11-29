import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../../core/config/app_config.dart';
import '../../core/l10n/app_strings.dart';
import '../../models/bill.dart';
import '../../core/database/database_helper.dart';
import '../widgets/receipt_text.dart';
import 'store_identity_storage.dart';

class PdfService {
  /// Finite roll pages allow MultiPage to paginate long receipts safely.
  /// Width is exact; this is PDF layout, not a new printer connection protocol.
  static PdfPageFormat pageFormatFor(String size) => switch (size) {
    '58' => PdfPageFormat(58 * PdfPageFormat.mm, 200 * PdfPageFormat.mm),
    'A4' => PdfPageFormat.a4,
    _ => PdfPageFormat(80 * PdfPageFormat.mm, 297 * PdfPageFormat.mm),
  };

  static Future<Uint8List> buildBill(
    Bill bill, {
    String paperSize = '80',
    String languageCode = 'ar',
    String businessName = AppConfig.businessName,
  }) async {
    final strings = AppStrings(languageCode);
    // Load named assets directly: no positional list indexing in the receipt path.
    final arabic = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSansArabic-Regular.ttf'),
    );
    final arabicBold = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSansArabic-Bold.ttf'),
    );
    final latin = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'),
    );
    final latinBold = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSans-Bold.ttf'),
    );
    final pdf = pw.Document();
    final narrow = paperSize == '58';
    final fontSize = narrow ? 9.0 : 11.0;
    final theme = pw.ThemeData.withFont(
      base: strings.isArabic ? arabic : latin,
      bold: strings.isArabic ? arabicBold : latinBold,
      fontFallback: [arabic, latin],
    );
    final dateText = DateFormat('yyyy-MM-dd HH:mm').format(bill.createdAt);
    pdf.addPage(
      pw.MultiPage(
        pageFormat: pageFormatFor(paperSize),
        margin: pw.EdgeInsets.all(
          (paperSize == 'A4' ? 15 : 3) * PdfPageFormat.mm,
        ),
        theme: theme.copyWith(
          defaultTextStyle: theme.defaultTextStyle.copyWith(fontSize: fontSize),
        ),
        textDirection: strings.isArabic
            ? pw.TextDirection.rtl
            : pw.TextDirection.ltr,
        maxPages: 1000,
        build: (context) => [
          pw.Center(
            child: ReceiptText(
              storeNameValidationKey(businessName) == null
                  ? businessName.trim()
                  : AppConfig.businessName,
              style: pw.TextStyle(
                fontSize: narrow ? 14 : 18,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          if (AppConfig.receiptHeader.isNotEmpty)
            pw.Center(child: ReceiptText(AppConfig.receiptHeader)),
          pw.Center(child: ReceiptText(strings.get('receipt'))),
          pw.Divider(),
          _line(strings.get('billNumber'), bill.billNumber),
          _line(strings.get('date'), dateText),
          _line(strings.get('payment'), strings.payment(bill.paymentMethod)),
          pw.Divider(),
          ...bill.items.map(
            (item) => pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 5),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  ReceiptText(
                    item.name,
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  _line(
                    '${item.quantity} × ${item.price.toStringAsFixed(2)}',
                    AppConfig.formatMoney(item.subtotal),
                  ),
                ],
              ),
            ),
          ),
          pw.Divider(),
          _line(strings.get('subtotal'), AppConfig.formatMoney(bill.subtotal)),
          if (bill.discountAmount > 0)
            _line(
              strings.get('discount'),
              '- ${AppConfig.formatMoney(bill.discountAmount)}',
            ),
          if (bill.taxAmount > 0)
            _line(strings.get('tax'), AppConfig.formatMoney(bill.taxAmount)),
          pw.Divider(thickness: 1.5),
          _line(
            strings.get('total'),
            AppConfig.formatMoney(bill.totalAmount),
            bold: true,
          ),
          pw.SizedBox(height: 12),
          pw.Center(
            child: ReceiptText(
              AppConfig.receiptFooter == 'Thank you for your purchase'
                  ? strings.get('thanks')
                  : AppConfig.receiptFooter,
            ),
          ),
        ],
      ),
    );
    return pdf.save();
  }

  static Future<void> generateAndOpenBill(
    Bill bill, {
    String? paperSize,
  }) async {
    final db = DatabaseHelper.instance;
    final size =
        paperSize ??
        await db.getSetting('receipt_paper_size', defaultValue: '80');
    final language = await db.getSetting('language', defaultValue: 'ar');
    final businessName = await DatabaseStoreIdentityStorage().loadName();
    final bytes = await buildBill(
      bill,
      paperSize: size,
      languageCode: language,
      businessName: businessName,
    );
    // Android's existing system print preview, no Bluetooth/USB transport added.
    await Printing.layoutPdf(
      onLayout: (_) async => bytes,
      format: pageFormatFor(size),
      dynamicLayout: false,
      name: '${bill.billNumber}.pdf',
    );
  }

  static pw.Widget _line(String label, String value, {bool bold = false}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              flex: 4,
              child: ReceiptText(
                label,
                style: pw.TextStyle(
                  fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                ),
              ),
            ),
            pw.SizedBox(width: 4),
            pw.Expanded(
              flex: 6,
              child: ReceiptText(
                value,
                alignment: pw.TextAlign.end,
                style: pw.TextStyle(
                  fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                ),
              ),
            ),
          ],
        ),
      );
}
