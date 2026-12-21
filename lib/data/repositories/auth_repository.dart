import 'package:flutter/foundation.dart';

import '../models/user_profile.dart';

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Σύνδεση και προφίλ χρήστη.
/// Σήμερα: FakeAuthRepository. Αργότερα: υλοποίηση με Supabase Auth.
abstract class AuthRepository implements Listenable {
  UserProfile? get currentUser;
  bool get isLoggedIn;

  Future<void> signIn(String email, String password);
  Future<void> signUp(String name, String email, String password);
  Future<void> sendPasswordReset(String email);
  Future<void> updateDisplayName(String name);
  Future<void> signOut();
}
