import 'package:material_ui/material_ui.dart';
import 'core/l10n/app_strings.dart';
import 'core/config/app_config.dart';
import 'features/dashboard/providers/dashboard_provider.dart';
import 'features/settings/screens/settings_screen.dart';
import 'core/providers/app_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'features/inventory/screens/inventory_screen.dart';
import 'features/inventory/providers/inventory_provider.dart';
import 'features/billing/screens/billing_screen.dart';
import 'features/bills/screens/bills_history_screen.dart';

// ─── Nav index provider ───────────────────────────────────
final navIndexProvider = StateProvider<int>((ref) => 0);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  final initialLocale = preferences.getString('app_locale') ?? 'ar';
  final initialPaperSize = preferences.getString('receipt_paper_size') ?? 'roll58';
  runApp(ProviderScope(
    overrides: [
      localeProvider.overrideWith((ref) => Locale(initialLocale)),
      receiptPaperSizeProvider.overrideWith((ref) => initialPaperSize),
    ],
    child: const MyApp(),
  ));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    return MaterialApp(
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppConfig.primaryColor,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: AppConfig.primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      home: const MainShell(),
    );
  }
}

// ─── MAIN SHELL ───────────────────────────────────────────
class MainShell extends ConsumerWidget {
  const MainShell({super.key});

  static const List<Widget> _screens = [
    DashboardScreen(),
    InventoryScreen(),
    BillingScreen(),
    BillsHistoryScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = ref.watch(navIndexProvider);

    return Scaffold(
      body: _screens[currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (index) =>
            ref.read(navIndexProvider.notifier).state = index,
        destinations: [
          NavigationDestination(icon: Icon(Icons.dashboard), label: context.tr('Dashboard')),
          NavigationDestination(icon: Icon(Icons.inventory_2), label: context.tr('Inventory')),
          NavigationDestination(icon: Icon(Icons.point_of_sale), label: context.tr('Billing')),
          NavigationDestination(icon: Icon(Icons.receipt_long), label: context.tr('Bills')),
          NavigationDestination(icon: Icon(Icons.settings_outlined), label: context.tr('Settings')),
        ],
      ),
    );
  }
}

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(dashboardSummaryProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Dashboard')), actions: [
        IconButton(icon: const Icon(Icons.settings_outlined), onPressed: () => ref.read(navIndexProvider.notifier).state = 4),
      ]),
      body: RefreshIndicator(onRefresh: () async => ref.invalidate(dashboardSummaryProvider),
        child: ListView(padding: const EdgeInsets.all(16), children: [
          summary.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text('${context.tr('Unable to load analytics')}: $e'),
            data: (m) => Wrap(spacing: 10, runSpacing: 10, children: [
              _MetricCard(title: context.tr("Today's sales"), value: AppConfig.formatMoney(m['sales'] as num), icon: Icons.payments_outlined),
              _MetricCard(title: context.tr('Bills today'), value: m['bills'].toString(), icon: Icons.receipt_long),
              _MetricCard(title: context.tr('Estimated profit'), value: AppConfig.formatMoney(m['profit'] as num), icon: Icons.trending_up),
              _MetricCard(title: context.tr('Low stock'), value: m['lowStock'].toString(), icon: Icons.warning_amber, onTap: () { ref.read(inventoryStockFilterProvider.notifier).state = 'low'; ref.read(navIndexProvider.notifier).state = 1; }),
              _MetricCard(title: context.tr('Out of stock'), value: m['outOfStock'].toString(), icon: Icons.inventory_2_outlined, onTap: () { ref.read(inventoryStockFilterProvider.notifier).state = 'out'; ref.read(navIndexProvider.notifier).state = 1; }),
            ]),
          ),
          const SizedBox(height: 24),
          Text(context.tr('Quick actions'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          Wrap(spacing: 8, children: [
            ActionChip(avatar: const Icon(Icons.point_of_sale), label: Text(context.tr('Start sale')), onPressed: () => ref.read(navIndexProvider.notifier).state = 2),
            ActionChip(avatar: const Icon(Icons.inventory_2), label: Text(context.tr('Inventory')), onPressed: () => ref.read(navIndexProvider.notifier).state = 1),
            ActionChip(avatar: const Icon(Icons.receipt_long), label: Text(context.tr('Sales history')), onPressed: () => ref.read(navIndexProvider.notifier).state = 3),
          ]),
        ]),
      ),
    );
  }
}
class _MetricCard extends StatelessWidget {
  final String title, value; final IconData icon; final VoidCallback? onTap;
  const _MetricCard({required this.title, required this.value, required this.icon, this.onTap});
  @override
  Widget build(BuildContext context) => SizedBox(width: 155, child: Card(child: InkWell(onTap: onTap,
    child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: Theme.of(context).colorScheme.primary), const SizedBox(height: 8),
      Text(title, style: Theme.of(context).textTheme.bodySmall),
      Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
    ])))));
}
