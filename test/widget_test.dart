import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:store_desk/core/config/app_config.dart';
import 'package:store_desk/core/providers/app_providers.dart';
import 'package:store_desk/features/bills/providers/bills_provider.dart';
import 'package:store_desk/features/bills/screens/bills_history_screen.dart';
import 'package:store_desk/features/settings/screens/settings_screen.dart';
import 'package:store_desk/models/product.dart';
import 'package:store_desk/models/bill.dart';
import 'package:store_desk/shared/services/pdf_service.dart';

class _TestBillsNotifier extends BillsNotifier {
  final List<Bill> initialBills;
  _TestBillsNotifier(this.initialBills);

  @override
  Future<List<Bill>> build() async => initialBills;
}

void main() {
  group('Product persistence model', () {
    test('round trips cost price and category', () {
      final product = Product(barcode: '123', name: 'Tea', price: 12, costPrice: 7, category: 'Grocery', quantity: 4);
      final restored = Product.fromMap(product.toMap());
      expect(restored.costPrice, 7);
      expect(restored.category, 'Grocery');
      expect(restored.quantity, 4);
    });

    test('reads legacy rows without optional fields', () {
      final product = Product.fromMap({'id': 1, 'barcode': '123', 'name': 'Tea', 'price': 12, 'quantity': 4});
      expect(product.costPrice, 0);
      expect(product.category, 'General');
    });
  });

  group('Bill calculations', () {
    test('calculates line subtotal and estimated profit', () {
      final item = BillItem(barcode: '1', name: 'Item', price: 20, costPrice: 12, quantity: 3);
      expect(item.subtotal, 60);
      expect(item.estimatedProfit, 24);
    });

    test('legacy bill items default cost price to zero', () {
      final item = BillItem.fromMap({'barcode': '1', 'name': 'Legacy', 'price': 5, 'quantity': 2});
      expect(item.costPrice, 0);
      expect(item.subtotal, 10);
    });
  });

  group('Store name configuration and receipt heading', () {
    test('resolves custom store name and falls back when empty', () {
      expect(PdfService.resolveStoreName('Corner Mart'), 'Corner Mart');
      expect(PdfService.resolveStoreName('  Corner Mart  '), 'Corner Mart');
      expect(PdfService.resolveStoreName(''), AppConfig.businessName);
      expect(PdfService.resolveStoreName('   '), AppConfig.businessName);
      expect(PdfService.resolveStoreName(null), AppConfig.businessName);
    });

    test('keeps English receipt text LTR and isolates Latin runs in Arabic text', () {
      expect(PdfService.textDirectionFor('My Store'), pw.TextDirection.ltr);
      expect(PdfService.textDirectionFor('Coca Cola 500ml'), pw.TextDirection.ltr);
      expect(PdfService.formatBidiText('Coca Cola 500ml'), 'Coca Cola 500ml');
      expect(PdfService.textDirectionFor('شاي Lipton 100ml'), pw.TextDirection.rtl);
      expect(
        PdfService.formatBidiText('شاي Lipton 100ml'),
        '\u200Fشاي \u202ALipton 100ml\u202C',
      );
    });

    testWidgets('Settings allows changing the store name', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: SettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Store name'), findsOneWidget);
      expect(find.text(AppConfig.businessName), findsOneWidget);

      await tester.tap(find.text('Store name'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField), 'Sunrise Grocery');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(container.read(storeNameProvider), 'Sunrise Grocery');
      expect(find.text('Sunrise Grocery'), findsOneWidget);
    });

    testWidgets('Receipt view keeps English text LTR when app locale is Arabic', (tester) async {
      final sampleBill = Bill(
        id: 1,
        billNumber: 'BILL-ABCD1234',
        items: [
          BillItem(
            barcode: '111',
            name: 'Coca Cola 500ml',
            price: 15,
            costPrice: 10,
            quantity: 2,
          ),
        ],
        totalAmount: 30,
        createdAt: DateTime(2026, 11, 28, 14, 30),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storeNameProvider.overrideWith((ref) => 'Sunrise Grocery'),
            billsProvider.overrideWith(() => _TestBillsNotifier([sampleBill])),
          ],
          child: const MaterialApp(
            locale: Locale('ar'),
            supportedLocales: [Locale('en'), Locale('ar')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: BillsHistoryScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester.widget<Text>(find.text('BILL-ABCD1234')).textDirection,
        TextDirection.ltr,
      );
      expect(
        tester.widget<Text>(find.text('2 items')).textDirection,
        TextDirection.ltr,
      );

      await tester.tap(find.text('BILL-ABCD1234'));
      await tester.pumpAndSettle();

      expect(
        tester.widget<Text>(find.text('Sunrise Grocery')).textDirection,
        TextDirection.ltr,
      );
      expect(
        tester.widget<Text>(find.text('Coca Cola 500ml')).textDirection,
        TextDirection.ltr,
      );
      expect(
        tester.widget<Text>(find.text('x2')).textDirection,
        TextDirection.ltr,
      );
      expect(
        tester.widget<Text>(find.text('TOTAL')).textDirection,
        TextDirection.ltr,
      );
    });
  });
}
