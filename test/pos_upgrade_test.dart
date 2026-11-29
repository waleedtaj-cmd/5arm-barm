import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store_desk/core/l10n/app_strings.dart';
import 'package:store_desk/core/providers/app_providers.dart';
import 'package:store_desk/core/theme/app_theme.dart';
import 'package:store_desk/core/utils/number_input.dart';
import 'package:store_desk/features/billing/providers/billing_provider.dart';
import 'package:store_desk/features/billing/widgets/payment_dialog.dart';
import 'package:store_desk/features/billing/widgets/product_catalog.dart';
import 'package:store_desk/features/dashboard/providers/dashboard_provider.dart';
import 'package:store_desk/features/inventory/providers/inventory_provider.dart';
import 'package:store_desk/features/bills/providers/bills_provider.dart';
import 'package:store_desk/features/bills/screens/bills_history_screen.dart';
import 'package:store_desk/models/bill.dart';
import 'package:store_desk/models/product.dart';
import 'package:store_desk/main.dart';
import 'package:store_desk/features/settings/providers/store_identity_provider.dart';
import 'support/memory_store_identity.dart';

Product product({int stock = 3}) => Product(
  barcode: '123',
  name: 'شاي',
  price: 20,
  costPrice: 10,
  category: 'مشروبات',
  quantity: stock,
);

class _Inventory extends InventoryNotifier {
  final List<Product> products;
  _Inventory(this.products);
  @override
  Future<List<Product>> build() async => products;
}

class _Bills extends BillsNotifier {
  final List<Bill> bills;
  _Bills(this.bills);
  @override
  Future<List<Bill>> build() async => bills;
}

