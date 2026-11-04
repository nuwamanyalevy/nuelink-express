import 'package:flutter/material.dart';
import '../admin_api.dart' show fmtTime;
import '../async_list.dart';
import '../orders_extra.dart';
import '../products_api.dart';

class SellerOrdersScreen extends StatelessWidget {
  final String token;
  const SellerOrdersScreen({super.key, required this.token});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Orders for my products')),
      body: AsyncList<SellerOrder>(
        load: () => fetchSellerOrders(token),
        emptyText: 'No paid orders yet.\nThey appear here as soon as a buyer pays.',
        emptyIcon: Icons.receipt_long_outlined,
        header: (context, orders) {
          final total = orders.fold<int>(0, (sum, o) => sum + o.subtotal);
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.payments_outlined, size: 36, color: theme.colorScheme.primary),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Total sales', style: theme.textTheme.bodySmall),
                        Text(ugx(total),
                            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                        Text('${orders.length} paid orders', style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
        itemBuilder: (context, o) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('Order #${o.orderId}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      const Spacer(),
                      Text(fmtTime(o.paidAt ?? o.createdAt), style: theme.textTheme.bodySmall),
                    ],
                  ),
                  const Divider(height: 20),
                  Row(
                    children: [
                      const Icon(Icons.person_outline, size: 18),
                      const SizedBox(width: 6),
                      Expanded(child: Text(o.buyerName)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.phone_outlined, size: 18),
                      const SizedBox(width: 6),
                      Expanded(child: SelectableText(localPhone(o.buyerPhone))),
                    ],
                  ),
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
                      const Text('Your sales'),
                      const Spacer(),
                      Text(ugx(o.subtotal), style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
