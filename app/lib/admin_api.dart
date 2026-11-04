import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api.dart';
import 'catalog_api.dart';
import 'config.dart';
import 'products_api.dart';

/// "2026-10-19 10:47:32" (UTC from the server) -> "19/10/2026 13:47" (local time)
String fmtTime(String dbTime) {
  try {
    final d = DateTime.parse('${dbTime.replaceFirst(' ', 'T')}Z').toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
  } catch (_) {
    return dbTime;
  }
}

class AdminStats {
  final int buyers;
  final int sellers;
  final int suspended;
  final int products;
  final int outOfStock;
  final int activity24h;
  AdminStats({
    required this.buyers,
    required this.sellers,
    required this.suspended,
    required this.products,
    required this.outOfStock,
    required this.activity24h,
  });

  factory AdminStats.fromJson(Map<String, dynamic> j) => AdminStats(
        buyers: j['buyers'],
        sellers: j['sellers'],
        suspended: j['suspended'],
        products: j['products'],
        outOfStock: j['outOfStock'],
        activity24h: j['activity24h'],
      );
}

class AdminUser {
  final int id;
  final String name;
  final String email;
  final String role;
  final bool active;
  final int productCount;
  final String createdAt;
  AdminUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.active,
    required this.productCount,
    required this.createdAt,
  });

  factory AdminUser.fromJson(Map<String, dynamic> j) => AdminUser(
        id: j['id'],
        name: j['name'],
        email: j['email'],
        role: j['role'],
        active: (j['active'] ?? 1) != 0,
        productCount: j['product_count'] ?? 0,
        createdAt: j['created_at']?.toString() ?? '',
      );
}

class ActivityEntry {
  final String actor;
  final String? role;
  final String action;
  final String? detail;
  final String createdAt;
  ActivityEntry({
    required this.actor,
    this.role,
    required this.action,
    this.detail,
    required this.createdAt,
  });

  factory ActivityEntry.fromJson(Map<String, dynamic> j) => ActivityEntry(
        actor: j['actor']?.toString() ?? 'Guest',
        role: j['role']?.toString(),
        action: j['action']?.toString() ?? '',
        detail: j['detail']?.toString(),
        createdAt: j['created_at']?.toString() ?? '',
      );
}

class AdminApi {
  static Map<String, String> _auth(String token) => {'Authorization': 'Bearer $token'};

  static Future<http.Response> _call(Future<http.Response> Function() fn) async {
    final http.Response res;
    try {
      res = await fn().timeout(const Duration(seconds: 20));
    } catch (_) {
      throw ApiException('Cannot reach the server. Is it running?');
    }
    if (res.statusCode >= 200 && res.statusCode < 300) return res;

    var msg = 'Something went wrong';
    try {
      msg = (jsonDecode(res.body) as Map)['error']?.toString() ?? msg;
    } catch (_) {
      // keep the default message
    }
    if (res.statusCode == 401) msg = 'Your session expired. Please log in again.';
    throw ApiException(msg);
  }

  static Future<List<dynamic>> _list(String token, String path) async {
    final res = await _call(() => http.get(Uri.parse('$baseUrl$path'), headers: _auth(token)));
    return jsonDecode(res.body) as List;
  }

  static Future<AdminStats> stats(String token) async {
    final res = await _call(
        () => http.get(Uri.parse('$baseUrl/api/admin/stats'), headers: _auth(token)));
    return AdminStats.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  static Future<List<AdminUser>> users(String token) async {
    final list = await _list(token, '/api/admin/users');
    return list.map((e) => AdminUser.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<void> setActive(String token, int id, bool active) async {
    await _call(() => http.patch(
          Uri.parse('$baseUrl/api/admin/users/$id'),
          headers: {..._auth(token), 'Content-Type': 'application/json'},
          body: jsonEncode({'active': active}),
        ));
  }

  static Future<List<Listing>> products(String token) async {
    final list = await _list(token, '/api/admin/products');
    return list.map((e) {
      final m = e as Map<String, dynamic>;
      return Listing(Product.fromJson(m), m['seller_name']?.toString() ?? '');
    }).toList();
  }

  static Future<List<ActivityEntry>> activity(String token) async {
    final list = await _list(token, '/api/admin/activity?limit=150');
    return list.map((e) => ActivityEntry.fromJson(e as Map<String, dynamic>)).toList();
  }
}
