import 'dart:async';

import 'package:flutter/foundation.dart';

import 'auth_repository.dart';

class AuthController extends ChangeNotifier {
  AuthController(this.repository) {
    _lifecycle?.sessionExpiry.addListener(_onSessionExpired);
  }

  final AuthRepository repository;
  AuthUser? _user;
  bool _initialized = false;
  bool _busy = false;
  String? _startupNotice;
  int _revision = 0;
  int _operation = 0;
  int _sessionRevision = 0;
  int? _expiredGeneration;
  int? _lastExpiredGeneration;
  Future<void>? _restoreAttempt;
  bool _restoringSession = false;
  bool _canRetryRestore = false;
  AuthFailure? _restoreFailure;
  int? _restoreGeneration;
  bool _disposed = false;
  SessionLifecycle? get _lifecycle => repository is SessionLifecycle
      ? repository as SessionLifecycle
      : null;

  void _onSessionExpired() {
    if (_disposed) return;
    final generation = _lifecycle?.sessionGeneration;
    if (generation == null ||
        (_lastExpiredGeneration != null && generation <= _lastExpiredGeneration!)) {
      return;
    }
    _lastExpiredGeneration = generation;
    _expiredGeneration = generation;
    _revision++;
    _operation++;
    _busy = false;
    _sessionRevision++;
    _initialized = true;
    _cancelSessionRestore();
    _restoreFailure = const AuthFailure(
        'Sesi berakhir. Silakan masuk kembali.', statusCode: 401);
    _user = null;
    _startupNotice = 'Sesi berakhir. Silakan masuk kembali.';
    notifyListeners();
  }

  bool _isCurrent(int revision) => !_disposed && revision == _revision;

  void _cancelSessionRestore() {
    if (_restoringSession) _initialized = true;
    _restoringSession = false;
    _canRetryRestore = false;
    _restoreFailure = null;
  }

  void _finishOperation(int operation) {
    if (operation == _operation) _busy = false;
  }

  @override
  void dispose() {
    _lifecycle?.sessionExpiry.removeListener(_onSessionExpired);
    _disposed = true;
    _revision++;
    _cancelSessionRestore();
    super.dispose();
  }

  AuthUser? get user => _user;
  bool get isSignedIn => _user != null;
  bool get initialized => _initialized;
  bool get isDemo => repository.isDemo;
  String? get startupNotice => _startupNotice;
  int get sessionRevision => _sessionRevision;
  int? get expiredSessionGeneration => _expiredGeneration;
  bool get sessionCleanupPending => _lifecycle?.sessionCleanupPending ?? false;
  bool get isRestoringSession => _restoringSession;
  AuthFailure? get restoreFailure => _restoreFailure;
  bool get canRetrySessionRestore => !_disposed && !_busy && !_restoringSession &&
      !isSignedIn && _canRetryRestore &&
      _restoreGeneration == _lifecycle?.sessionGeneration;

  /// Explicit cleanup retry only; never replays the failed business request.
  Future<void> retrySessionCleanup() async {
    if (_disposed) return;
    await _lifecycle?.retrySessionCleanup();
  }

  Future<AuthUser> register(RegistrationInput input) async {
    if (_busy) throw const AuthFailure('Tunggu hingga proses selesai.');
    _busy = true;
    final operation = ++_operation;
    final revision = _revision;
    try {
      final user = await repository.register(input);
      if (!_isCurrent(revision)) {
        throw const AuthFailure('Sesi berubah. Silakan masuk kembali.');
      }
      return user;
    } finally {
      _finishOperation(operation);
    }
  }

  Future<void> initialize() {
    if (_disposed) return Future<void>.value();
    if (_restoringSession && _restoreAttempt != null) return _restoreAttempt!;
    if (_initialized) return Future<void>.value();
    return _restoreAttempt ?? _startSessionRestore();
  }

  /// One explicit attempt per call; concurrent callers share the active Future.
  Future<void> retrySessionRestore() {
    if (_disposed || _busy || isSignedIn) return Future<void>.value();
    if (_restoreAttempt != null) return _restoreAttempt!;
    if (!canRetrySessionRestore) return Future<void>.value();
    return _startSessionRestore();
  }

