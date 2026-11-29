import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store_desk/core/config/app_config.dart';
import 'package:store_desk/core/l10n/app_strings.dart';
import 'package:store_desk/features/settings/providers/store_identity_provider.dart';
import 'package:store_desk/features/settings/widgets/store_identity_settings.dart';
import 'package:store_desk/shared/services/store_identity_storage.dart';

class MemoryStoreIdentity implements StoreIdentityStorage {
  String name = AppConfig.businessName;
  bool failSave = false;
  @override
  Future<String> loadName() async => name;
  @override
  Future<void> saveName(String value) async {
    if (failSave) {
      throw StateError('storage unavailable');
    }
    name = value;
  }
}

void main() {
  test('validates blank, oversized and multiline names', () {
    expect(storeNameValidationKey('  '), 'storeNameRequired');
    expect(
      storeNameValidationKey(List.filled(81, 'a').join()),
      'storeNameTooLong',
    );
    expect(storeNameValidationKey('Market\nShop'), 'storeNameOneLine');
    expect(storeNameValidationKey('متجر Market 24/7'), isNull);
  });
  test(
    'saved name survives provider recreation and trims surrounding spaces',
    () async {
      final storage = MemoryStoreIdentity();
      final first = ProviderContainer(
        overrides: [storeIdentityStorageProvider.overrideWithValue(storage)],
      );
      expect(
        await first.read(storeNameProvider.future),
        AppConfig.businessName,
      );
      await first
          .read(storeNameProvider.notifier)
          .saveName('  متجر Market 24/7  ');
      expect(first.read(storeNameProvider).requireValue, 'متجر Market 24/7');
      first.dispose();
      final second = ProviderContainer(
        overrides: [storeIdentityStorageProvider.overrideWithValue(storage)],
      );
      addTearDown(second.dispose);
      expect(await second.read(storeNameProvider.future), 'متجر Market 24/7');
    },
  );
  test('failed or invalid save never replaces the persisted name', () async {
    final storage = MemoryStoreIdentity();
    final container = ProviderContainer(
      overrides: [storeIdentityStorageProvider.overrideWithValue(storage)],
    );
    addTearDown(container.dispose);
    await container.read(storeNameProvider.future);
    final notifier = container.read(storeNameProvider.notifier);
    await expectLater(notifier.saveName(' '), throwsArgumentError);
    storage.failSave = true;
    await expectLater(notifier.saveName('New Shop'), throwsStateError);
    expect(storage.name, AppConfig.businessName);
    expect(
      container.read(storeNameProvider).requireValue,
      AppConfig.businessName,
    );
  });
  for (final language in ['ar', 'en']) {
    testWidgets('store name can be edited and saved in $language', (
      tester,
    ) async {
      final storage = MemoryStoreIdentity();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [storeIdentityStorageProvider.overrideWithValue(storage)],
          child: MaterialApp(
            locale: Locale(language),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: const Scaffold(
              body: SingleChildScrollView(child: StoreIdentitySettings()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('store-name-field')),
        '',
      );
      await tester.tap(find.byKey(const ValueKey('save-store-name')));
      await tester.pumpAndSettle();
      expect(
        find.text(AppStrings(language).get('storeNameRequired')),
        findsOneWidget,
      );
      await tester.enterText(
        find.byKey(const ValueKey('store-name-field')),
        'متجر Market 24/7',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('save-store-name')));
      await tester.pumpAndSettle();
      expect(storage.name, 'متجر Market 24/7');
      expect(tester.takeException(), isNull);
    });
  }
}
