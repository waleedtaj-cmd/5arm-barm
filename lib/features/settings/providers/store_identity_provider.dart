import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../shared/services/store_identity_storage.dart';

final storeIdentityStorageProvider = Provider<StoreIdentityStorage>(
  (ref) => DatabaseStoreIdentityStorage(),
);

final storeNameProvider = AsyncNotifierProvider<StoreNameNotifier, String>(
  StoreNameNotifier.new,
);

/// Shared live identity for the dashboard and platform app title. Retain cached
/// data during refresh and fall back safely while the local settings load.
final storeDisplayNameProvider = Provider<String>((ref) {
  final name = ref.watch(storeNameProvider).valueOrNull;
  return name != null && storeNameValidationKey(name) == null
      ? name.trim()
      : AppConfig.businessName;
});

class StoreNameNotifier extends AsyncNotifier<String> {
  @override
  Future<String> build() => ref.watch(storeIdentityStorageProvider).loadName();

  Future<void> saveName(String raw) async {
    if (storeNameValidationKey(raw) != null) {
      throw ArgumentError.value(raw, 'name', 'Invalid store name');
    }
    final name = raw.trim();
    // Keep the previous value if persistence fails; do not claim an unsaved name.
    await ref.read(storeIdentityStorageProvider).saveName(name);
    state = AsyncData(name);
  }
}
