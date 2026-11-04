import 'package:flutter/material.dart';
import '../admin_api.dart' show fmtTime;
import '../async_list.dart';
import '../orders_extra.dart';
import '../products_api.dart';

class AdminOrdersTab extends StatelessWidget {
  final String token;
  const AdminOrdersTab({super.key, required this.token});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AsyncList<AdminOrder>(
      load: () => fetchAdminOrders(token),
      emptyText: 'No orders yet',
      emptyIcon: Icons.receipt_long_outlined,
      header: (context, orders) {
        final paid = orders.where((a) => a.order.status == 'paid').toList();
        final pending = orders.where((a) => a.order.status == 'pending').length;
        final sales = paid.fold<int>(0, (sum, a) => sum + a.order.total);
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total sales (paid orders)', style: theme.textTheme.bodySmall),
                Text(ugx(sales),
                    style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('${paid.length} paid  •  $pending awaiting payment  •  ${orders.length} orders in total',
                    style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        );
      },
      itemBuilder: (context, a) {
        final o = a.order;
        final (label, color) = orderStatusInfo(o.status);
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('Order #${o.id}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    const Spacer(),
                    Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(height: 4),
                Text('${a.buyerName}  •  ${localPhone(o.phone)}'),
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
    );
  }
}
