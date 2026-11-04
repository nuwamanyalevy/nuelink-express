import 'package:flutter/material.dart';
import '../api.dart';
import '../products_api.dart';
import 'add_product_screen.dart';
import 'seller_orders_screen.dart';

class SellerScreen extends StatefulWidget {
  final Session session;
  final VoidCallback onLogout;
  const SellerScreen({super.key, required this.session, required this.onLogout});

  @override
  State<SellerScreen> createState() => _SellerScreenState();
}

class _SellerScreenState extends State<SellerScreen> {
  late Future<List<Product>> _future;

  @override
  void initState() {
    super.initState();
    _future = ProductsApi.mine(widget.session.token);
  }

  void _reload() {
    setState(() {
      _future = ProductsApi.mine(widget.session.token);
    });
  }

  void _openOrders() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => SellerOrdersScreen(token: widget.session.token)),
    );
  }

  Future<void> _add() async {
    final added = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => AddProductScreen(session: widget.session)),
    );
    if (added == true) _reload();
  }

  Future<void> _delete(Product p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete product?'),
        content: Text('"${p.name}" will be removed from the marketplace.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ProductsApi.delete(widget.session.token, p.id);
      _reload();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Widget _thumb(Product p) {
    const size = 56.0;
    final placeholder = Container(
      width: size,
      height: size,
      color: Colors.grey.shade300,
      child: const Icon(Icons.image_outlined),
    );
    if (p.imageUrl == null) return placeholder;
    return Image.network(
      p.imageUrl!,
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => placeholder,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My products'),
        actions: [
          IconButton(
            icon: const Icon(Icons.receipt_long_outlined),
            tooltip: 'Orders for my products',
            onPressed: _openOrders,
          ),
          IconButton(icon: const Icon(Icons.logout), tooltip: 'Log out', onPressed: widget.onLogout),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: const Text('Add product'),
      ),
      body: FutureBuilder<List<Product>>(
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
          final products = snap.data!;
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: products.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      SizedBox(height: 120),
                      Icon(Icons.inventory_2_outlined, size: 64),
                      SizedBox(height: 12),
                      Center(child: Text('No products yet. Tap "Add product" to list your first one.')),
                    ],
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 96),
                    itemCount: products.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final p = products[i];
                      return ListTile(
                        leading: ClipRRect(borderRadius: BorderRadius.circular(8), child: _thumb(p)),
                        title: Text(p.name),
                        subtitle: Text('${ugx(p.price)}  •  ${p.stock} in stock'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          tooltip: 'Delete',
                          onPressed: () => _delete(p),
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
