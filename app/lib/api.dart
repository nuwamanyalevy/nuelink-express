import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'config.dart';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

class Session {
  final String token;
  final int id;
  final String name;
  final String role;
  Session({required this.token, required this.id, required this.name, required this.role});

  factory Session.fromResponse(Map<String, dynamic> j) => Session(
        token: j['token'],
        id: j['user']['id'],
        name: j['user']['name'],
        role: j['user']['role'],
      );

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('token', token);
    await p.setInt('id', id);
    await p.setString('name', name);
    await p.setString('role', role);
  }

  static Future<Session?> load() async {
    final p = await SharedPreferences.getInstance();
    final token = p.getString('token');
    if (token == null) return null;
    return Session(
      token: token,
      id: p.getInt('id') ?? 0,
      name: p.getString('name') ?? '',
      role: p.getString('role') ?? 'buyer',
    );
  }

  static Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    for (final k in ['token', 'id', 'name', 'role']) {
      await p.remove(k);
    }
  }
}

class Api {
  static Future<Session> _auth(String path, Map<String, dynamic> body) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl$path'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final s = Session.fromResponse(data);
        await s.save();
        return s;
      }
      throw ApiException(data['error']?.toString() ?? 'Something went wrong');
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('Cannot reach the server. Is it running?');
    }
  }

  static Future<Session> login(String email, String password) =>
      _auth('/api/auth/login', {'email': email.trim(), 'password': password});

  static Future<Session> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String role,
  }) =>
      _auth('/api/auth/register', {
        'name': name.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'password': password,
        'role': role,
      });

  /// false only when the server says the token is no longer valid.
  static Future<bool> tokenStillValid(String token) async {
    try {
      final res = await http.get(
        Uri.parse('$baseUrl/api/auth/me'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));
      return res.statusCode != 401 && res.statusCode != 403;
    } catch (_) {
      return true; // offline: keep the session
    }
  }
}
