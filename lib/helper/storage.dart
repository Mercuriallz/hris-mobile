import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  // first_unlock: token tetap terbaca saat HP terkunci (app dibangunkan push
  // atau proses latar), selama HP sudah dibuka sekali sejak menyala.
  static const _storage = FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  // Keychain iOS kadang menolak menulis/membaca item lama (mis. dibuat dengan
  // aksesibilitas berbeda dari build sebelumnya). Tanpa penanganan ini login
  // gagal sebelum permintaan sempat dikirim. Item bermasalah dihapus lalu
  // ditulis ulang; kalau tetap gagal, errornya baru dilempar.
  Future<void> write(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } catch (e) {
      debugPrint('Secure storage write "$key" gagal: $e — coba ulang');
      try {
        await _storage.delete(key: key);
      } catch (_) {}
      await _storage.write(key: key, value: value);
    }
  }

  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (e) {
      debugPrint('Secure storage read "$key" gagal: $e');
      try {
        await _storage.delete(key: key);
      } catch (_) {}
      return null;
    }
  }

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
