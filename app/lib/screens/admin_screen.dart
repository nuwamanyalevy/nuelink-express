import 'package:flutter/material.dart';
import '../admin_api.dart';
import '../api.dart';
import '../catalog_api.dart';
import 'admin_orders_tab.dart';
import '../products_api.dart';
import '../widgets.dart';

class AdminScreen extends StatelessWidget {
  final Session session;
  final VoidCallback onLogout;
  const AdminScreen({super.key, required this.session, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    final token = session.token;
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin panel'),
          actions: [
            IconButton(icon: const Icon(Icons.logout), tooltip: 'Log out', onPressed: onLogout),
          ],
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Color(0xFFF6C453),
            isScrollable: true,
            tabAlignment: TabAlignment.center,
            tabs: [
              Tab(icon: Icon(Icons.dashboard_outlined), text: 'Overview'),
              Tab(icon: Icon(Icons.people_outline), text: 'Users'),
              Tab(icon: Icon(Icons.inventory_2_outlined), text: 'Products'),
              Tab(icon: Icon(Icons.receipt_long_outlined), text: 'Orders'),
              Tab(icon: Icon(Icons.history), text: 'Activity'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _OverviewTab(token: token, name: session.name),
            _UsersTab(token: token),
            _ProductsTab(token: token),
            AdminOrdersTab(token: token),
            _ActivityTab(token: token),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- shared list

class _LoadedList<T> extends StatefulWidget {
  final Future<List<T>> Function() load;
  final Widget Function(BuildContext context, T item, VoidCallback reload) itemBuilder;
  final String emptyText;
  final IconData emptyIcon;
  const _LoadedList({
    required this.load,
    required this.itemBuilder,
    required this.emptyText,
    required this.emptyIcon,
  });

  @override
  State<_LoadedList<T>> createState() => _LoadedListState<T>();
}

class _LoadedListState<T> extends State<_LoadedList<T>> with AutomaticKeepAliveClientMixin {
  late Future<List<T>> _future = widget.load();

  @override
  bool get wantKeepAlive => true;

  void _reload() {
    if (!mounted) return;
    setState(() {
      _future = widget.load();
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return FutureBuilder<List<T>>(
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
        final items = snap.data!;
        return RefreshIndicator(
          onRefresh: () async => _reload(),
          child: items.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    const SizedBox(height: 120),
                    Icon(widget.emptyIcon, size: 64),
                    const SizedBox(height: 12),
                    Center(child: Text(widget.emptyText)),
                  ],
                )
              : ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(12),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (ctx, i) => widget.itemBuilder(ctx, items[i], _reload),
                ),
        );
      },
    );
  }
}

Future<bool> _confirm(BuildContext context, String title, String message, String action) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(action)),
      ],
    ),
  );
  return ok == true;
}

void _say(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));
}

// ------------------------------------------------------------------- overview

class _OverviewTab extends StatefulWidget {
  final String token;
  final String name;
  const _OverviewTab({required this.token, required this.name});

  @override
  State<_OverviewTab> createState() => _OverviewTabState();
}

class _OverviewTabState extends State<_OverviewTab> with AutomaticKeepAliveClientMixin {
  late Future<AdminStats> _future = AdminApi.stats(widget.token);

  @override
  bool get wantKeepAlive => true;

  void _reload() {
    setState(() {
      _future = AdminApi.stats(widget.token);
    });
  }

