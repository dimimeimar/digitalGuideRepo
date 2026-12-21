import 'package:flutter/material.dart';

String? validateEmail(String? v) =>
    (v == null || !v.contains('@')) ? 'Δώστε ένα έγκυρο email' : null;

String? validatePassword(String? v) =>
    (v == null || v.length < 6) ? 'Τουλάχιστον 6 χαρακτήρες' : null;

/// Κοινή διάταξη για τις οθόνες σύνδεσης, εγγραφής και επαναφοράς.
class AuthForm extends StatelessWidget {
  const AuthForm({
    super.key,
    required this.title,
    required this.formKey,
    required this.children,
  });

  final String title;
  final GlobalKey<FormState> formKey;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            for (final child in children) ...[child, const SizedBox(height: 12)],
          ],
        ),
      ),
    );
  }
}

/// Κουμπί που δείχνει δείκτη φόρτωσης όσο τρέχει η ενέργεια.
class BusyButton extends StatelessWidget {
  const BusyButton({
    super.key,
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  final String label;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: busy ? null : onPressed,
      child: busy
          ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(label),
    );
  }
}
