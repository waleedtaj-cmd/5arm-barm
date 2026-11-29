import '../../core/config/app_config.dart';
import '../../core/database/database_helper.dart';

const storeNameSettingKey = 'business_name';
const maxStoreNameLength = 80;

String? storeNameValidationKey(String raw) {
  final name = raw.trim();
  if (name.isEmpty) {
    return 'storeNameRequired';
  }
  if (name.runes.length > maxStoreNameLength) {
    return 'storeNameTooLong';
  }
  if (RegExp(r'[\x00-\x1F\x7F\u2028\u2029]').hasMatch(name)) {
    return 'storeNameOneLine';
  }
  return null;
}

abstract class StoreIdentityStorage {
  Future<String> loadName();
  Future<void> saveName(String name);
}

class DatabaseStoreIdentityStorage implements StoreIdentityStorage {
  @override
  Future<String> loadName() async {
    final name = await DatabaseHelper.instance.getSetting(
      storeNameSettingKey,
      defaultValue: AppConfig.businessName,
    );
    return storeNameValidationKey(name) == null
        ? name.trim()
        : AppConfig.businessName;
  }

  @override
  Future<void> saveName(String name) async {
    if (storeNameValidationKey(name) != null) {
      throw ArgumentError.value(name, 'name', 'Invalid store name');
    }
    await DatabaseHelper.instance.setSetting(storeNameSettingKey, name.trim());
  }
}
