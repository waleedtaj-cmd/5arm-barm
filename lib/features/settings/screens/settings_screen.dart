import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_helper.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../models/product.dart';
import '../../../core/providers/app_providers.dart';
import '../../../shared/widgets/pos_widgets.dart';
import '../../inventory/providers/inventory_provider.dart';
import '../../bills/providers/bills_provider.dart';
import '../../bills/screens/bills_history_screen.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../billing/providers/billing_provider.dart';
import '../widgets/store_identity_settings.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});
  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _busy = false;
  Future<void> _run(Future<void> Function() action) async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      await action();
    } catch (_) {
      if (mounted) {
        showMessage(context, context.tr('error'));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _preference(String key, String value, VoidCallback apply) =>
      _run(() async {
        await DatabaseHelper.instance.setSetting(key, value);
        if (mounted) {
          apply();
        }
      });
  void _refresh({bool clearCart = false}) {
    if (clearCart) {
      ref.read(cartProvider.notifier).clearCart();
    }
    ref.invalidate(inventoryProvider);
    ref.invalidate(billsProvider);
    ref.invalidate(dashboardSummaryProvider);
  }

  Future<void> _restore() async {
    final controller = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('restoreTitle')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(ctx.tr('restoreHint')),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                textDirection: TextDirection.ltr,
                minLines: 3,
                maxLines: 6,
                decoration: InputDecoration(hintText: ctx.tr('paste')),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: Text(ctx.tr('confirm')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (text == null || !mounted) {
      return;
    }
    await _run(() async {
      await DatabaseHelper.instance.importStoreData(
        jsonDecode(text) as Map<String, dynamic>,
      );
      _refresh(clearCart: true);
      if (mounted) {
        showMessage(context, context.tr('restored'));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final paper = ref.watch(receiptPaperSizeProvider);
    final mode = ref.watch(themeModeProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('settings'))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_busy) const LinearProgressIndicator(),
              SectionTitle(context.tr('storeIdentity')),
              const StoreIdentitySettings(),
              SectionTitle(context.tr('appearance')),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      DropdownButtonFormField<String>(
                        key: ValueKey(
                          'language-${ref.watch(localeProvider).languageCode}-$_busy',
                        ),
                        initialValue: ref.watch(localeProvider).languageCode,
                        decoration: InputDecoration(
                          labelText: context.tr('language'),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'ar', child: Text('العربية')),
                          DropdownMenuItem(value: 'en', child: Text('English')),
                        ],
                        onChanged: _busy
                            ? null
                            : (v) {
                                if (v != null) {
                                  _preference(
                                    'language',
                                    v,
                                    () =>
                                        ref
                                            .read(localeProvider.notifier)
                                            .state = Locale(
                                          v,
                                        ),
                                  );
                                }
                              },
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<ThemeMode>(
                        key: ValueKey('theme-${mode.name}-$_busy'),
                        initialValue: mode,
                        decoration: InputDecoration(
                          labelText: context.tr('theme'),
                        ),
                        items: ThemeMode.values
                            .map(
                              (v) => DropdownMenuItem(
                                value: v,
                                child: Text(context.tr(v.name)),
                              ),
                            )
                            .toList(),
                        onChanged: _busy
                            ? null
                            : (v) {
                                if (v != null) {
                                  _preference(
                                    'theme',
                                    v.name,
                                    () =>
                                        ref
                                                .read(
                                                  themeModeProvider.notifier,
                                                )
                                                .state =
                                            v,
                                  );
                                }
                              },
                      ),
                    ],
                  ),
                ),
              ),
              SectionTitle(context.tr('printing')),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('paper'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(context.tr('paperHint')),
                      const SizedBox(height: 12),
                      ...['58', '80', 'A4'].map(
                        (size) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: paper == size
                                  ? Theme.of(
                                      context,
                                    ).colorScheme.secondaryContainer
                                  : null,
                            ),
                            onPressed: _busy
                                ? null
                                : () => _preference(
                                    'receipt_paper_size',
                                    size,
                                    () =>
                                        ref
                                                .read(
                                                  receiptPaperSizeProvider
                                                      .notifier,
                                                )
                                                .state =
                                            size,
                                  ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Row(
                                children: [
                                  Icon(
                                    paper == size
                                        ? Icons.radio_button_checked
                                        : Icons.radio_button_unchecked,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      context.tr(
                                        size == 'A4' ? 'a4' : 'mm$size',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Text(
                        context.tr('previewHint'),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      TextButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const BillsHistoryScreen(),
                          ),
                        ),
                        icon: const Icon(Icons.receipt_long_outlined),
                        label: Text(context.tr('viewBills')),
                      ),
                    ],
                  ),
                ),
              ),
              SectionTitle(context.tr('data')),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.backup_outlined),
                      title: Text(context.tr('backup')),
                      subtitle: Text(context.tr('backupHint')),
                      onTap: _busy
                          ? null
                          : () => _run(() async {
                              final data = await DatabaseHelper.instance
                                  .exportStoreData();
                              await Clipboard.setData(
                                ClipboardData(text: jsonEncode(data)),
                              );
                              if (context.mounted) {
                                showMessage(
                                  context,
                                  context.tr('backupCopied'),
                                );
                              }
                            }),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.restore_outlined),
                      title: Text(context.tr('restore')),
                      onTap: _busy ? null : _restore,
                    ),
                  ],
                ),
              ),
              SectionTitle(context.tr('tools')),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.science_outlined),
                      title: Text(context.tr('sample')),
                      onTap: _busy
                          ? null
                          : () async {
                              if (!await confirmAction(
                                    context,
                                    context.tr('sampleTitle'),
                                    context.tr('sampleHint'),
                                  ) ||
                                  !context.mounted) {
                                return;
                              }
                              final sampleName = context.tr('sampleProduct');
                              await _run(() async {
                                final stamp =
                                    DateTime.now().millisecondsSinceEpoch;
                                for (var i = 1; i <= 5; i++) {
                                  await DatabaseHelper.instance.insertProduct(
                                    Product(
                                      barcode: 'DEMO-$stamp-$i',
                                      name: '$sampleName $i',
                                      price: i * 10.0,
                                      costPrice: i * 6.0,
                                      category: 'General',
                                      quantity: i == 5 ? 0 : 10,
                                    ),
                                  );
                                }
                                _refresh();
                                if (context.mounted) {
                                  showMessage(
                                    context,
                                    context.tr('sampleAdded'),
                                  );
                                }
                              });
                            },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(
                        Icons.delete_forever_outlined,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      title: Text(
                        context.tr('reset'),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                      onTap: _busy
                          ? null
                          : () async {
                              if (!await confirmAction(
                                    context,
                                    context.tr('resetTitle'),
                                    context.tr('resetHint'),
                                  ) ||
                                  !context.mounted) {
                                return;
                              }
                              await _run(() async {
                                await DatabaseHelper.instance.resetStoreData();
                                _refresh(clearCart: true);
                                if (context.mounted) {
                                  showMessage(context, context.tr('resetDone'));
                                }
                              });
                            },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
