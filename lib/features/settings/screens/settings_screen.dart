import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/database/database_helper.dart';
import '../../../models/product.dart';
import '../../../core/providers/app_providers.dart';
import '../../../shared/services/pdf_service.dart';
import '../../inventory/providers/inventory_provider.dart';
import '../../bills/providers/bills_provider.dart';
import '../../dashboard/providers/dashboard_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});
  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final size = await DatabaseHelper.instance.getSetting('receipt_paper_size', defaultValue: '80');
      final storeName = await DatabaseHelper.instance.getSetting('store_name', defaultValue: AppConfig.businessName);
      if (mounted) {
        ref.read(receiptPaperSizeProvider.notifier).state = size == '58' ? '58' : '80';
        ref.read(storeNameProvider.notifier).state = PdfService.resolveStoreName(storeName);
      }
    } catch (_) {}
  }

  Future<void> _saveStoreName(String name) async {
    final resolved = PdfService.resolveStoreName(name);
    ref.read(storeNameProvider.notifier).state = resolved;
    try {
      await DatabaseHelper.instance.setSetting('store_name', resolved);
    } catch (_) {}
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Store name set to $resolved')),
      );
    }
  }

  Future<void> _editStoreName() async {
    var draftName = ref.read(storeNameProvider);
    final savedName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Store name'),
        content: TextFormField(
          initialValue: draftName,
          autofocus: true,
          onChanged: (value) => draftName = value,
          decoration: const InputDecoration(
            labelText: 'Store name',
            hintText: AppConfig.businessName,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, draftName),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (savedName != null) {
      await _saveStoreName(savedName);
    }
  }

  Future<void> _saveReceiptSize(String size) async {
    ref.read(receiptPaperSizeProvider.notifier).state = size;
    await DatabaseHelper.instance.setSetting('receipt_paper_size', size);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Receipt paper size set to $size mm')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Settings')),
    body: ListView(children: [
      ListTile(title: const Text('Language'), trailing: SegmentedButton<String>(
        segments: const [ButtonSegment(value: 'en', label: Text('EN')), ButtonSegment(value: 'ar', label: Text('ع'))],
        selected: {ref.watch(localeProvider).languageCode},
        onSelectionChanged: (v) => ref.read(localeProvider.notifier).state = Locale(v.first))),
      const Divider(),
      ListTile(
        leading: const Icon(Icons.storefront),
        title: const Text('Store name'),
        subtitle: Text(
          PdfService.formatBidiText(ref.watch(storeNameProvider)),
          textDirection: PdfService.containsArabic(ref.watch(storeNameProvider))
              ? TextDirection.rtl
              : TextDirection.ltr,
        ),
        trailing: const Icon(Icons.edit_outlined),
        onTap: _editStoreName,
      ),
      const Divider(),
      ListTile(
        leading: const Icon(Icons.receipt_long),
        title: const Text('Receipt paper size'),
        subtitle: const Text('Choose the width used for new and reprinted receipts'),
        trailing: DropdownButton<String>(
          value: ref.watch(receiptPaperSizeProvider),
          items: const [
            DropdownMenuItem(value: '80', child: Text('80 mm', textDirection: TextDirection.ltr)),
            DropdownMenuItem(value: '58', child: Text('58 mm', textDirection: TextDirection.ltr)),
          ],
          onChanged: (value) { if (value != null) _saveReceiptSize(value); },
        ),
      ),
      const Divider(),
      ListTile(leading: const Icon(Icons.backup), title: const Text('Copy JSON backup'), onTap: () async {
        try { final data = await DatabaseHelper.instance.exportStoreData(); await Clipboard.setData(ClipboardData(text: jsonEncode(data)));
          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Backup copied to clipboard')));
        } catch (e) { if (context.mounted) _error(context, e); }
      }),
      ListTile(leading: const Icon(Icons.restore), title: const Text('Restore JSON backup'), onTap: () async {
        final c = TextEditingController();
        final yes = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('Restore backup'),
          content: TextField(controller: c, minLines: 4, maxLines: 8, decoration: const InputDecoration(hintText: 'Paste JSON backup')),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Restore'))]));
        if (yes == true) { try { await DatabaseHelper.instance.importStoreData(jsonDecode(c.text) as Map<String,dynamic>); _refresh(ref);
          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Backup restored')));
        } catch (e) { if (context.mounted) _error(context, e); } }
        c.dispose();
      }),
      ListTile(leading: const Icon(Icons.science), title: const Text('Load sample data'), onTap: () async {
        final yes = await _confirm(context, 'Load sample data?', 'Demo products will be added to your current inventory.');
        if (yes) { try { final stamp = DateTime.now().millisecondsSinceEpoch;
          for (var i=1; i<=5; i++) { await DatabaseHelper.instance.insertProduct(Product(barcode: 'DEMO-$stamp-$i', name: 'Sample product $i', price: i*10.0, costPrice: i*6.0, category: i.isEven?'Grocery':'General', quantity: i==5?0:10)); }
          _refresh(ref); if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sample data added')));
        } catch (e) { if (context.mounted) _error(context,e); } }
      }),
      ListTile(leading: const Icon(Icons.delete_forever, color: Colors.red), title: const Text('Reset store data', style: TextStyle(color: Colors.red)), onTap: () async {
        final yes = await _confirm(context, 'Reset store data?', 'All products and bills will be permanently deleted. Export a backup first.');
        if (yes) { try { await DatabaseHelper.instance.resetStoreData(); _refresh(ref);
          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Store data reset')));
        } catch (e) { if (context.mounted) _error(context,e); } }
      }),
    ]),
  );
  static void _refresh(WidgetRef ref) { ref.invalidate(inventoryProvider); ref.invalidate(billsProvider); ref.invalidate(dashboardSummaryProvider); }
  static Future<bool> _confirm(BuildContext context, String title, String body) async => await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: Text(title), content: Text(body), actions: [
    TextButton(onPressed: () => Navigator.pop(ctx,false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx,true), child: const Text('Continue'))])) ?? false;
  static void _error(BuildContext context, Object error) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Operation failed: $error')));
}
