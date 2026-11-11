import 'package:flutter/material.dart';

class _Page extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Page({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: ListView(padding: const EdgeInsets.all(20), children: children),
        ),
      ),
    );
  }
}

Widget _heading(BuildContext context, String text) => Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 6),
      child: Text(text,
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.bold, color: const Color(0xFF7B4B1E))),
    );

class InfoScreen extends StatelessWidget {
  const InfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _Page(title: 'Info', children: [
      _heading(context, 'How buying works'),
      const Text('1. Browse and search products. You do not need an account for this.\n'
          '2. Sign in or create an account when you are ready to buy.\n'
          '3. Add items to the cart and tap Payment.\n'
          '4. Enter your mobile money number and approve the payment with your PIN on your phone.\n'
          '5. Follow your order under My orders in the menu.'),
      _heading(context, 'Mobile money numbers'),
      const Text('MTN: 077, 078, 076 and 079.\nAirtel: 070, 075, 074 and 073.\n'
          'The network is chosen from the number you enter.'),
      _heading(context, 'Selling'),
      const Text('Open the menu and choose Sell on NueLink Express. Create a seller account, then add '
          'products with photos, prices and stock. Paid orders for your products appear in your dashboard.'),
    ]);
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _Page(title: 'About us', children: [
      _heading(context, 'NueLink Express'),
      const Text('NueLink Express is a mobile marketplace where sellers list products and buyers '
          'pay with mobile money.'),
      _heading(context, 'What we offer'),
      const Text('For buyers: browse and search every product, save favourites, and pay from your phone.\n'
          'For sellers: list products with photos, prices and stock, and see paid orders.'),
      _heading(context, 'Our motto'),
      const Text('The only trusted place for your product sale and purchases.',
          style: TextStyle(fontStyle: FontStyle.italic)),
    ]);
  }
}

class FaqScreen extends StatelessWidget {
  const FaqScreen({super.key});

  static const _items = [
    ('Do I need an account to browse?',
        'No. Browse and search freely. You sign in only when you add something to the cart.'),
    ('How do I pay?',
        'Open your cart and tap Payment. Enter your MTN or Airtel mobile money number, then approve the request with your PIN on your phone.'),
    ('Which numbers can I use?', 'MTN: 077, 078, 076 and 079.\nAirtel: 070, 075, 074 and 073.'),
    ('How do I sell?',
        'Open the menu and choose Sell on NueLink Express. Create a seller account and add your products.'),
    ('Can one account buy and sell?', 'Not yet. An account is either a buyer or a seller account.'),
    ('What if my payment fails?',
        'Your cart is kept. Check the number and try again, or cancel and start over.'),
    ('Where are my orders?', 'Open the menu and choose My orders.'),
  ];

  @override
  Widget build(BuildContext context) {
    return _Page(title: 'FAQs', children: [
      for (final (q, a) in _items)
        Card(
          child: ExpansionTile(
            title: Text(q, style: const TextStyle(fontWeight: FontWeight.w600)),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            expandedAlignment: Alignment.centerLeft,
            children: [Text(a)],
          ),
        ),
    ]);
  }
}
