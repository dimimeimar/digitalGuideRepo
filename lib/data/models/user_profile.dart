/// Ο συνδεδεμένος χρήστης (πίνακας `profiles`).
class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.displayName,
    this.isAdmin = false,
  });

  final String id;
  final String email;
  final String displayName;
  final bool isAdmin;

  UserProfile copyWith({String? displayName}) => UserProfile(
        id: id,
        email: email,
        displayName: displayName ?? this.displayName,
        isAdmin: isAdmin,
      );
}
