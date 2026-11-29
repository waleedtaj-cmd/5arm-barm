import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:flow_till/shared/services/pdf_service.dart';
import 'package:flow_till/models/bill.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('paper widths are 58 mm, 80 mm and A4 with finite page heights', () {
    expect(
      PdfService.pageFormatFor('58').width,
      closeTo(58 * PdfPageFormat.mm, .01),
    );
    expect(
      PdfService.pageFormatFor('80').width,
      closeTo(80 * PdfPageFormat.mm, .01),
    );
    expect(PdfService.pageFormatFor('A4').width, PdfPageFormat.a4.width);
    expect(PdfService.pageFormatFor('58').height.isFinite, isTrue);
  });
  for (final size in ['58', '80', 'A4']) {
    test(
      'offline receipt generation $size',
      () async {
        final bill = Bill(
          billNumber: 'BILL-12345678',
          items: List.generate(
            60,
            (i) => BillItem(
              barcode: '$i',
              name: 'Tea $i',
              price: 20,
              costPrice: 10,
              quantity: 2,
            ),
          ),
          discountAmount: 10,
          taxAmount: 0,
          totalAmount: 2390,
          createdAt: DateTime(2026, 11, 28),
        );
        final bytes = await PdfService.buildBill(
          bill,
          paperSize: size,
        );
        expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
        expect(bytes.length, greaterThan(1000));
      },
    );
  }
}
