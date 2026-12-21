import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/ui.dart';
import '../../data/repositories/auth_repository.dart';
import 'auth_form.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = AppScope.of(context).auth;
    setState(() => _busy = true);
    try {
      await auth.signIn(_email.text.trim(), _password.text);
    } on AuthException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      // Μετά από επιτυχή σύνδεση το widget έχει ήδη αντικατασταθεί.
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthForm(
      title: 'Σύνδεση',
      formKey: _formKey,
      children: [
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
        BusyButton(label: 'Σύνδεση', busy: _busy, onPressed: _login),
        const OutlinedButton(
          onPressed: null,
          child: Text('Σύνδεση με Google (σύντομα)'),
        ),
        TextButton(
          onPressed: () => openScreen(context, const ForgotPasswordScreen()),
          child: const Text('Ξέχασα τον κωδικό μου'),
        ),
        TextButton(
          onPressed: () => openScreen(context, const RegisterScreen()),
          child: const Text('Δημιουργία λογαριασμού'),
        ),
        if (!AppScope.of(context).usesBackend)
          Text(
            'Δοκιμαστική λειτουργία: τα δεδομένα δεν αποθηκεύονται στη βάση.',
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: Theme.of(context).colorScheme.error),
          ),
      ],
    );
  }
}
