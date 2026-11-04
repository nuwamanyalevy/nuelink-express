import 'package:flutter/material.dart';
import 'api.dart';
import 'screens/admin_screen.dart';
import 'screens/buyer_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/seller_screen.dart';
import 'widgets.dart';

void main() => runApp(const NueLinkApp());

class NueLinkApp extends StatelessWidget {
  const NueLinkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NueLink Express',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF8D5A2B)),
        scaffoldBackgroundColor: const Color(0xFFFFF3D6), // light yellow-cream
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF7B4B1E),
          foregroundColor: Colors.white,
        ),
        cardTheme: const CardThemeData(color: Color(0xFFFFFBF0)),
      ),
      // Footer under every screen; hidden while the keyboard is open.
      builder: (context, child) {
        final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
        return Column(
          children: [
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeBottom: true,
                child: child ?? const SizedBox.shrink(),
              ),
            ),
            if (!keyboardOpen) const AppFooter(),
          ],
        );
      },
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  Session? _session;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    var s = await Session.load();
    if (s != null && !await Api.tokenStillValid(s.token)) {
      await Session.clear();
      s = null;
    }
    if (mounted) {
      setState(() {
        _session = s;
        _loading = false;
      });
    }
  }

  Future<void> _logout() async {
    await Session.clear();
    if (mounted) setState(() => _session = null);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final s = _session;
    if (s == null) {
      return LoginScreen(onAuthed: (session) => setState(() => _session = session));
    }
    return switch (s.role) {
      'seller' => SellerScreen(session: s, onLogout: _logout),
      'buyer' => BuyerScreen(session: s, onLogout: _logout),
      'admin' => AdminScreen(session: s, onLogout: _logout),
      _ => HomeScreen(session: s, onLogout: _logout),
    };
  }
}
