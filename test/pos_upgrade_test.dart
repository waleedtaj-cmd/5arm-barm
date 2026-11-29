import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flow_till/core/l10n/app_strings.dart';
import 'package:flow_till/core/providers/app_providers.dart';
import 'package:flow_till/core/theme/app_theme.dart';
import 'package:flow_till/core/utils/number_input.dart';
import 'package:flow_till/features/billing/providers/billing_provider.dart';
import 'package:flow_till/features/billing/widgets/payment_dialog.dart';
import 'package:flow_till/features/billing/widgets/product_catalog.dart';
import 'package:flow_till/features/dashboard/providers/dashboard_provider.dart';
import 'package:flow_till/features/inventory/providers/inventory_provider.dart';
import 'package:flow_till/features/bills/providers/bills_provider.dart';
import 'package:flow_till/features/bills/screens/bills_history_screen.dart';
import 'package:flow_till/models/bill.dart';
import 'package:flow_till/models/product.dart';
import 'package:flow_till/main.dart';

Product product({int stock = 3}) => Product(
  barcode: '123',
  name: 'Tea',
  price: 20,
  costPrice: 10,
  category: 'Drinks',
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

Widget host(Widget child) => MaterialApp(
  locale: const Locale('en'),
  supportedLocales: const [Locale('en')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  theme: buildAppTheme(Brightness.light),
  home: Scaffold(body: child),
);

void main() {
  test('English strings are present and payment/category helpers work', () {
    expect(AppStrings.en.values.every((s) => s.isNotEmpty), isTrue);
    expect(const AppStrings().payment('Bank transfer'), 'Bank transfer');
    expect(const AppStrings().category('General'), 'General');
    expect(const AppStrings().get('billing'), 'Sell');
  });
  test('numeric input trims and removes thousands separators', () {
    expect(normalizeNumber(' 12.50 '), '12.50');
    expect(normalizeNumber('1,234.5'), '1234.5');
  });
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
        name: 'Sold out item',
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
          BillItem(barcode: 'out', name: 'Sold out item', price: 2, quantity: 10),
          BillItem(barcode: 'deleted', name: 'Deleted item', price: 2, quantity: 20),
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
    'catalog supports search, one-tap add and sold-out disabling',
    (tester) async {
      final tapped = <String>[];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            inventoryProvider.overrideWith(
              () => _Inventory([
                product(),
                Product(barcode: '0', name: 'Sold out item', price: 1, quantity: 0),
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
        TextDirection.ltr,
      );
      await tester.tap(find.text('Tea'));
      await tester.pump();
      expect(tapped, ['123']);
      await tester.tap(find.text('Sold out item'));
      await tester.pump();
      expect(tapped, ['123']);
      await tester.enterText(find.byType(TextField), '123');
      await tester.pumpAndSettle();
      expect(find.text('Tea'), findsOneWidget);
      expect(find.text('Sold out item'), findsNothing);
      await tester.enterText(find.byType(TextField), 'missing');
      await tester.pumpAndSettle();
      expect(find.text('No matching results'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'payment rejects invalid discounts instead of silently accepting input',
    (tester) async {
      await tester.pumpWidget(host(const PaymentDialog(subtotal: 100)));
      await tester.enterText(find.byType(TextField), '150');
      await tester.tap(find.text('Confirm'));
      await tester.pump();
      expect(
        find.text(const AppStrings().get('invalidDiscount')),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextField), '10');
      await tester.pumpAndSettle();
      expect(
        find.text('Total: \$90.00'),
        findsOneWidget,
        reason:
            'Rendered payment text: ${tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).toList()}',
      );
    },
  );
  testWidgets('receipt list and details preserve LTR numbers', (tester) async {
    final bill = Bill(
      billNumber: 'BILL-LTR12345',
      items: [
        BillItem(barcode: '123', name: 'Tea', price: 20, quantity: 1),
      ],
      totalAmount: 20,
      createdAt: DateTime(2026, 11, 28, 12),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          billsProvider.overrideWith(() => _Bills([bill])),
        ],
        child: host(const BillsHistoryScreen()),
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
  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets(
      'phone shell en $brightness has translated navigation and no overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              localeProvider.overrideWith((ref) => const Locale('en')),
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
          find.text(const AppStrings().get('billing')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
