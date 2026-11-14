import 'dart:convert';

import '../auth_repository.dart';
import 'demo_account.dart';
import 'demo_session_store.dart';

/// Local demo only. Preferences can be edited and are NOT a security boundary.
class DemoAuthRepository implements AuthRepository {
  DemoAuthRepository(this.store, {this.enabled = DemoAccount.enabled});

  final DemoSessionStore store;
  final bool enabled;

  @override
  bool get isDemo => enabled;

  @override
  Future<AuthUser> register(RegistrationInput input) async =>
      throw const AuthFailure(
          'Pendaftaran tidak tersedia pada konfigurasi ini.');

  Map<String, Object> get _session => {
        'mode': 'demo',
        'version': 1,
        'signedIn': true,
        'id': DemoAccount.user.id,
        'name': DemoAccount.user.name,
        'email': DemoAccount.user.email,
        'phone': DemoAccount.user.phone,
      };

  @override
  Future<AuthUser?> restoreSession() async {
    final saved = await store.read();
    if (saved == null) return null;
    if (enabled) {
      try {
        final data = jsonDecode(saved);
        if (data is Map<String, dynamic> &&
            data.length == _session.length &&
            _session.entries.every((entry) => data[entry.key] == entry.value)) {
          return DemoAccount.user;
        }
      } on FormatException {
        // Invalid/old data is discarded; never infer a real user from it.
      }
    }
    await store.clear();
    return null;
  }

  @override
  Future<AuthUser> signIn(String email, String password) async {
    if (!enabled) {
      throw const AuthFailure('Layanan masuk belum tersedia.');
    }
    if (email.trim().toLowerCase() != DemoAccount.email ||
        password != DemoAccount.password) {
      throw const AuthFailure(
        'Email atau kata sandi tidak sesuai.',
      );
    }
    // No submitted credential is serialized, logged, hashed or persisted.
    await store.write(jsonEncode(_session));
    return DemoAccount.user;
  }

  @override
  Future<void> signOut() => store.clear();
}
