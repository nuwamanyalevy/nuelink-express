import 'dart:async';
import 'package:flutter/material.dart';
import '../api.dart';
import '../cart.dart';
import '../orders_api.dart';
import '../products_api.dart';

/// Mobile money payment: ask for the number, send the request, wait for the
/// customer to approve on their phone, then show the result. When the payment
/// succeeds the cart screen closes too and the buyer is back on the marketplace.
Future<void> showPaymentDialog(BuildContext context, Cart cart, String token) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _PaymentDialog(cart: cart, token: token),
  );
  if (cart.items.isEmpty && context.mounted) {
    Navigator.of(context).pop();
  }
}

enum _Stage { phone, waiting, paid, failed }

class _PaymentDialog extends StatefulWidget {
  final Cart cart;
  final String token;
  const _PaymentDialog({required this.cart, required this.token});

  @override
  State<_PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<_PaymentDialog> {
  final _phone = TextEditingController();
  _Stage _stage = _Stage.phone;
  Order? _order;
  String? _error;
  bool _busy = false;
  bool _checking = false;
  Timer? _poll;
  late final int _amount;

  @override
  void initState() {
    super.initState();
    _amount = widget.cart.total;
    OrdersApi.myPhone(widget.token).then((p) {
      if (p != null && p.isNotEmpty && mounted && _phone.text.isEmpty) _phone.text = p;
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _pay() async {
    if (_phone.text.trim().isEmpty) {
      setState(() => _error = 'Enter your mobile money number');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final o = await OrdersApi.place(widget.token, widget.cart.items, _phone.text);
      if (!mounted) return;
      setState(() {
        _order = o;
        _stage = _Stage.waiting;
      });
      _poll = Timer.periodic(const Duration(seconds: 3), (_) => _check());
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _check() async {
    final id = _order?.id;
    if (id == null || _checking) return;
    _checking = true;
    try {
      final o = await OrdersApi.get(widget.token, id);
      if (!mounted) return;
      if (o.status == 'paid') {
        _poll?.cancel();
        widget.cart.clear();
        setState(() {
          _order = o;
          _stage = _Stage.paid;
        });
      } else if (o.status == 'failed') {
        _poll?.cancel();
        setState(() {
          _order = o;
          _stage = _Stage.failed;
        });
      }
    } on ApiException catch (_) {
      // temporary network problem: keep waiting
    } finally {
      _checking = false;
    }
  }

  Future<void> _cancel() async {
    final id = _order?.id;
    _poll?.cancel();
    if (id != null) {
      try {
        await OrdersApi.cancel(widget.token, id);
      } on ApiException catch (_) {
        // it may have just been paid or failed: show that result instead
        await _check();
        if (!mounted) return;
        if (_stage != _Stage.waiting) return;
      }
    }
    if (mounted) Navigator.of(context).pop();
  }

  Widget _body(ThemeData theme) {
    final primary = theme.colorScheme.primary;
    final title = theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold);

    switch (_stage) {
      case _Stage.phone:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.phone_android, size: 48, color: primary),
            const SizedBox(height: 12),
            Text('Pay with mobile money', style: title, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text('Amount to pay: ${ugx(_amount)}', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Mobile money number',
                hintText: '0772 123 456',
                prefixIcon: Icon(Icons.dialpad),
                border: OutlineInputBorder(),
              ),
              onSubmitted: (_) => _pay(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ],
          ],
        );
      case _Stage.waiting:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.phone_android, size: 56, color: primary),
            const SizedBox(height: 16),
            Text('Check your phone', style: title, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            Text(
              'A payment request of ${ugx(_amount)} has been sent to ${_phone.text.trim()}.\n\n'
              'Enter your mobile money PIN on your phone to approve it.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            const LinearProgressIndicator(),
            const SizedBox(height: 8),
            Text('Waiting for your approval...', style: theme.textTheme.bodySmall),
            const SizedBox(height: 8),
            Text('Test mode: no real money is moved.', style: theme.textTheme.bodySmall),
          ],
        );
      case _Stage.paid:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle, size: 56, color: primary),
            const SizedBox(height: 16),
            Text('Payment successful', style: title, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            Text('Order #${_order?.id} - ${ugx(_amount)}\n\nYou can follow it under My orders.',
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text('Test mode: no real money was moved.', style: theme.textTheme.bodySmall),
          ],
        );
      case _Stage.failed:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 56, color: theme.colorScheme.error),
            const SizedBox(height: 16),
            Text('Payment not completed', style: title, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            Text(_order?.reason ?? 'The payment did not go through.', textAlign: TextAlign.center),
            const SizedBox(height: 8),
            const Text('Your cart is still saved.', textAlign: TextAlign.center),
          ],
        );
    }
  }

  List<Widget> _actions() {
    switch (_stage) {
      case _Stage.phone:
        return [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: _busy ? null : _pay,
            child: _busy
                ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : Text('Pay ${ugx(_amount)}'),
          ),
        ];
      case _Stage.waiting:
        return [TextButton(onPressed: _cancel, child: const Text('Cancel payment'))];
      case _Stage.paid:
        return [FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Done'))];
      case _Stage.failed:
        return [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
          FilledButton(
            onPressed: () => setState(() {
              _stage = _Stage.phone;
              _order = null;
              _error = null;
            }),
            child: const Text('Try again'),
          ),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: SingleChildScrollView(child: _body(Theme.of(context))),
      ),
      actions: _actions(),
    );
  }
}
