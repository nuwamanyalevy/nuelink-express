import 'package:flutter/material.dart';
import '../api.dart';
import '../cart.dart';
import '../catalog_api.dart';
import '../favourites.dart';
import '../products_api.dart';
import '../widgets.dart';
import 'product_detail_screen.dart';

class FavouritesScreen extends StatefulWidget {
  final Favourites favs;
  final Cart cart;
  const FavouritesScreen({super.key, required this.favs, required this.cart});

  @override
  State<FavouritesScreen> createState() => _FavouritesScreenState();
}

class _FavouritesScreenState extends State<FavouritesScreen> {
  List<Listing>? _items;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _items = null;
      _error = null;
    });
    try {
      final ids = widget.favs.ids;
      final results = await Future.wait(ids.map(CatalogApi.byId));
      final found = <Listing>[];
      for (var i = 0; i < results.length; i++) {
        final l = results[i];
        if (l == null) {
          widget.favs.remove(ids[i]); // the seller deleted it
        } else {
          found.add(l);
        }
      }
      if (!mounted) return;
      setState(() {
        _items = found;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
        });
      }
    }
  }

  void _unfavourite(Listing l) {
    widget.favs.remove(l.product.id);
    setState(() {
      _items?.remove(l);
    });
  }

  void _addToCart(Product p) {
    final ok = widget.cart.add(p);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(ok ? '${p.name} added to cart' : 'No more stock available for ${p.name}'),
        duration: const Duration(seconds: 2),
      ));
  }

  void _open(Listing l) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ProductDetailScreen(listing: l, cart: widget.cart, favs: widget.favs),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget body;
    if (_error != null) {
      body = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: _load, child: const Text('Try again')),
          ],
        ),
      );
    } else if (_items == null) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_items!.isEmpty) {
      body = const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.favorite_border, size: 64),
              SizedBox(height: 12),
              Text(
                'No favourites yet.\nTap the heart on any product to save it here.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    } else {
      final items = _items!;
      body = ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (_, i) {
          final l = items[i];
          final p = l.product;
          final soldOut = p.stock == 0;
          return Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              onTap: () => _open(l),
              leading: SizedBox(
                width: 56,
                height: 56,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: ProductImage(url: p.imageUrl),
                ),
              ),
              title: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(
                soldOut ? 'Out of stock' : '${ugx(p.price)}  •  by ${l.sellerName}',
                style: soldOut ? TextStyle(color: theme.colorScheme.error) : null,
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Add to cart',
                    icon: const Icon(Icons.add_shopping_cart),
                    onPressed: soldOut ? null : () => _addToCart(p),
                  ),
                  IconButton(
                    tooltip: 'Remove from favourites',
                    icon: Icon(Icons.favorite, color: Colors.red.shade400),
                    onPressed: () => _unfavourite(l),
                  ),
                ],
              ),
            ),
          );
        },
      );
    }

    return Scaffold(appBar: AppBar(title: const Text('My favourites')), body: body);
  }
}
