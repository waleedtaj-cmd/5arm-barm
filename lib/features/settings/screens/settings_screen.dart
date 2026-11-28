import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/database/database_helper.dart';
import '../../../models/product.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/l10n/app_strings.dart';
import '../../inventory/providers/inventory_provider.dart';
import '../../bills/providers/bills_provider.dart';
import '../../dashboard/providers/dashboard_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localeCode = ref.watch(localeProvider).languageCode;
    final paperSize = ref.watch(receiptPaperSizeProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Settings'))),
      body: ListView(children: [
        ListTile(
          title: Text(context.tr('Language')),
          trailing: SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'ar', label: Text('عربي')),
              ButtonSegment(value: 'en', label: Text('EN')),
            ],
            selected: {localeCode},
            onSelectionChanged: (values) async {
              final code = values.first;
              ref.read(localeProvider.notifier).state = Locale(code);
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('app_locale', code);
            },
          ),
        ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(context.tr('Receipt paper size'),
              style: Theme.of(context).textTheme.titleMedium),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SegmentedButton<String>(
            segments: [
              ButtonSegment(value: 'a4', label: Text(context.tr('A4 paper'))),
              ButtonSegment(value: 'roll80', label: Text(context.tr('Thermal 80 mm'))),
              ButtonSegment(value: 'roll58', label: Text(context.tr('Thermal 58 mm'))),
            ],
            selected: {paperSize},
            onSelectionChanged: (values) async {
              final size = values.first;
              ref.read(receiptPaperSizeProvider.notifier).state = size;
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('receipt_paper_size', size);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(context.tr('Print settings saved'))),
                );
              }
            },
          ),
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.backup),
          title: Text(context.tr('Copy JSON backup')),
          onTap: () async {
            try {
              final data = await DatabaseHelper.instance.exportStoreData();
              await Clipboard.setData(ClipboardData(text: jsonEncode(data)));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(context.tr('Backup copied to clipboard'))),
                );
              }
            } catch (e) {
              if (context.mounted) _error(context, e);
            }
          },
        ),
        ListTile(
          leading: const Icon(Icons.restore),
          title: Text(context.tr('Restore JSON backup')),
          onTap: () async {
            final controller = TextEditingController();
            final yes = await showDialog<bool>(
              context: context,
              builder: (dialogContext) => AlertDialog(
                title: Text(context.tr('Restore backup')),
                content: TextField(
                  controller: controller,
                  minLines: 4,
                  maxLines: 8,
                  decoration: InputDecoration(hintText: context.tr('Paste JSON backup')),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    child: Text(context.tr('Cancel')),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(dialogContext, true),
                    child: Text(context.tr('Restore')),
                  ),
                ],
              ),
            );
            if (yes == true) {
              try {
                await DatabaseHelper.instance.importStoreData(
                    jsonDecode(controller.text) as Map<String, dynamic>);
                _refresh(ref);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(context.tr('Backup restored'))),
                  );
                }
              } catch (e) {
                if (context.mounted) _error(context, e);
              }
            }
            controller.dispose();
          },
        ),
        ListTile(
          leading: const Icon(Icons.science),
          title: Text(context.tr('Load sample data')),
          onTap: () async {
            final yes = await _confirm(context, 'Load sample data?',
                'Demo products will be added to your current inventory.');
            if (yes) {
              try {
                final stamp = DateTime.now().millisecondsSinceEpoch;
                for (var i = 1; i <= 5; i++) {
                  await DatabaseHelper.instance.insertProduct(Product(
                    barcode: 'DEMO-$stamp-$i',
                    name: 'Sample product $i',
                    price: i * 10.0,
                    costPrice: i * 6.0,
                    category: i.isEven ? 'Grocery' : 'General',
                    quantity: i == 5 ? 0 : 10,
                  ));
                }
                _refresh(ref);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(context.tr('Sample data added'))),
                  );
                }
              } catch (e) {
                if (context.mounted) _error(context, e);
              }
            }
          },
        ),
        ListTile(
          leading: const Icon(Icons.delete_forever, color: Colors.red),
          title: Text(context.tr('Reset store data'),
              style: const TextStyle(color: Colors.red)),
          onTap: () async {
            final yes = await _confirm(context, 'Reset store data?',
                'All products and bills will be permanently deleted. Export a backup first.');
            if (yes) {
              try {
                await DatabaseHelper.instance.resetStoreData();
                _refresh(ref);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(context.tr('Store data reset'))),
                  );
                }
              } catch (e) {
                if (context.mounted) _error(context, e);
              }
            }
          },
        ),
      ]),
    );
  }

  static void _refresh(WidgetRef ref) {
    ref.invalidate(inventoryProvider);
    ref.invalidate(billsProvider);
    ref.invalidate(dashboardSummaryProvider);
  }

  static Future<bool> _confirm(
      BuildContext context, String title, String body) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(context.tr(title)),
            content: Text(context.tr(body)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(context.tr('Cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(context.tr('Continue')),
              ),
            ],
          ),
        ) ??
        false;
  }

  static void _error(BuildContext context, Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${context.tr('Operation failed')}: $error')),
    );
  }
}
