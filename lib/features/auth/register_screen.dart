import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/ui.dart';
import '../../data/repositories/auth_repository.dart';
import 'auth_form.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = AppScope.of(context).auth;
    final email = _email.text.trim();
    setState(() => _busy = true);
    try {
      await auth.signUp(_name.text.trim(), email, _password.text);
      if (!mounted) return;
      if (auth.isLoggedIn) {
        // Η αρχική οθόνη έχει ήδη αντικαταστήσει τη σύνδεση: κλείνουμε τις οθόνες από πάνω.
        Navigator.of(context).popUntil((route) => route.isFirst);
      } else {
        showMessage(context, 'Ο λογαριασμός δημιουργήθηκε. Συνδεθείτε.');
        Navigator.of(context).pop();
      }
    } on AuthException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthForm(
      title: 'Εγγραφή',
      formKey: _formKey,
      children: [
        TextFormField(
          controller: _name,
          decoration: const InputDecoration(labelText: 'Όνομα'),
          validator: (v) =>
              (v == null || v.trim().isEmpty) ? 'Δώστε όνομα' : null,
        ),
        TextFormField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Email'),
          validator: validateEmail,
        ),
        TextFormField(
          controller: _password,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Κωδικός'),
          validator: validatePassword,
        ),
        BusyButton(label: 'Εγγραφή', busy: _busy, onPressed: _register),
      ],
    );
  }
}