Widget host(Widget child, {String language = 'ar'}) => MaterialApp(
  locale: Locale(language),
  supportedLocales: const [Locale('ar'), Locale('en')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  theme: buildAppTheme(Brightness.light),
  home: Scaffold(body: child),
);

void main() {
  test('Arabic and English translation keys match', () {
    expect(AppStrings.ar.keys.toSet(), AppStrings.en.keys.toSet());
    expect(AppStrings.ar.values.every((s) => s.isNotEmpty), isTrue);
    expect(const AppStrings('ar').payment('Bank transfer'), 'تحويل بنكي');
    expect(const AppStrings('ar').category('General'), 'عام');
  });
  test(
    'Arabic numeric keyboards normalize without modifying storage format',
    () {
      expect(normalizeNumber(' ١٢٫٥٠ '), '12.50');
      expect(normalizeNumber('۱۲.۵'), '12.5');
    },
  );
  group('Cart stock and immutable updates', () {
    late ProviderContainer container;
    Product? fresh;
    setUp(() {
      fresh = product();
      container = ProviderContainer(
        overrides: [
          productLookupProvider.overrideWithValue((_) async => fresh),
        ],
      );
    });
    tearDown(() => container.dispose());
    test(
      'one-tap additions increment existing line and stop at stock',
      () async {
        final cart = container.read(cartProvider.notifier);
        for (var i = 0; i < 3; i++) {
          expect(await cart.addItem(product()), isTrue);
        }
        expect(await cart.addItem(product()), isFalse);
        expect(container.read(cartProvider).length, 1);
        expect(container.read(cartProvider).single.quantity, 3);
        expect(container.read(cartTotalProvider), 60);
      },
    );
    test('increments refresh stock and do not mutate previous state', () async {
      final cart = container.read(cartProvider.notifier);
      await cart.addItem(product());
      final previous = container.read(cartProvider);
      expect(await cart.incrementItem('123'), isTrue);
      expect(previous.single.quantity, 1);
      fresh = product(stock: 2);
      expect(await cart.incrementItem('123'), isFalse);
      cart.decrementItem('123');
      expect(container.read(cartProvider).single.quantity, 1);
    });
    test(
      'deleted and zero-stock products cannot be added from stale cards',
      () async {
        final cart = container.read(cartProvider.notifier);
        fresh = null;
        expect(await cart.addItem(product()), isFalse);
        fresh = product(stock: 0);
        expect(await cart.addItem(product()), isFalse);
        expect(container.read(cartProvider), isEmpty);
      },
    );
    test('decrement to zero, removal and clear update totals', () async {
      final cart = container.read(cartProvider.notifier);
      await cart.addItem(product());
      cart.decrementItem('123');
      expect(container.read(cartProvider), isEmpty);
      await cart.addItem(product());
      cart.removeItem('123');
      expect(container.read(cartTotalProvider), 0);
      await cart.addItem(product());
      cart.clearCart();
      expect(cart.availableStock('123'), 0);
      expect(container.read(cartProvider), isEmpty);
    });
    test('checkout lock rejects in-flight additions', () async {
      final cart = container.read(cartProvider.notifier);
      final pending = cart.addItem(product());
      cart.setLocked(true);
      expect(await pending, isFalse);
      cart.setLocked(false);
      expect(await cart.addItem(product()), isTrue);
    });
    test('clearing the cart cancels a pending addition', () async {
      final cart = container.read(cartProvider.notifier);
      final pending = cart.addItem(product());
      cart.clearCart();
      expect(await pending, isFalse);
      expect(container.read(cartProvider), isEmpty);
    });
    test('rapid concurrent taps still respect stock', () async {
      final cart = container.read(cartProvider.notifier);
      final results = await Future.wait(
        List.generate(12, (_) => cart.addItem(product())),
      );
      expect(results.where((v) => v).length, 3);
      expect(container.read(cartProvider).single.quantity, 3);
    });
  });
  test(
    'best sellers are based on recorded quantities and available products',
    () async {
      final p = product();
      final other = Product(
        barcode: 'out',
        name: 'نافد',
        price: 2,
        quantity: 0,
      );
      final bill = Bill(
        billNumber: 'B1',
        items: [
          BillItem(
            barcode: p.barcode,
            name: p.name,
            price: p.price,
            quantity: 2,
          ),
          BillItem(barcode: 'out', name: 'نافد', price: 2, quantity: 10),
          BillItem(barcode: 'deleted', name: 'محذوف', price: 2, quantity: 20),
        ],
        totalAmount: 100,
        createdAt: DateTime(2026),
      );
      final c = ProviderContainer(
        overrides: [
          inventoryProvider.overrideWith(() => _Inventory([p, other])),
          billsProvider.overrideWith(() => _Bills([bill])),
        ],
      );
      addTearDown(c.dispose);
      await c.read(inventoryProvider.future);
      await c.read(billsProvider.future);
      expect(c.read(bestSellersProvider).requireValue.map((p) => p.barcode), [
        '123',
      ]);
    },
  );
  testWidgets(
    'catalog supports Arabic RTL, search, one-tap add and sold-out disabling',
    (tester) async {
      final tapped = <String>[];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            inventoryProvider.overrideWith(
              () => _Inventory([
                product(),
                Product(barcode: '0', name: 'نافد', price: 1, quantity: 0),
              ]),
            ),
            billsProvider.overrideWith(() => _Bills([])),
          ],
          child: host(
            ProductCatalog(
              enabled: true,
              onAdd: (p) async {
                tapped.add(p.barcode);
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        Directionality.of(tester.element(find.byType(ProductCatalog))),
        TextDirection.rtl,
      );
      await tester.tap(find.text('شاي'));
      await tester.pump();
      expect(tapped, ['123']);
      await tester.tap(find.text('نافد'));
      await tester.pump();
      expect(tapped, ['123']);
      await tester.enterText(find.byType(TextField), '123');
      await tester.pumpAndSettle();
      expect(find.text('شاي'), findsOneWidget);
      expect(find.text('نافد'), findsNothing);
      await tester.enterText(find.byType(TextField), 'missing');
      await tester.pumpAndSettle();
      expect(find.text('لا توجد نتائج مطابقة'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'payment rejects invalid discounts instead of silently accepting input',
    (tester) async {
      await tester.pumpWidget(host(const PaymentDialog(subtotal: 100)));
      await tester.enterText(find.byType(TextField), '150');
      await tester.tap(find.text('تأكيد'));
      await tester.pump();
      expect(
        find.text(const AppStrings('ar').get('invalidDiscount')),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextField), '١٠');
      await tester.pumpAndSettle();
      expect(
        find.text('الإجمالي: ج.م 90.00'),
        findsOneWidget,
        reason:
            'Rendered payment text: ${tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).toList()}',
      );
    },
  );
  for (final language in ['ar', 'en']) {
    testWidgets('receipt list and details preserve LTR numbers in $language', (
      tester,
    ) async {
      final bill = Bill(
        billNumber: 'BILL-LTR12345',
        items: [
          BillItem(barcode: '123', name: 'شاي Tea', price: 20, quantity: 1),
        ],
        totalAmount: 20,
        createdAt: DateTime(2026, 11, 28, 12),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            billsProvider.overrideWith(() => _Bills([bill])),
          ],
          child: host(const BillsHistoryScreen(), language: language),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.text(bill.billNumber)).textDirection,
        TextDirection.ltr,
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.text(bill.billNumber));
      await tester.pumpAndSettle();
      expect(find.byType(BillDetailScreen), findsOneWidget);
      expect(
        tester.widget<Text>(find.text(bill.billNumber)).textDirection,
        TextDirection.ltr,
      );
      expect(tester.takeException(), isNull);
    });
  }
  for (final language in ['ar', 'en']) {
    testWidgets(
      'saved store name replaces app branding in dashboard and app title in $language',
      (tester) async {
        final storage = MemoryStoreIdentity()..name = 'بقالة النور';
        Widget app() => ProviderScope(
          overrides: [
            storeIdentityStorageProvider.overrideWithValue(storage),
            localeProvider.overrideWith((ref) => Locale(language)),
            inventoryProvider.overrideWith(() => _Inventory([])),
            billsProvider.overrideWith(() => _Bills([])),
            dashboardSummaryProvider.overrideWith(
              (ref) async => {
                'sales': 0,
                'bills': 0,
                'profit': 0,
                'lowStock': 0,
                'outOfStock': 0,
              },
            ),
          ],
          child: const MyApp(),
        );
        await tester.pumpWidget(app());
        await tester.pumpAndSettle();
        Text heading() => tester.widget<Text>(
          find.byKey(const ValueKey('dashboard-store-name')),
        );
        expect(heading().data, 'بقالة النور');
        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).title,
          'بقالة النور',
        );
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.byIcon(Icons.settings_outlined),
          ),
        );
        await tester.pumpAndSettle();
        const updatedName = 'Al Noor Market بقالة النور';
        await tester.enterText(
          find.byKey(const ValueKey('store-name-field')),
          updatedName,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('save-store-name')));
        await tester.pumpAndSettle();
        expect(storage.name, updatedName);
        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).title,
          updatedName,
        );
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.byIcon(Icons.space_dashboard_outlined),
          ),
        );
        await tester.pumpAndSettle();
        expect(heading().data, updatedName);
        expect(heading().maxLines, 1);
        expect(heading().overflow, TextOverflow.ellipsis);
        // A new app scope reloads the same name from local settings.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(app());
        await tester.pumpAndSettle();
        expect(heading().data, updatedName);
        expect(tester.takeException(), isNull);
      },
    );
  }
  for (final language in ['ar', 'en']) {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      testWidgets(
        'phone shell $language $brightness has translated navigation and no overflow',
        (tester) async {
          tester.view.physicalSize = const Size(360, 800);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                storeIdentityStorageProvider.overrideWithValue(
                  MemoryStoreIdentity(),
                ),
                localeProvider.overrideWith((ref) => Locale(language)),
                themeModeProvider.overrideWith(
                  (ref) => brightness == Brightness.light
                      ? ThemeMode.light
                      : ThemeMode.dark,
                ),
                inventoryProvider.overrideWith(() => _Inventory([])),
                billsProvider.overrideWith(() => _Bills([])),
                dashboardSummaryProvider.overrideWith(
                  (ref) async => {
                    'sales': 0,
                    'bills': 0,
                    'profit': 0,
                    'lowStock': 0,
                    'outOfStock': 0,
                  },
                ),
              ],
              child: const MyApp(),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byType(NavigationBar), findsOneWidget);
          expect(
            find.text(AppStrings(language).get('billing')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
