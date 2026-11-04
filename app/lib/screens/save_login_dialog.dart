import 'package:flutter/material.dart';

/// Returns true if the user chose to save their login details.
Future<bool?> askToSaveLogin(BuildContext context, String email) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.lock_outline, size: 36),
      title: const Text('Save your login details?'),
      content: Text(
        'Sign in faster next time on this device.\n\n'
        'Save $email and your password? They are kept in secure storage on '
        'this device only, and you can remove them any time from the login screen.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Not now')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
      ],
    ),
  );
}
