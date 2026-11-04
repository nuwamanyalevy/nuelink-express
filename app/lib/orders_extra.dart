import 'package:flutter/material.dart';
import 'orders_api.dart';

/// 256772123456 -> 0772123456
String localPhone(String p) =>
    (p.startsWith('256') && p.length == 12) ? '0${p.substring(3)}' : p;

(String, Color) orderStatusInfo(String status) {
  switch (status) {
    case 'paid':
      return ('Paid', Colors.green.shade700);
    case 'pending':
      return ('Awaiting payment', Colors.orange.shade800);
    case 'failed':
      return ('Payment failed', Colors.red.shade600);
    default:
      return ('Cancelled', Colors.grey.shade600);
  }
}

/// One paid order, showing only the seller's own items.
class SellerOrder {
  final int orderId;
  final String createdAt;
  final String? paidAt;
  final String buyerName;
  final String buyerPhone;
  final List<OrderItem> items;
  final int subtotal;
  SellerOrder({
    required this.orderId,
    required this.createdAt,
    this.paidAt,
    required this.buyerName,
    required this.buyerPhone,
    required this.items,
    required this.subtotal,
  });

  factory SellerOrder.fromJson(Map<String, dynamic> j) => SellerOrder(
        orderId: j['order_id'],
        createdAt: j['created_at']?.toString() ?? '',
        paidAt: j['paid_at']?.toString(),
        buyerName: j['buyer_name']?.toString() ?? '',
        buyerPhone: j['buyer_phone']?.toString() ?? '',
        subtotal: j['subtotal'],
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

class AdminOrder {
  final Order order;
  final String buyerName;
  AdminOrder(this.order, this.buyerName);

  factory AdminOrder.fromJson(Map<String, dynamic> j) =>
      AdminOrder(Order.fromJson(j), j['buyer_name']?.toString() ?? '');
}

Future<List<SellerOrder>> fetchSellerOrders(String token) async {
  final list = await OrdersApi.getJson(token, '/api/orders/seller') as List;
  return list.map((e) => SellerOrder.fromJson(e as Map<String, dynamic>)).toList();
}

Future<List<AdminOrder>> fetchAdminOrders(String token) async {
  final list = await OrdersApi.getJson(token, '/api/admin/orders') as List;
  return list.map((e) => AdminOrder.fromJson(e as Map<String, dynamic>)).toList();
}
