import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/services/store_identity_storage.dart';

final storeIdentityStorageProvider = Provider<StoreIdentityStorage>(
  (ref) => DatabaseStoreIdentityStorage(),
);

final storeNameProvider = AsyncNotifierProvider<StoreNameNotifier, String>(
  StoreNameNotifier.new,
);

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
