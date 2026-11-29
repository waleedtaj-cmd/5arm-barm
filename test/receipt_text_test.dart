import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:store_desk/shared/widgets/receipt_text.dart';

void main() {
  for (final value in [
    '5arm-barm',
    'Fresh Milk 500ml',
    'BILL-AB12CD34',
    '2026-11-28 12:34',
    '2 × 20.00',
    '-40.00',
  ]) {
    test('Latin/numeric field remains LTR: $value', () {
      final runs = ReceiptText.runsFor(value);
      expect(runs.length, 1);
      expect(runs.single.text, value);
      expect(runs.single.direction, pw.TextDirection.ltr);
    });
  }
  test('Arabic remains RTL without reversing input characters', () {
    final runs = ReceiptText.runsFor('متجر النور');
    expect(runs.single.direction, pw.TextDirection.rtl);
    expect(runs.single.text, 'متجر النور');
  });
  test('mixed names isolate intact Latin phrases from Arabic runs', () {
    final runs = ReceiptText.runsFor('حليب Fresh Milk 500ml');
    expect(runs.map((r) => r.text), ['حليب ', 'Fresh Milk 500ml']);
    expect(runs.map((r) => r.direction), [
      pw.TextDirection.rtl,
      pw.TextDirection.ltr,
    ]);
    expect(runs.map((r) => r.text).join(), 'حليب Fresh Milk 500ml');
  });
  test(
    'English-first names and Arabic-Indic numbers keep their own direction',
    () {
      final runs = ReceiptText.runsFor('Tea شاي ٥٠٠');
      expect(runs.map((r) => r.text), ['Tea ', 'شاي ', '٥٠٠']);
      expect(runs.map((r) => r.direction), [
        pw.TextDirection.ltr,
        pw.TextDirection.rtl,
        pw.TextDirection.ltr,
      ]);
    },
  );
  test('pasted bidi overrides cannot reverse identifiers', () {
    expect(ReceiptText.runsFor('\u202EBILL-123\u202C').single.text, 'BILL-123');
    expect(ReceiptText.runsFor('').isEmpty, isTrue);
  });
}
