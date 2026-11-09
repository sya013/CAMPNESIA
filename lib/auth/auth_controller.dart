import 'package:flutter/foundation.dart';

import 'auth_repository.dart';

class AuthController extends ChangeNotifier {
  AuthController(this.repository);

  final AuthRepository repository;
  AuthUser? _user;
  bool _initialized = false;
  bool _busy = false;
  String? _startupNotice;

  AuthUser? get user => _user;
  bool get isSignedIn => _user != null;
  bool get initialized => _initialized;
  bool get isDemo => repository.isDemo;
  String? get startupNotice => _startupNotice;

  Future<AuthUser> register(RegistrationInput input) async {
    if (_busy) throw const AuthFailure('Tunggu hingga proses selesai.');
    _busy = true;
    try {
      return await repository.register(input);
    } finally {
      _busy = false;
    }
  }

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      _user = await repository.restoreSession();
    } catch (_) {
      _user = null;
      _startupNotice = 'Sesi tidak dapat dipulihkan. Silakan masuk kembali.';
    }
    _initialized = true;
    notifyListeners();
  }

  Future<void> signIn(String email, String password) async {
    if (_busy) throw const AuthFailure('Tunggu hingga proses selesai.');
    _busy = true;
    try {
      _user = await repository.signIn(email, password);
      _startupNotice = null;
      notifyListeners();
    } on AuthFailure {
      rethrow;
    } catch (_) {
      throw const AuthFailure(
        'Sesi belum dapat disimpan. Periksa izin penyimpanan lalu coba lagi.',
      );
    } finally {
      _busy = false;
    }
  }

  Future<void> signOut() async {
    if (_busy) throw const AuthFailure('Tunggu hingga proses selesai.');
    _busy = true;
    try {
      // Only report logout complete once persistent session deletion succeeds.
      await repository.signOut();
      _user = null;
      _startupNotice = null;
      notifyListeners();
    } catch (_) {
      throw const AuthFailure(
          'Sesi belum dapat dihapus. Silakan coba keluar lagi.');
    } finally {
      _busy = false;
    }
  }

  Future<void> updateProfile(ProfileInput input) async {
    if (_busy) throw const AuthFailure('Tunggu hingga proses selesai.');
    if (_user == null) throw const AuthFailure('Silakan masuk kembali.');
    final service = repository;
    if (service is! ProfileRepository) {
      throw const AuthFailure(
          'Edit profil tidak tersedia pada konfigurasi ini.');
    }
    _busy = true;
    try {
      final updated = await (service as ProfileRepository).updateProfile(input);
      if (updated.id != _user!.id) {
        throw const AuthFailure('Data akun tidak sesuai.');
      }
      _user = updated;
      notifyListeners();
    } on AuthFailure {
      rethrow;
    } catch (_) {
      throw const AuthFailure(
          'Profil belum dapat disimpan. Silakan coba lagi.');
    } finally {
      _busy = false;
    }
  }
}
