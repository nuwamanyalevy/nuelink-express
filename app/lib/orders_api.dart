import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api.dart';
import 'cart.dart';
import 'config.dart';

class OrderItem {
  final int productId;
  final String name;
  final int price;
  final int qty;
  OrderItem({required this.productId, required this.name, required this.price, required this.qty});
}

class Order {
  final int id;
  final int total;
  final String status; // pending, paid, failed, cancelled
  final String? reason;
  final String phone;
  final String createdAt;
  final String? paidAt;
  final List<OrderItem> items;
  Order({
    required this.id,
    required this.total,
    required this.status,
    this.reason,
    required this.phone,
    required this.createdAt,
    this.paidAt,
    required this.items,
  });

  factory Order.fromJson(Map<String, dynamic> j) => Order(
        id: j['id'],
        total: j['total'],
        status: j['status'],
        reason: j['reason']?.toString(),
        phone: j['phone']?.toString() ?? '',
        createdAt: j['created_at']?.toString() ?? '',
        paidAt: j['paid_at']?.toString(),
        items: ((j['items'] as List?) ?? []).map((e) {
          final m = e as Map<String, dynamic>;
          return OrderItem(
            productId: m['product_id'],
            name: m['name'],
            price: m['price'],
            qty: m['qty'],
          );
        }).toList(),
      );
}

class OrdersApi {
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

  /// GET any authenticated path and return the decoded JSON.
  static Future<dynamic> getJson(String token, String path) async {
    final res = await _call(
        () => http.get(Uri.parse('$baseUrl$path'), headers: _auth(token)));
    return jsonDecode(res.body);
  }

  static Future<Order> place(String token, List<CartItem> items, String phone) async {
    final res = await _call(() => http.post(
          Uri.parse('$baseUrl/api/orders'),
          headers: {..._auth(token), 'Content-Type': 'application/json'},
          body: jsonEncode({
            'phone': phone.trim(),
            'items': [
              for (final i in items) {'product_id': i.product.id, 'qty': i.qty},
            ],
          }),
        ));
    return Order.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  static Future<Order> get(String token, int id) async {
    final res = await _call(
        () => http.get(Uri.parse('$baseUrl/api/orders/$id'), headers: _auth(token)));
    return Order.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  static Future<Order> cancel(String token, int id) async {
    final res = await _call(
        () => http.post(Uri.parse('$baseUrl/api/orders/$id/cancel'), headers: _auth(token)));
    return Order.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  static Future<List<Order>> mine(String token) async {
    final res = await _call(
        () => http.get(Uri.parse('$baseUrl/api/orders/mine'), headers: _auth(token)));
    final list = jsonDecode(res.body) as List;
    return list.map((e) => Order.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// The phone number the buyer gave at sign-up, to prefill the payment box.
  static Future<String?> myPhone(String token) async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/auth/me'), headers: _auth(token))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      return (jsonDecode(res.body) as Map<String, dynamic>)['phone']?.toString();
    } catch (_) {
      return null;
    }
  }
}
