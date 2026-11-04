import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Login details the user chose to save on this device.
/// The email is kept in normal preferences; the password only in secure storage.
class SavedLogin {
  final String email;
  final String? password;
  SavedLogin(this.email, this.password);

  static const _storage = FlutterSecureStorage();
  static const _emailKey = 'saved_email';
  static const _passwordKey = 'saved_password';

  static Future<SavedLogin?> load() async {
    final p = await SharedPreferences.getInstance();
    final email = p.getString(_emailKey);
    if (email == null) return null;
    String? password;
    try {
      password = await _storage.read(key: _passwordKey);
    } catch (_) {
      // secure storage unavailable: email only
    }
    return SavedLogin(email, password);
  }

  static Future<void> save(String email, String password) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_emailKey, email);
    try {
      await _storage.write(key: _passwordKey, value: password);
    } catch (_) {
      // secure storage unavailable: keep the email only
    }
  }

  static Future<void> forget() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_emailKey);
    try {
      await _storage.delete(key: _passwordKey);
    } catch (_) {
      // nothing to remove
    }
  }
}