  Widget _card(IconData icon, String label, int value) {
    return SizedBox(
      width: 160,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 8),
              Text('$value',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
              Text(label),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return FutureBuilder<AdminStats>(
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
        final s = snap.data!;
        return RefreshIndicator(
          onRefresh: () async => _reload(),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              Text('Welcome, ${widget.name}', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              const Text('Here is what is happening on NueLink Express. Pull down to refresh.'),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _card(Icons.shopping_bag_outlined, 'Buyers', s.buyers),
                  _card(Icons.storefront, 'Sellers', s.sellers),
                  _card(Icons.block, 'Suspended accounts', s.suspended),
                  _card(Icons.inventory_2_outlined, 'Products listed', s.products),
                  _card(Icons.remove_shopping_cart_outlined, 'Sold out', s.outOfStock),
                  _card(Icons.bolt, 'Actions in 24 hours', s.activity24h),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------- users

class _UsersTab extends StatelessWidget {
  final String token;
  const _UsersTab({required this.token});

  Future<void> _toggle(BuildContext context, AdminUser u, VoidCallback reload) async {
    final suspending = u.active;
    final ok = await _confirm(
      context,
      suspending ? 'Suspend ${u.name}?' : 'Reactivate ${u.name}?',
      suspending
          ? 'They will be signed out and will not be able to log in until you reactivate them.'
          : 'They will be able to log in and use the app again.',
      suspending ? 'Suspend' : 'Reactivate',
    );
    if (!ok) return;
    try {
      await AdminApi.setActive(token, u.id, !u.active);
      reload();
    } on ApiException catch (e) {
      if (context.mounted) _say(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _LoadedList<AdminUser>(
      load: () => AdminApi.users(token),
      emptyText: 'No users yet',
      emptyIcon: Icons.people_outline,
      itemBuilder: (context, u, reload) {
        final extra = u.role == 'seller' ? '  •  ${u.productCount} products' : '';
        return Card(
          child: ListTile(
            isThreeLine: true,
            leading: CircleAvatar(
              child: Text(u.name.isEmpty ? '?' : u.name.substring(0, 1).toUpperCase()),
            ),
            title: Text(u.name),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(u.email),
                Text('${u.role}$extra  •  joined ${fmtTime(u.createdAt)}',
                    style: theme.textTheme.bodySmall),
                if (!u.active)
                  Text('SUSPENDED',
                      style: TextStyle(
                          color: theme.colorScheme.error, fontWeight: FontWeight.bold, fontSize: 12)),
              ],
            ),
            trailing: u.role == 'admin'
                ? const Chip(label: Text('ADMIN'))
                : u.active
                    ? TextButton(
                        onPressed: () => _toggle(context, u, reload),
                        child: Text('Suspend', style: TextStyle(color: theme.colorScheme.error)),
                      )
                    : FilledButton.tonal(
                        onPressed: () => _toggle(context, u, reload),
                        child: const Text('Reactivate'),
                      ),
          ),
        );
      },
    );
  }
}

// ------------------------------------------------------------------- products

class _ProductsTab extends StatelessWidget {
  final String token;
  const _ProductsTab({required this.token});

  Future<void> _delete(BuildContext context, Listing l, VoidCallback reload) async {
    final ok = await _confirm(
      context,
      'Delete product?',
      '"${l.product.name}" by ${l.sellerName} will be removed from the marketplace.',
      'Delete',
    );
    if (!ok) return;
    try {
      await ProductsApi.delete(token, l.product.id);
      reload();
    } on ApiException catch (e) {
      if (context.mounted) _say(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _LoadedList<Listing>(
      load: () => AdminApi.products(token),
      emptyText: 'No products listed yet',
      emptyIcon: Icons.inventory_2_outlined,
      itemBuilder: (context, l, reload) {
        final p = l.product;
        return Card(
          child: ListTile(
            isThreeLine: true,
            leading: SizedBox(
              width: 56,
              height: 56,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: ProductImage(url: p.imageUrl),
              ),
            ),
            title: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${ugx(p.price)}  •  ${p.stock} in stock'),
                Text('Seller: ${l.sellerName}', style: theme.textTheme.bodySmall),
                if (p.stock == 0)
                  Text('SOLD OUT',
                      style: TextStyle(
                          color: theme.colorScheme.error, fontWeight: FontWeight.bold, fontSize: 12)),
              ],
            ),
            trailing: IconButton(
              tooltip: 'Delete product',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(context, l, reload),
            ),
          ),
        );
      },
    );
  }
}

// ------------------------------------------------------------------- activity

class _ActivityTab extends StatelessWidget {
  final String token;
  const _ActivityTab({required this.token});

  (IconData, Color?) _iconFor(String action) {
    final a = action.toLowerCase();
    final red = Colors.red.shade400;
    if (a.contains('failed') || a.contains('blocked') || a.contains('suspended')) {
      return (Icons.warning_amber_rounded, red);
    }
    if (a.contains('deleted')) return (Icons.delete_outline, red);
    if (a.contains('logged')) return (Icons.login, null);
    if (a.contains('registered')) return (Icons.person_add_alt, null);
    if (a.contains('product')) return (Icons.inventory_2_outlined, null);
    return (Icons.bolt, null);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _LoadedList<ActivityEntry>(
      load: () => AdminApi.activity(token),
      emptyText: 'No activity recorded yet',
      emptyIcon: Icons.history,
      itemBuilder: (context, e, reload) {
        final (icon, color) = _iconFor(e.action);
        final who = e.role == null ? e.actor : '${e.actor} (${e.role})';
        return Card(
          child: ListTile(
            isThreeLine: true,
            leading: Icon(icon, color: color),
            title: Text(e.action, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(who),
                if (e.detail != null && e.detail!.isNotEmpty) Text(e.detail!),
                Text(fmtTime(e.createdAt), style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        );
      },
    );
  }
}
