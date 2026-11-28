import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import '../../../core/localization/app_strings.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_helper.dart';
import '../../../models/product.dart';
import '../../../core/providers/app_providers.dart';
import '../../inventory/providers/inventory_provider.dart';
import '../../bills/providers/bills_provider.dart';
import '../../dashboard/providers/dashboard_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: Text(tr(context, 'Settings'))),
    body: ListView(children: [
      ListTile(title: Text(tr(context, 'Language')), trailing: SegmentedButton<String>(
        segments: const [ButtonSegment(value: 'en', label: Text(tr(context, 'EN'))), ButtonSegment(value: 'ar', label: Text(tr(context, 'ع')))],
        selected: {ref.watch(localeProvider).languageCode},
        onSelectionChanged: (v) => ref.read(localeProvider.notifier).state = Locale(v.first))),
      const Divider(),
      ListTile(leading: const Icon(Icons.backup), title: Text(tr(context, 'Copy JSON backup')), onTap: () async {
        try { final data = await DatabaseHelper.instance.exportStoreData(); await Clipboard.setData(ClipboardData(text: jsonEncode(data)));
          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(tr(context, 'Backup copied to clipboard'))));
        } catch (e) { if (context.mounted) _error(context, e); }
      }),
      ListTile(leading: const Icon(Icons.restore), title: Text(tr(context, 'Restore JSON backup')), onTap: () async {
        final c = TextEditingController();
        final yes = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: Text(tr(context, 'Restore backup')),
          content: TextField(controller: c, minLines: 4, maxLines: 8, decoration: const InputDecoration(hintText: tr(context, 'Paste JSON backup'))),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr(context, 'Cancel'))), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr(context, 'Restore')))]));
        if (yes == true) { try { await DatabaseHelper.instance.importStoreData(jsonDecode(c.text) as Map<String,dynamic>); _refresh(ref);
          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(tr(context, 'Backup restored'))));
        } catch (e) { if (context.mounted) _error(context, e); } }
        c.dispose();
      }),
      ListTile(leading: const Icon(Icons.science), title: Text(tr(context, 'Load sample data')), onTap: () async {
        final yes = await _confirm(context, 'Load sample data?', 'Demo products will be added to your current inventory.');
        if (yes) { try { final stamp = DateTime.now().millisecondsSinceEpoch;
          for (var i=1; i<=5; i++) { await DatabaseHelper.instance.insertProduct(Product(barcode: 'DEMO-$stamp-$i', name: 'Sample product $i', price: i*10.0, costPrice: i*6.0, category: i.isEven?'Grocery':'General', quantity: i==5?0:10)); }
          _refresh(ref); if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(tr(context, 'Sample data added'))));
        } catch (e) { if (context.mounted) _error(context,e); } }
      }),
      ListTile(leading: const Icon(Icons.delete_forever, color: Colors.red), title: Text(tr(context, 'Reset store data'), style: TextStyle(color: Colors.red)), onTap: () async {
        final yes = await _confirm(context, 'Reset store data?', 'All products and bills will be permanently deleted. Export a backup first.');
        if (yes) { try { await DatabaseHelper.instance.resetStoreData(); _refresh(ref);
          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text(tr(context, 'Store data reset'))));
        } catch (e) { if (context.mounted) _error(context,e); } }
      }),
    ]),
  );
  static void _refresh(WidgetRef ref) { ref.invalidate(inventoryProvider); ref.invalidate(billsProvider); ref.invalidate(dashboardSummaryProvider); }
  static Future<bool> _confirm(BuildContext context, String title, String body) async => await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: Text(title), content: Text(body), actions: [
    TextButton(onPressed: () => Navigator.pop(ctx,false), child: Text(tr(context, 'Cancel'))), FilledButton(onPressed: () => Navigator.pop(ctx,true), child: Text(tr(context, 'Continue')))])) ?? false;
  static void _error(BuildContext context, Object error) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr(context, 'Operation failed: $error'))));
}
