import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../shared/services/store_identity_storage.dart';
import '../../../shared/widgets/pos_widgets.dart';
import '../providers/store_identity_provider.dart';

class StoreIdentitySettings extends ConsumerWidget {
  const StoreIdentitySettings({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: ref
          .watch(storeNameProvider)
          .when(
            loading: () => const LinearProgressIndicator(),
            error: (_, _) =>
                LoadError(onRetry: () => ref.invalidate(storeNameProvider)),
            data: (name) =>
                _StoreNameForm(key: ValueKey(name), initialName: name),
          ),
    ),
  );
}

class _StoreNameForm extends ConsumerStatefulWidget {
  final String initialName;
  const _StoreNameForm({super.key, required this.initialName});
  @override
  ConsumerState<_StoreNameForm> createState() => _StoreNameFormState();
}

class _StoreNameFormState extends ConsumerState<_StoreNameForm> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  bool _saving = false;
  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) {
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(storeNameProvider.notifier).saveName(_name.text);
      if (mounted) {
        showMessage(context, context.tr('storeNameSaved'));
      }
    } catch (_) {
      if (mounted) {
        showMessage(context, context.tr('storeNameSaveError'));
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          key: const ValueKey('store-name-field'),
          controller: _name,
          enabled: !_saving,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: context.tr('storeName'),
            helperText: context.tr('storeNameHint'),
            helperMaxLines: 3,
            prefixIcon: const Icon(Icons.storefront_outlined),
          ),
          validator: (value) {
            final key = storeNameValidationKey(value ?? '');
            return key == null ? null : context.tr(key);
          },
          onFieldSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const ValueKey('save-store-name'),
          onPressed: _saving ? null : _save,
          icon: _saving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save_outlined),
          label: Text(context.tr('saveStoreName')),
        ),
      ],
    ),
  );
}