  Future<void> _startSessionRestore() {
    final wasInitialized = _initialized;
    final completion = Completer<void>();
    final attempt = _restoreAttempt = completion.future;
    final revision = ++_revision;
    _restoringSession = true;
    _canRetryRestore = false;
    _restoreFailure = null;
    // Publish the shared Future before invoking repositories or listeners.
    _restoreSession(revision).then((_) {
      if (identical(_restoreAttempt, attempt)) _restoreAttempt = null;
      completion.complete();
    }, onError: (Object error, StackTrace stack) {
      if (identical(_restoreAttempt, attempt)) _restoreAttempt = null;
      completion.completeError(error, stack);
    });
    if (wasInitialized && _isCurrent(revision)) notifyListeners();
    return attempt;
  }

  Future<void> _restoreSession(int revision) async {
    var generation = _lifecycle?.sessionGeneration;
    try {
      final pending = repository.restoreSession();
      generation = _lifecycle?.sessionGeneration;
      final restored = await pending;
      if (!_isCurrent(revision) || generation != _lifecycle?.sessionGeneration) {
        return;
      }
      _user = restored;
      _sessionRevision++;
      _startupNotice = null;
    } catch (error) {
      if (!_isCurrent(revision) || generation != _lifecycle?.sessionGeneration) {
        return;
      }
      _user = null;
      final failure = error is AuthFailure ? error : const AuthFailure(
          'Sesi tidak dapat dipulihkan. Silakan masuk kembali.');
      _restoreFailure = failure;
      _restoreGeneration = generation;
      _canRetryRestore = failure.kind == AuthFailureKind.network ||
          failure.kind == AuthFailureKind.server;
      _startupNotice = failure.kind == AuthFailureKind.network
          ? 'Koneksi belum tersedia. Sesi tersimpan tetap dipertahankan. Coba pulihkan sesi setelah terhubung.'
          : failure.kind == AuthFailureKind.server
              ? 'Layanan sedang bermasalah. Coba pulihkan sesi lagi nanti.'
              : 'Sesi tidak dapat dipulihkan. Silakan masuk kembali.';
    } finally {
      if (_isCurrent(revision)) {
        _restoringSession = false;
        _initialized = true;
        notifyListeners();
      }
    }
  }

  Future<void> signIn(String email, String password) async {
    if (_busy) throw const AuthFailure('Tunggu hingga proses selesai.');
    _busy = true;
    final operation = ++_operation;
    final revision = ++_revision;
    _cancelSessionRestore();
    // A scheduled redirect for the previous expiry must not interrupt login.
    _expiredGeneration = null;
    try {
      final user = await repository.signIn(email, password);
      if (!_isCurrent(revision)) {
        throw const AuthFailure('Sesi berubah. Silakan masuk kembali.');
      }
      _user = user;
      _initialized = true;
      _expiredGeneration = null;
      _sessionRevision++;
      _startupNotice = null;
      notifyListeners();
    } on AuthFailure {
      rethrow;
    } catch (_) {
      throw const AuthFailure(
        'Sesi belum dapat disimpan. Periksa izin penyimpanan lalu coba lagi.',
      );
    } finally {
      _finishOperation(operation);
    }
  }

  Future<void> signOut() async {
    if (_busy) throw const AuthFailure('Tunggu hingga proses selesai.');
    _busy = true;
    final operation = ++_operation;
    final revision = ++_revision;
    _cancelSessionRestore();
    try {
      // Only report logout complete once persistent session deletion succeeds.
      await repository.signOut();
      if (!_isCurrent(revision)) {
        throw const AuthFailure('Sesi berubah. Silakan masuk kembali.');
      }
      _user = null;
      _sessionRevision++;
      _startupNotice = null;
      notifyListeners();
    } on AuthFailure {
      rethrow;
    } catch (_) {
      throw const AuthFailure(
          'Sesi belum dapat dihapus. Silakan coba keluar lagi.');
    } finally {
      _finishOperation(operation);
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
    final operation = ++_operation;
    final revision = _revision;
    final generation = _lifecycle?.sessionGeneration;
    try {
      final updated = await (service as ProfileRepository).updateProfile(input);
      if (!_isCurrent(revision) ||
          generation != _lifecycle?.sessionGeneration) {
        throw const AuthFailure('Sesi berubah. Silakan masuk kembali.');
      }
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
      _finishOperation(operation);
    }
  }
}
