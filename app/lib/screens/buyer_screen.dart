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
import 'info_pages.dart';
import 'orders_screen.dart';
import 'product_detail_screen.dart';

/// The home page: the marketplace. [session] is null for a guest.
class BuyerScreen extends StatefulWidget {
  final Session? session;
  final Cart cart;
  final String? notice;
  final void Function(String message, String? Function() after) onNeedLogin;
  final void Function({bool register, String role}) onOpenAuth;
  final VoidCallback onSell;
  final VoidCallback onLogout;
  const BuyerScreen({
    super.key,
    required this.session,
    required this.cart,
    this.notice,
    required this.onNeedLogin,
    required this.onOpenAuth,
    required this.onSell,
    required this.onLogout,
  });

  @override
  State<BuyerScreen> createState() => _BuyerScreenState();
}

class _BuyerScreenState extends State<BuyerScreen> {
  late final Favourites _favs = Favourites(widget.session?.id ?? 0);
  final _search = TextEditingController();
  Timer? _debounce;
  late Future<List<Listing>> _future;

  bool get _signedIn => widget.session != null;

  @override
  void initState() {
    super.initState();
    _future = CatalogApi.search();
    _favs.load();
    final note = widget.notice;
    if (note != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _toast(note);
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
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

  /// Signed in: do it now. Guest: ask them to sign in, then do it.
  void _guard(String message, String? Function() action, {bool repeat = true}) {
    if (_signedIn) {
      final note = action();
      if (note != null) _toast(note);
    } else {
      final String? Function() next = repeat ? action : () => null;
      widget.onNeedLogin(message, next);
    }
  }

  void _quickAdd(Product p) {
    _guard('Sign in to continue your purchase.', () {
      final ok = widget.cart.add(p);
      return ok ? '${p.name} added to cart' : 'No more stock available for ${p.name}';
    });
  }

  void _openDetail(Listing l) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ProductDetailScreen(listing: l, cart: widget.cart, favs: _favs, guard: _guard),
    ));
  }

  void _openCart() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => CartScreen(cart: widget.cart, token: widget.session?.token ?? ''),
    ));
  }

  void _openFavourites() {
    if (!_signedIn) {
      widget.onNeedLogin('Sign in to see your favourites.', () => null);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => FavouritesScreen(favs: _favs, cart: widget.cart)),
    );
  }

  void _openOrders() {
    final s = widget.session;
    if (s == null) {
      widget.onNeedLogin('Sign in to see your orders.', () => null);
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => OrdersScreen(token: s.token)));
  }

  void _push(Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  void _onMenu(String value) {
    switch (value) {
      case 'login':
        widget.onOpenAuth();
      case 'register':
        widget.onOpenAuth(register: true);
      case 'orders':
        _openOrders();
      case 'sell':
        widget.onSell();
      case 'info':
        _push(const InfoScreen());
      case 'about':
        _push(const AboutScreen());
      case 'faq':
        _push(const FaqScreen());
      case 'logout':
        widget.onLogout();
    }
  }

  Widget _menu() {
    return PopupMenuButton<String>(
      tooltip: 'Menu',
      icon: const Icon(Icons.menu),
      onSelected: _onMenu,
      itemBuilder: (context) => [
        if (!_signedIn) ...[
          const PopupMenuItem(value: 'login', child: Text('Log in')),
          const PopupMenuItem(value: 'register', child: Text('Create account')),
          const PopupMenuDivider(),
        ] else ...[
          const PopupMenuItem(value: 'orders', child: Text('My orders')),
          const PopupMenuDivider(),
        ],
        const PopupMenuItem(value: 'sell', child: Text('Sell on NueLink Express')),
        const PopupMenuItem(value: 'info', child: Text('Info')),
        const PopupMenuItem(value: 'about', child: Text('About us')),
        const PopupMenuItem(value: 'faq', child: Text('FAQs')),
        if (_signedIn) ...[
          const PopupMenuDivider(),
          const PopupMenuItem(value: 'logout', child: Text('Log out')),
        ],
      ],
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
            onTap: () => _guard('Sign in to save favourites.', () {
              _favs.toggle(p.id);
              return null;
            }, repeat: false),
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
            listenable: widget.cart,
            builder: (context, _) => IconButton(
              tooltip: 'Cart',
              onPressed: _openCart,
              icon: Badge(
                isLabelVisible: widget.cart.count > 0,
                label: Text('${widget.cart.count}'),
                child: const Icon(Icons.shopping_cart_outlined),
              ),
            ),
          ),
          _menu(),
        ],
      ),
      body: Column(
        children: [
          WelcomeBanner(
            title: 'Welcome to NueLink Express',
            text: _signedIn
                ? 'Browse products from independent sellers, add what you like to your cart '
                    'and pay safely with mobile money.'
                : 'Browse products from independent sellers. You only sign in when you are ready to buy.',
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
