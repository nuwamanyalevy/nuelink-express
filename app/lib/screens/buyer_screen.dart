import 'dart:async';
import 'package:flutter/material.dart';
import '../api.dart';
import '../cart.dart';
import '../catalog_api.dart';
import '../favourites.dart';
import '../products_api.dart';
import '../widgets.dart';
import 'cart_screen.dart';
import 'favourites_screen.dart';
import 'orders_screen.dart';
import 'product_detail_screen.dart';

class BuyerScreen extends StatefulWidget {
  final Session session;
  final VoidCallback onLogout;
  const BuyerScreen({super.key, required this.session, required this.onLogout});

  @override
  State<BuyerScreen> createState() => _BuyerScreenState();
}

class _BuyerScreenState extends State<BuyerScreen> {
  final _cart = Cart();
  late final Favourites _favs = Favourites(widget.session.id);
  final _search = TextEditingController();
  Timer? _debounce;
  late Future<List<Listing>> _future;

  @override
  void initState() {
    super.initState();
    _future = CatalogApi.search();
    _favs.load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _cart.dispose();
    _favs.dispose();
    super.dispose();
  }

  void _load() {
    setState(() {
      _future = CatalogApi.search(q: _search.text.trim());
    });
  }

  void _onChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _load);
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg), duration: const Duration(seconds: 2)));
  }

  void _quickAdd(Product p) {
    final ok = _cart.add(p);
    _toast(ok ? '${p.name} added to cart' : 'No more stock available for ${p.name}');
  }

  void _openDetail(Listing l) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProductDetailScreen(listing: l, cart: _cart, favs: _favs),
      ),
    );
  }

  void _openCart() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => CartScreen(cart: _cart, token: widget.session.token)));
  }

  void _openOrders() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => OrdersScreen(token: widget.session.token)),
    );
  }

  void _openFavourites() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => FavouritesScreen(favs: _favs, cart: _cart)),
    );
  }

  Widget _heart(Product p) {
    return ListenableBuilder(
      listenable: _favs,
      builder: (context, _) {
        final fav = _favs.has(p.id);
        return Material(
          color: Colors.white70,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => _favs.toggle(p.id),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(
                fav ? Icons.favorite : Icons.favorite_border,
                size: 20,
                color: Colors.red.shade400,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _card(Listing l) {
    final p = l.product;
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openDetail(l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ProductImage(url: p.imageUrl),
                  Positioned(top: 6, right: 6, child: _heart(p)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(ugx(p.price),
                      style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
                  Text('by ${l.sellerName}',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonal(
                      onPressed: () => _quickAdd(p),
                      child: const Text('Add to cart'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('NueLink Express'),
        actions: [
          IconButton(
            tooltip: 'My orders',
            icon: const Icon(Icons.receipt_long_outlined),
            onPressed: _openOrders,
          ),
          ListenableBuilder(
            listenable: _favs,
            builder: (context, _) => IconButton(
              tooltip: 'Favourites',
              onPressed: _openFavourites,
              icon: Badge(
                isLabelVisible: _favs.count > 0,
                label: Text('${_favs.count}'),
                child: const Icon(Icons.favorite_border),
              ),
            ),
          ),
          ListenableBuilder(
            listenable: _cart,
            builder: (context, _) => IconButton(
              tooltip: 'Cart',
              onPressed: _openCart,
              icon: Badge(
                isLabelVisible: _cart.count > 0,
                label: Text('${_cart.count}'),
                child: const Icon(Icons.shopping_cart_outlined),
              ),
            ),
          ),
          IconButton(icon: const Icon(Icons.logout), tooltip: 'Log out', onPressed: widget.onLogout),
        ],
      ),
      body: Column(
        children: [
          const WelcomeBanner(
            title: 'Welcome to NueLink Express',
            text: 'Browse products from independent sellers, add what you like to your cart '
                'and pay safely with mobile money.',
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: _onChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search for products',
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _search.clear();
                          _load();
                        },
                      ),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Listing>>(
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
                        FilledButton(onPressed: _load, child: const Text('Try again')),
                      ],
                    ),
                  );
                }
                final items = snap.data!;
                return RefreshIndicator(
                  onRefresh: () async => _load(),
                  child: items.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(height: 120),
                            Icon(Icons.search_off, size: 64),
                            SizedBox(height: 12),
                            Center(child: Text('No products found')),
                          ],
                        )
                      : GridView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 220,
                            childAspectRatio: 0.68,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                          itemCount: items.length,
                          itemBuilder: (_, i) => _card(items[i]),
                        ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
