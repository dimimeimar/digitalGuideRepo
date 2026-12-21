import 'package:flutter/material.dart';

import 'core/app_scope.dart';
import 'core/theme.dart';
import 'features/auth/login_screen.dart';
import 'features/home/home_shell.dart';

class DigitalGuideApp extends StatelessWidget {
  const DigitalGuideApp({super.key, required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      services: services,
      child: MaterialApp(
        title: 'Ψηφιακός Ξεναγός',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const _AuthGate(),
      ),
    );
  }
}

/// Αλλάζει αυτόματα οθόνη όταν ο χρήστης συνδεθεί ή αποσυνδεθεί.
class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final auth = AppScope.of(context).auth;
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) =>
          auth.isLoggedIn ? const HomeShell() : const LoginScreen(),
    );
  }
}
