import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import 'auth_form.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = AppScope.of(context).auth;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    await auth.sendPasswordReset(_email.text.trim());
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Δοκιμαστική λειτουργία: δεν στάλθηκε email.'),
      ),
    );
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return AuthForm(
      title: 'Επαναφορά κωδικού',
      formKey: _formKey,
      children: [
        TextFormField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Email'),
          validator: validateEmail,
        ),
        BusyButton(label: 'Αποστολή συνδέσμου', busy: _busy, onPressed: _send),
      ],
    );
  }
}
