/// Public account data. Passwords and session credentials never belong here.
class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.avatarUrl,
  });

  final int id;
  final String name;
  final String email;
  final String phone;
  final String? avatarUrl;
}
