import 'package:flutter/material.dart';
import '../api.dart';
import '../saved_login.dart';
import 'register_screen.dart';
import 'save_login_dialog.dart';

class LoginScreen extends StatefulWidget {
  final void Function(Session) onAuthed;
  const LoginScreen({super.key, required this.onAuthed});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _hide = true;
  String? _error;
  SavedLogin? _saved;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  /// nuelink@gmail.com -> n***k@gmail.com
  String _mask(String email) {
    final at = email.indexOf('@');
    if (at <= 0) return '***';
    final local = email.substring(0, at);
    final domain = email.substring(at);
    if (local.length <= 2) return '${local[0]}***$domain';
    return '${local[0]}***${local[local.length - 1]}$domain';
  }

  // The saved details are only remembered in memory here, never put in the boxes.
  Future<void> _loadSaved() async {
    final s = await SavedLogin.load();
    if (s == null || !mounted) return;
    setState(() {
      _saved = s;
    });
  }

  Future<void> _forget() async {
    await SavedLogin.forget();
    if (!mounted) return;
    setState(() {
      _saved = null;
      _email.clear();
      _password.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Saved login removed from this device')),
    );
  }

  Future<void> _quickLogin() async {
    final s = _saved;
    if (s == null || s.password == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final session = await Api.login(s.email, s.password!);
      widget.onAuthed(session);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = 'Saved login could not be used: ${e.message}');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _offerToSave() async {
    final email = _email.text.trim();
    final saved = _saved;
    if (saved != null && saved.email == email && saved.password == _password.text) return;
    if (!mounted) return;
    final yes = await askToSaveLogin(context, email);
    if (yes == true) await SavedLogin.save(email, _password.text);
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final s = await Api.login(_email.text, _password.text);
      await _offerToSave();
      widget.onAuthed(s);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final saved = _saved;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(Icons.storefront, size: 64, color: theme.colorScheme.primary),
                    const SizedBox(height: 8),
                    Text('NueLink Express',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text('Buy and sell, paid by mobile money',
                        textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
                    const SizedBox(height: 28),
                    if (saved != null && saved.password != null) ...[
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.verified_user_outlined, color: theme.colorScheme.primary),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text('Saved login on this device\n${_mask(saved.email)}'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              FilledButton(
                                onPressed: _loading ? null : _quickLogin,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  child: Text('Continue as ${_mask(saved.email)}'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Center(
                        child: Text('or log in with another account', style: theme.textTheme.bodySmall),
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                          labelText: 'Email', prefixIcon: Icon(Icons.email_outlined), border: OutlineInputBorder()),
                      validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _password,
                      obscureText: _hide,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(_hide ? Icons.visibility : Icons.visibility_off),
                          onPressed: () => setState(() => _hide = !_hide),
                        ),
                      ),
                      validator: (v) => (v == null || v.isEmpty) ? 'Enter your password' : null,
                      onFieldSubmitted: (_) => _submit(),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _loading ? null : _submit,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: _loading
                            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Log in'),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => RegisterScreen(onAuthed: widget.onAuthed)),
                      ),
                      child: const Text('Create an account'),
                    ),
                    if (saved != null)
                      TextButton.icon(
                        onPressed: _forget,
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text('Forget saved login'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
