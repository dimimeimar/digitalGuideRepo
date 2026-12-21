import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../models/user_profile.dart';
import '../repositories/auth_repository.dart';

/// Σύνδεση με Supabase Auth. Το όνομα και ο ρόλος διαβάζονται από τον πίνακα profiles.
class SupabaseAuthRepository extends ChangeNotifier implements AuthRepository {
  SupabaseAuthRepository(this._client) {
    _subscription = _client.auth.onAuthStateChange.listen(
      (state) => unawaited(_syncUser(state.session?.user)),
    );
    unawaited(_syncUser(_client.auth.currentUser));
  }

  final sb.SupabaseClient _client;
  late final StreamSubscription<sb.AuthState> _subscription;
  UserProfile? _user;

  @override
  UserProfile? get currentUser => _user;

  @override
  bool get isLoggedIn => _user != null;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }

  Future<void> _syncUser(sb.User? user) async {
    if (user == null) {
      if (_user != null) {
        _user = null;
        notifyListeners();
      }
      return;
    }
    var name = (user.email ?? '').split('@').first;
    var isAdmin = false;
    try {
      final row = await _client
          .from('profiles')
          .select('display_name, role')
          .eq('id', user.id)
          .maybeSingle();
      if (row != null) {
        name = (row['display_name'] as String?) ?? name;
        isAdmin = row['role'] == 'admin';
      }
    } catch (e) {
      debugPrint('Δεν φορτώθηκε το προφίλ: $e');
    }
    _user = UserProfile(
      id: user.id,
      email: user.email ?? '',
      displayName: name,
      isAdmin: isAdmin,
    );
    notifyListeners();
  }

  AuthException _translate(sb.AuthException e) {
    switch (e.code) {
      case 'invalid_credentials':
        return const AuthException('Λάθος email ή κωδικός');
      case 'email_not_confirmed':
        return const AuthException('Το email δεν έχει επαληθευτεί ακόμη');
      case 'user_already_exists':
        return const AuthException('Το email χρησιμοποιείται ήδη');
      case 'weak_password':
        return const AuthException('Ο κωδικός είναι πολύ αδύναμος');
      case 'over_email_send_rate_limit':
      case 'over_request_rate_limit':
        return const AuthException('Πολλές προσπάθειες, δοκιμάστε αργότερα');
      default:
        return AuthException(e.message);
    }
  }

  static const _networkError =
      AuthException('Πρόβλημα σύνδεσης, δοκιμάστε ξανά');

  @override
  Future<void> signIn(String email, String password) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      await _syncUser(response.user);
    } on sb.AuthException catch (e) {
      throw _translate(e);
    } on Object {
      throw _networkError;
    }
  }

  /// Με κλειστή επαλήθευση email η εγγραφή δίνει αμέσως session και ο χρήστης μπαίνει.
  /// Με ενεργή επαλήθευση δεν υπάρχει session: ο χρήστης πρέπει πρώτα να επιβεβαιώσει το email.
  @override
  Future<void> signUp(String name, String email, String password) async {
    try {
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'display_name': name},
      );
      // Με ενεργή επαλήθευση, ένα email που υπάρχει ήδη δεν δίνει σφάλμα αλλά user χωρίς identities.
      final identities = response.user?.identities;
      if (identities != null && identities.isEmpty) {
        throw const AuthException('Το email χρησιμοποιείται ήδη');
      }
      if (response.session != null) {
        await _syncUser(response.user);
      }
    } on sb.AuthException catch (e) {
      throw _translate(e);
    } on AuthException {
      rethrow;
    } on Object {
      throw _networkError;
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(email.trim());
    } on sb.AuthException catch (e) {
      throw _translate(e);
    } on Object {
      throw _networkError;
    }
  }

  @override
  Future<void> updateDisplayName(String name) async {
    final user = _user;
    if (user == null) return;
    try {
      await _client
          .from('profiles')
          .update({'display_name': name}).eq('id', user.id);
      _user = user.copyWith(displayName: name);
      notifyListeners();
    } catch (e) {
      debugPrint('Δεν αποθηκεύτηκε το όνομα: $e');
    }
  }

  @override
  Future<void> signOut() async {
    await _client.auth.signOut();
    await _syncUser(null);
  }
}
