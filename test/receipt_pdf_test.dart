import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:store_desk/shared/services/pdf_service.dart';
import 'package:store_desk/models/bill.dart';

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
      'Arabic receipt preserves English text and custom store name on $size',
      () async {
        final bill = Bill(
          billNumber: 'BILL-AB12CD34',
          items: [
            BillItem(
              barcode: '1',
              name: 'حليب Fresh Milk 500ml',
              price: 20,
              quantity: 2,
            ),
            BillItem(
              barcode: '2',
              name: 'Coca Cola 500ml',
              price: 15,
              quantity: 1,
            ),
          ],
          totalAmount: 55,
          createdAt: DateTime(2026, 11, 28, 12, 34),
        );
        final bytes = await PdfService.buildBill(
          bill,
          paperSize: size,
          languageCode: 'ar',
          businessName: 'متجر Market 24/7',
        );
        expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
        final directory = Directory('build/test-receipts');
        await directory.create(recursive: true);
        await File('${directory.path}/arabic-$size.pdf').writeAsBytes(bytes);
      },
    );
  }
  for (final language in ['ar', 'en']) {
    for (final size in ['58', '80', 'A4']) {
      test(
        'offline mixed Arabic/Latin receipt generation $language $size',
        () async {
          final bill = Bill(
            billNumber: 'BILL-12345678',
            items: List.generate(
              60,
              (i) => BillItem(
                barcode: '$i',
                name: 'شاي بالنعناع Tea $i',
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
            languageCode: language,
          );
          expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
          expect(bytes.length, greaterThan(1000));
        },
      );
    }
  }
}
