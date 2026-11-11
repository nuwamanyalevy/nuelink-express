import 'package:flutter/material.dart';
import 'api.dart';
import 'cart.dart';
import 'screens/admin_screen.dart';
import 'screens/buyer_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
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
        scaffoldBackgroundColor: const Color(0xFFFFF3D6),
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
  final Cart _cart = Cart();
  String? Function()? _afterLogin; // what to do once a guest has signed in
  String? _notice; // message shown on the marketplace after signing in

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
    _cart.clear();
    if (mounted) {
      setState(() {
        _session = null;
        _notice = null;
      });
    }
  }

  void _onAuthed(Session s) {
    String? note;
    if (s.role == 'buyer') note = _afterLogin?.call();
    _afterLogin = null;
    setState(() {
      _session = s;
      _notice = note;
    });
    // close the login and register screens that are open on top
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  void _openAuth({bool register = false, String role = 'buyer'}) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => register
          ? RegisterScreen(onAuthed: _onAuthed, initialRole: role)
          : LoginScreen(onAuthed: _onAuthed),
    ));
  }

  Future<void> _needLogin(String message, String? Function() after) async {
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.lock_outline, size: 36),
        title: const Text('Sign in to continue'),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, 'cancel'), child: const Text('Not now')),
          OutlinedButton(onPressed: () => Navigator.pop(ctx, 'register'), child: const Text('Create account')),
          FilledButton(onPressed: () => Navigator.pop(ctx, 'login'), child: const Text('Log in')),
        ],
      ),
    );
    if (!mounted || choice == null || choice == 'cancel') return;
    _afterLogin = after;
    _openAuth(register: choice == 'register');
  }

  Future<void> _startSelling() async {
    if (_session == null) {
      _afterLogin = null;
      _openAuth(register: true, role: 'seller');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create a seller account'),
        content: const Text(
            'You are signed in as a buyer. To sell, you need a seller account. You will be logged out first.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Log out and continue')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _logout();
    if (mounted) _openAuth(register: true, role: 'seller');
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final s = _session;
    if (s == null || s.role == 'buyer') {
      return BuyerScreen(
        key: ValueKey(s?.id ?? 0),
        session: s,
        cart: _cart,
        notice: _notice,
        onNeedLogin: _needLogin,
        onOpenAuth: _openAuth,
        onSell: _startSelling,
        onLogout: _logout,
      );
    }
    return switch (s.role) {
      'seller' => SellerScreen(session: s, onLogout: _logout),
      'admin' => AdminScreen(session: s, onLogout: _logout),
      _ => HomeScreen(session: s, onLogout: _logout),
    };
  }
}
