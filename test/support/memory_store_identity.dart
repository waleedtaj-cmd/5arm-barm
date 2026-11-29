import 'package:store_desk/core/config/app_config.dart';
import 'package:store_desk/shared/services/store_identity_storage.dart';

class MemoryStoreIdentity implements StoreIdentityStorage {
  String name = AppConfig.businessName;
  bool failSave = false;
  bool failLoad = false;
  @override
  Future<String> loadName() async {
    if (failLoad) {
      throw StateError('storage unavailable');
    }
    return name;
  }

  @override
  Future<void> saveName(String value) async {
    if (failSave) {
      throw StateError('storage unavailable');
    }
    name = value;
  }
}
