import 'package:flutter/foundation.dart';

import 'auth_repository.dart';

class AuthController extends ChangeNotifier {
  AuthController(this.repository) {
    final source = repository;
    if (source is SessionExpiryRepository) {
      (source as SessionExpiryRepository).onSessionExpired = _expireSession;
    }
  }

  final AuthRepository repository;
  AuthUser? _user;
  bool _initialized = false;
  bool _busy = false;
  String? _startupNotice;
  bool _canRetryRestore = false;
  bool get canRetryRestore => _canRetryRestore;
  int _expiryVersion = 0;
  int get expiryVersion => _expiryVersion;

  void _expireSession() {
    _user = null;
    _startupNotice = sessionExpiredMessage;
    _canRetryRestore = false;
    _expiryVersion++;
    notifyListeners();
  }

  @override
  void dispose() {
    final source = repository;
    if (source is SessionExpiryRepository) {
      (source as SessionExpiryRepository).onSessionExpired = null;
    }
    super.dispose();
  }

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
    _startupNotice = null;
    _canRetryRestore = false;
    try {
      _user = await repository.restoreSession();
    } on AuthFailure catch (error) {
      _user = null;
      _startupNotice = error.message;
      _canRetryRestore = error.canRetry;
    } catch (_) {
      _user = null;
      _startupNotice = 'Sesi tidak dapat dipulihkan. Silakan masuk kembali.';
      _canRetryRestore = true;
    }
    _initialized = true;
    notifyListeners();
  }

  Future<void> retryRestoreSession() async {
    if (_busy || !_canRetryRestore) return;
    _busy = true;
    _initialized = false;
    try {
      await initialize();
    } finally {
      _busy = false;
    }
  }

  Future<void> signIn(String email, String password) async {
    if (_busy) throw const AuthFailure('Tunggu hingga proses selesai.');
    _busy = true;
    try {
      _user = await repository.signIn(email, password);
      _startupNotice = null;
      _canRetryRestore = false;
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
    } on AuthFailure {
      rethrow;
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
      if (_user == null) throw const AuthFailure(sessionExpiredMessage);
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
