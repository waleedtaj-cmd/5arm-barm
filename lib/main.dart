import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/config/app_config.dart';
import 'core/database/database_helper.dart';
import 'core/l10n/app_strings.dart';
import 'core/providers/app_providers.dart';
import 'core/theme/app_theme.dart';
import 'features/dashboard/screens/dashboard_screen.dart';
import 'features/settings/screens/settings_screen.dart';
import 'features/inventory/screens/inventory_screen.dart';
import 'features/billing/screens/billing_screen.dart';
import 'features/bills/screens/bills_history_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Existing settings table only: no schema change or online service.
  var language = 'ar';
  var paper = '80';
  var theme = ThemeMode.system;
  try {
    final db = DatabaseHelper.instance;
    language = await db.getSetting('language', defaultValue: 'ar');
    paper = await db.getSetting('receipt_paper_size', defaultValue: '80');
    final storedTheme = await db.getSetting('theme', defaultValue: 'system');
    theme = ThemeMode.values.firstWhere(
      (v) => v.name == storedTheme,
      orElse: () => ThemeMode.system,
    );
  } catch (_) {
    // Screens expose database failures with retry; startup still remains usable.
  }
  runApp(
    ProviderScope(
      overrides: [
        localeProvider.overrideWith(
          (ref) => Locale(language == 'en' ? 'en' : 'ar'),
        ),
        receiptPaperSizeProvider.overrideWith(
          (ref) => ['58', '80', 'A4'].contains(paper) ? paper : '80',
        ),
        themeModeProvider.overrideWith((ref) => theme),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp(
    locale: ref.watch(localeProvider),
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    title: AppConfig.appName,
    debugShowCheckedModeBanner: false,
    theme: buildAppTheme(Brightness.light),
    darkTheme: buildAppTheme(Brightness.dark),
    themeMode: ref.watch(themeModeProvider),
    home: const MainShell(),
  );
}

class MainShell extends ConsumerWidget {
  const MainShell({super.key});
  static const _screens = [
    DashboardScreen(),
    InventoryScreen(),
    BillingScreen(),
    BillsHistoryScreen(),
    SettingsScreen(),
  ];
  static const _labels = [
    'dashboard',
    'inventory',
    'billing',
    'bills',
    'settings',
  ];
  static const _icons = [
    Icons.space_dashboard_outlined,
    Icons.inventory_2_outlined,
    Icons.point_of_sale,
    Icons.receipt_long_outlined,
    Icons.settings_outlined,
  ];
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(navIndexProvider);
    final busy = ref.watch(saleInProgressProvider);
    // Only the active screen is mounted: the scanner cannot keep running offscreen.
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        return Scaffold(
          body: Row(
            children: [
              if (wide)
                NavigationRail(
                  selectedIndex: index,
                  labelType: NavigationRailLabelType.all,
                  onDestinationSelected: busy
                      ? null
                      : (i) => ref.read(navIndexProvider.notifier).state = i,
                  leading: const Padding(
                    padding: EdgeInsets.all(16),
                    child: Icon(Icons.storefront, size: 32),
                  ),
                  destinations: List.generate(
                    _labels.length,
                    (i) => NavigationRailDestination(
                      icon: Icon(_icons[i]),
                      label: Text(context.tr(_labels[i])),
                    ),
                  ),
                ),
              Expanded(child: _screens[index]),
            ],
          ),
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  selectedIndex: index,
                  onDestinationSelected: busy
                      ? null
                      : (i) => ref.read(navIndexProvider.notifier).state = i,
                  destinations: List.generate(
                    _labels.length,
                    (i) => NavigationDestination(
                      icon: Icon(_icons[i]),
                      label: context.tr(_labels[i]),
                    ),
                  ),
                ),
        );
      },
    );
  }
}
