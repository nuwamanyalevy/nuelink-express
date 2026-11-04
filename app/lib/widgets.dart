import 'package:flutter/material.dart';

class ProductImage extends StatelessWidget {
  final String? url;
  final BoxFit fit;
  const ProductImage({super.key, this.url, this.fit = BoxFit.cover});

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      color: Colors.grey.shade200,
      alignment: Alignment.center,
      child: const Icon(Icons.image_outlined, size: 40, color: Colors.grey),
    );
    final u = url;
    if (u == null) return placeholder;
    return Image.network(
      u,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, _, _) => placeholder,
      loadingBuilder: (context, child, progress) => progress == null ? child : placeholder,
    );
  }
}

/// Brown footer shown at the bottom of every screen.
class AppFooter extends StatelessWidget {
  const AppFooter({super.key});

  static const motto = 'The only trusted place for your product sale and purchases';

  @override
  Widget build(BuildContext context) {
    const cream = Color(0xFFFFF3D6);
    return Material(
      color: const Color(0xFF5D3A1A),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                motto,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: cream,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Buy  •  Sell  •  Pay with mobile money',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xCCFFF3D6), fontSize: 11),
              ),
              const SizedBox(height: 2),
              Text(
                '© ${DateTime.now().year} NueLink Express. All rights reserved.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0x99FFF3D6), fontSize: 10),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Golden header banner with a short description for customers.
class WelcomeBanner extends StatelessWidget {
  final String title;
  final String text;
  const WelcomeBanner({super.key, required this.title, required this.text});

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF4A2C0F);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [Color(0xFFF6C453), Color(0xFFE8A93B)]),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: ink,
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 4),
          Text(text, style: const TextStyle(color: ink, fontSize: 13)),
        ],
      ),
    );
  }
}
