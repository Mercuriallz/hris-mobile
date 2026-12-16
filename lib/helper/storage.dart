import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  // first_unlock: token tetap terbaca saat HP terkunci (app dibangunkan push
  // atau proses latar), selama HP sudah dibuka sekali sejak menyala.
  static const _storage = FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  Future<String?> read(String key) => _storage.read(key: key);

  Future<void> delete(String key) => _storage.delete(key: key);

  Future<void> clearSession() async {
    await delete("token");
    await delete("refreshToken");
    await delete("fullname");
    await delete("email");
    await delete("employee_id");
    await delete("role");
  }
}
