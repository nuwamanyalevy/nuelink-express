import 'package:flutter/material.dart';
import '../api.dart';

class HomeScreen extends StatelessWidget {
  final Session session;
  final VoidCallback onLogout;
  const HomeScreen({super.key, required this.session, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    final (icon, title, note) = switch (session.role) {
      'seller' => (Icons.storefront, 'Seller dashboard', 'Your products and orders will appear here.'),
      'admin' => (Icons.admin_panel_settings, 'Admin panel', 'Manage users, products and orders here.'),
      _ => (Icons.shopping_bag_outlined, 'Marketplace', 'Browse products and add them to your cart.'),
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('NueLink Express'),
        actions: [IconButton(icon: const Icon(Icons.logout), tooltip: 'Log out', onPressed: onLogout)],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 72, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 16),
              Text('Welcome, ${session.name}', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              Chip(label: Text(session.role.toUpperCase())),
              const SizedBox(height: 24),
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              Text(note, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
