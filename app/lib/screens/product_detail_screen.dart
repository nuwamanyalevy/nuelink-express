import 'package:flutter/material.dart';
import '../cart.dart';
import '../catalog_api.dart';
import '../favourites.dart';
import '../products_api.dart';
import '../widgets.dart';

class ProductDetailScreen extends StatefulWidget {
  final Listing listing;
  final Cart cart;
  final Favourites favs;
  const ProductDetailScreen(
      {super.key, required this.listing, required this.cart, required this.favs});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _qty = 1;

  void _add() {
    final p = widget.listing.product;
    final ok = widget.cart.add(p, qty: _qty);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(ok ? 'Added to cart' : 'No more stock available'),
        duration: const Duration(seconds: 2),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.listing.product;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(p.name, overflow: TextOverflow.ellipsis),
        actions: [
          ListenableBuilder(
            listenable: widget.favs,
            builder: (context, _) {
              final fav = widget.favs.has(p.id);
              return IconButton(
                tooltip: fav ? 'Remove from favourites' : 'Add to favourites',
                icon: Icon(
                  fav ? Icons.favorite : Icons.favorite_border,
                  color: fav ? Colors.red.shade200 : null,
                ),
                onPressed: () => widget.favs.toggle(p.id),
              );
            },
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: 4 / 3,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: ProductImage(url: p.imageUrl),
                  ),
                ),
                const SizedBox(height: 16),
                Text(p.name, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(ugx(p.price),
                    style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.primary)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.storefront, size: 18),
                    const SizedBox(width: 6),
                    Text('Sold by ${widget.listing.sellerName}'),
                    const Spacer(),
                    Text('${p.stock} in stock'),
                  ],
                ),
                const Divider(height: 32),
                Text(p.description.isEmpty ? 'No description provided.' : p.description),
                const SizedBox(height: 24),
                Row(
                  children: [
                    IconButton.outlined(
                      onPressed: _qty > 1 ? () => setState(() => _qty--) : null,
                      icon: const Icon(Icons.remove),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text('$_qty', style: theme.textTheme.titleMedium),
                    ),
                    IconButton.outlined(
                      onPressed: _qty < p.stock ? () => setState(() => _qty++) : null,
                      icon: const Icon(Icons.add),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _add,
                        icon: const Icon(Icons.add_shopping_cart),
                        label: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 14),
                          child: Text('Add to cart'),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
