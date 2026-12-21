import 'package:flutter/foundation.dart';

import '../models/user_profile.dart';
import '../repositories/auth_repository.dart';

/// Λογαριασμοί στη μνήμη, για ανάπτυξη χωρίς backend.
/// Έτοιμος λογαριασμός: demo@demo.gr / 123456
class FakeAuthRepository extends ChangeNotifier implements AuthRepository {
  FakeAuthRepository({this.latency = const Duration(milliseconds: 300)}) {
    _accounts['demo@demo.gr'] = _Account(
      id: 'demo-user',
      name: 'Demo Χρήστης',
      password: '123456',
    );
  }

  /// Τεχνητή καθυστέρηση, για να φαίνονται οι ενδείξεις φόρτωσης.
  final Duration latency;

  final Map<String, _Account> _accounts = {};
  UserProfile? _user;

  @override
  UserProfile? get currentUser => _user;

  @override
  bool get isLoggedIn => _user != null;

  String _key(String email) => email.trim().toLowerCase();

  Future<void> _wait() => Future<void>.delayed(latency);

  @override
  Future<void> signIn(String email, String password) async {
    await _wait();
    final key = _key(email);
    final account = _accounts[key];
    if (account == null || account.password != password) {
      throw const AuthException('Λάθος email ή κωδικός');
    }
    _user = UserProfile(id: account.id, email: key, displayName: account.name);
    notifyListeners();
  }

  /// Συνδέει αμέσως τον χρήστη, όπως το Supabase όταν η επαλήθευση email είναι κλειστή.
  @override
  Future<void> signUp(String name, String email, String password) async {
    await _wait();
    final key = _key(email);
    if (_accounts.containsKey(key)) {
      throw const AuthException('Το email χρησιμοποιείται ήδη');
    }
    final account = _Account(
      id: 'user-${_accounts.length + 1}',
      name: name,
      password: password,
    );
    _accounts[key] = account;
    _user = UserProfile(id: account.id, email: key, displayName: name);
    notifyListeners();
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    await _wait();
  }

  @override
  Future<void> updateDisplayName(String name) async {
    await _wait();
    final user = _user;
    if (user == null) return;
    _accounts[user.email]?.name = name;
    _user = user.copyWith(displayName: name);
    notifyListeners();
  }

  @override
  Future<void> signOut() async {
    _user = null;
    notifyListeners();
  }
}

class _Account {
  _Account({required this.id, required this.name, required this.password});

  final String id;
  String name;
  final String password;
}
