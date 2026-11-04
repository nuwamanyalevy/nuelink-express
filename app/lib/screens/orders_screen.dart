import 'package:flutter/material.dart';
import '../admin_api.dart' show fmtTime;
import '../orders_api.dart';
import '../products_api.dart';

class OrdersScreen extends StatefulWidget {
  final String token;
  const OrdersScreen({super.key, required this.token});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  late Future<List<Order>> _future = OrdersApi.mine(widget.token);

  void _reload() {
    setState(() {
      _future = OrdersApi.mine(widget.token);
    });
  }

  (String, Color) _statusInfo(String status) {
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('My orders')),
      body: FutureBuilder<List<Order>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${snap.error}', textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: _reload, child: const Text('Try again')),
                ],
              ),
            );
          }
          final orders = snap.data!;
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: orders.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      SizedBox(height: 120),
                      Icon(Icons.receipt_long_outlined, size: 64),
                      SizedBox(height: 12),
                      Center(child: Text('No orders yet')),
                    ],
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(12),
                    itemCount: orders.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final o = orders[i];
                      final (label, color) = _statusInfo(o.status);
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text('Order #${o.id}',
                                      style: const TextStyle(fontWeight: FontWeight.bold)),
                                  const Spacer(),
                                  Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(fmtTime(o.createdAt), style: theme.textTheme.bodySmall),
                              const Divider(height: 20),
                              for (final it in o.items)
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 2),
                                  child: Row(
                                    children: [
                                      Expanded(child: Text('${it.qty} x ${it.name}')),
                                      Text(ugx(it.price * it.qty)),
                                    ],
                                  ),
                                ),
                              const Divider(height: 20),
                              Row(
                                children: [
                                  const Text('Total'),
                                  const Spacer(),
                                  Text(ugx(o.total), style: const TextStyle(fontWeight: FontWeight.bold)),
                                ],
                              ),
                              if (o.status == 'failed' && o.reason != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(o.reason!,
                                      style: TextStyle(color: theme.colorScheme.error, fontSize: 12)),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          );
        },
      ),
    );
  }
}
