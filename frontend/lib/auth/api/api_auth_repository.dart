import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../auth_repository.dart';
import 'auth_api_service.dart';
import 'session_token_store.dart';
import '../../helper/rental_repository.dart';
import '../../models/cart.dart';
import '../../models/order.dart';
import '../../models/pickup_info.dart';
import '../../helper/display_format.dart';

export '../../config/api_config.dart' show defaultAuthBaseUri;

class ApiAuthRepository
    implements
        AuthRepository,
        SessionLifecycle,
        ProfileRepository,
        RentalRepository,
        PaymentRepository,
        PickupInfoRepository,
        NotificationRepository {
  ApiAuthRepository({
    Uri? baseUri,
    http.Client? client,
    SessionTokenStore? tokenStore,
    bool useCookies = false,
  }) : _api = AuthApiService(
         baseUri: baseUri,
         client: client,
         useCookies: useCookies,
       ),
       tokenStore =
           tokenStore ??
           (kIsWeb ? MemorySessionTokenStore() : SecureSessionTokenStore());

  final AuthApiService _api;
  @override
  Future<Map<String, dynamic>> loadNotifications({int page = 1}) =>
      _request('GET', 'notifications?page=$page');

  @override
  Future<int> unreadNotificationCount() async =>
      ((await _request('GET', 'notifications/unread-count'))['unread_count']
              as num)
          .toInt();

  @override
  Future<void> readNotification(String id) async {
    await _request('PATCH', 'notifications/$id/read');
  }

  Uri get baseUri => _api.baseUri;
  http.Client get client => _api.client;
  final SessionTokenStore tokenStore;
  bool get useCookies => _api.useCookies;
  String? _token;
  int _generation = 0;
  bool _hasSession = false;
  final _SessionExpiryNotifier _sessionExpiry = _SessionExpiryNotifier();
  Future<void> _storageTail = Future<void>.value();
  int? _expiringGeneration;
  Future<void>? _expiry;
  _SessionCleanup? _pendingCleanup;
  Future<AuthUser?>? _restoreAttempt;
  int? _restoreGeneration;

  @override
  int get sessionGeneration => _generation;
  @override
  Listenable get sessionExpiry => _sessionExpiry;
  @override
  bool get sessionCleanupPending => _pendingCleanup != null;

  @override
  Future<void> retrySessionCleanup() {
    final cleanup = _pendingCleanup;
    if (cleanup == null) return Future<void>.value();
    return cleanup.inFlight ??= _cleanup(cleanup, _generation);
  }

  Future<void> _cleanup(_SessionCleanup cleanup, int generation) async {
    try {
      final cleared =
          useCookies ||
          await _storage(() async {
            if (generation != _generation || _pendingCleanup != cleanup) {
              return false;
            }
            await tokenStore.clear();
            return true;
          });
      if (cleared && generation == _generation && _pendingCleanup == cleanup) {
        _pendingCleanup = null;
      }
    } catch (_) {
      throw const AuthFailure(
        'Sesi berakhir. Pembersihan sesi belum selesai. Silakan coba lagi.',
        statusCode: 401,
      );
    } finally {
      cleanup.inFlight = null;
    }
  }

  void _ensureGeneration(int generation) {
    if (generation != _generation) {
      throw const AuthFailure('Sesi berubah. Silakan masuk kembali.');
    }
  }

  // Keep deletion ahead of a subsequent login's write, even across awaits.
  Future<T> _storage<T>(Future<T> Function() operation) {
    final result = _storageTail.then((_) => operation());
    _storageTail = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace __) {},
    );
    return result;
  }

  Future<void> _expire(int generation) {
    if (_expiringGeneration == generation) return _expiry!;
    if (generation != _generation || !_hasSession) return Future<void>.value();
    _expiringGeneration = generation;
    _generation++;
    _hasSession = false;
    _token = null;
    // Enqueue before notifying: listeners may immediately start a new login.
    _pendingCleanup = _SessionCleanup();
    _expiry = retrySessionCleanup();
    _sessionExpiry.notifyExpiry();
    return _expiry!;
  }

  @override
  bool get isDemo => false;

  @override
  Future<Order> loadOrder(String id) async => Order.fromApi(
    (await _request('GET', 'orders/$id'))['data'] as Map<String, dynamic>,
  );

  @override
  Future<Order> submitPayment(
    String orderId,
    int amount,
    Uint8List proof,
    String filename,
    String requestKey, {
    void Function(int sent, int total)? onProgress,
  }) async {
    final response = await _request(
      'UPLOAD',
      'orders/$orderId/payments',
      proof: proof,
      filename: filename,
      onProgress: onProgress,
      body: {'amount': amount, 'request_key': requestKey},
    );
    return Order.fromApi(response['data'] as Map<String, dynamic>);
  }

  @override
  Future<PickupInfo> loadPickupInfo() async => PickupInfo.fromJson(
    (await _request('GET', 'pickup-info'))['data'] as Map<String, dynamic>,
  );

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    String? token,
    bool authenticated = true,
    int? generation,
    Uint8List? proof,
    String fileField = 'proof',
    String? filename,
    void Function(int sent, int total)? onProgress,
  }) async {
    final captured = generation ?? _generation;
    _ensureGeneration(captured);
    final hadSession = authenticated && _hasSession;
    try {
      final result = await _api.request(
        method,
        path,
        body: body,
        token: token ?? _token,
        proof: proof,
        fileField: fileField,
        filename: filename,
        onProgress: onProgress,
      );
      _ensureGeneration(captured);
      return result;
    } on AuthFailure catch (error) {
      if (hadSession && error.statusCode == 401) {
        try {
          await _expire(captured);
        } catch (_) {
          // Local auth is already invalidated; preserve the original 401.
          // The storage queue still permits a later login to save its token.
        }
      }
      rethrow;
    }
  }

  AuthUser _user(Map<String, dynamic> data) {
    final nested = data['data'];
    final payload = nested is Map<String, dynamic> ? nested : data;
    final user = payload['user'] ?? payload;

    if (user is! Map<String, dynamic> ||
        user['id'] is! int ||
        user['name'] is! String ||
        user['email'] is! String ||
        (user['phone'] != null && user['phone'] is! String)) {
      throw const AuthFailure('Data akun dari layanan tidak valid.');
    }

    return AuthUser(
      id: user['id'] as int,
      name: user['name'] as String,
      email: user['email'] as String,
      phone: (user['phone'] as String?) ?? '',
      avatarUrl: user['avatar_url'] is String
          ? _api.baseUri.resolve(user['avatar_url'] as String).toString()
          : null,
    );
  }

  @override
  Future<AuthUser?> restoreSession() {
    if (_restoreAttempt != null && _restoreGeneration == _generation) {
      return _restoreAttempt!;
    }
    final generation = ++_generation;
    _restoreGeneration = generation;
    return _restoreAttempt = _restoreSession(generation).whenComplete(() {
      if (_restoreGeneration == generation) {
        _restoreAttempt = null;
        _restoreGeneration = null;
      }
    });
  }

  Future<AuthUser?> _restoreSession(int generation) async {
    if (!useCookies) {
      final token = await _storage(tokenStore.read);
      _ensureGeneration(generation);
      _token = token;
      if (_token == null) {
        _hasSession = false;
        return null;
      }
    }
    _hasSession = true;
    try {
      return _user(await _request('GET', 'user'));
    } on AuthFailure catch (error) {
      if (error.statusCode != 401) rethrow;
      return null;
    }
  }

  @override
  Future<AuthUser> register(RegistrationInput input) async {
    final response = await _request(
      'POST',
      'register',
      body: input.toJson(),
      authenticated: false,
    );

    return _user(response);
  }

  @override
  Future<AuthUser> updateProfile(ProfileInput input) async => _user(
    await _request(
      input.avatar == null ? 'PUT' : 'UPLOAD',
      'profile',
      body: {...input.toJson(), if (input.avatar != null) '_method': 'PUT'},
      proof: input.avatar,
      filename: input.avatarFilename,
      fileField: 'avatar',
    ),
  );

  @override
  Future<List<Order>> loadOrders() async {
    final generation = _generation;
    final orders = <Order>[];
    var page = 1;
    var lastPage = 1;
    do {
      final response = await _request(
        'GET',
        'orders?page=$page',
        generation: generation,
      );
      final rows = response['data'];
      final meta = response['meta'];
      if (rows is! List ||
          meta is! Map<String, dynamic> ||
          meta['last_page'] is! int ||
          (meta['last_page'] as int) < 1) {
        throw const AuthFailure('Daftar pesanan tidak valid.');
      }
      lastPage = meta['last_page'] as int;
      orders.addAll(
        rows.map((row) => Order.fromApi(row as Map<String, dynamic>)),
      );
      page++;
    } while (page <= lastPage);
    return orders;
  }

  @override
  Future<Order> submitOrder(
    List<Cart> items,
    String requestKey, {
    bool fullPayment = true,
  }) async {
    if (items.isEmpty) throw const AuthFailure('Keranjang masih kosong.');
    final start = apiDate(items.first.startDate);
    final end = apiDate(items.first.endDate);
    if (items.any(
      (item) =>
          apiDate(item.startDate) != start || apiDate(item.endDate) != end,
    )) {
      throw const AuthFailure(
        'Satu pengajuan memakai satu periode sewa. Samakan tanggal semua alat di keranjang.',
      );
    }
    final quantities = <int, int>{};
    for (final item in items) {
      quantities.update(
        item.product.id,
        (value) => value + item.numOfItem,
        ifAbsent: () => item.numOfItem,
      );
    }
    final data = await _request(
      'POST',
      'orders',
      body: {
        'request_key': requestKey,
        'payment_option': fullPayment ? 'full' : 'deposit_50',
        'start_date': start,
        'end_date': end,
        'items': quantities.entries
            .map((item) => {'product_id': item.key, 'quantity': item.value})
            .toList(),
      },
    );
    final order = data['data'];
    if (order is! Map<String, dynamic>) {
      throw const AuthFailure('Respons pesanan tidak valid.');
    }
    return Order.fromApi(order);
  }

  @override
  Future<AuthUser> signIn(String email, String password) async {
    final generation = ++_generation;
    final data = await _request(
      'POST',
      'login',
      authenticated: false,
      body: {'email': email.trim().toLowerCase(), 'password': password},
    );
    final user = _user(data);
    if (!useCookies) {
      final payload = data['data'];
      final token = payload is Map<String, dynamic> ? payload['token'] : null;

      if (token is! String || token.isEmpty) {
        throw const AuthFailure('Sesi dari layanan tidak valid.');
      }
      try {
        await _storage(() async {
          _ensureGeneration(generation);
          await tokenStore.write(token);
        });
      } catch (_) {
        try {
          await _request(
            'POST',
            'logout',
            token: token,
            authenticated: false,
            generation: generation,
          );
        } catch (_) {}
        throw const AuthFailure(
          'Sesi belum dapat disimpan. Silakan coba lagi.',
        );
      }
      _ensureGeneration(generation);
      _token = token;
    }
    _ensureGeneration(generation);
    _hasSession = true;
    _pendingCleanup = null;
    return user;
  }

  @override
  Future<void> signOut() async {
    final generation = ++_generation;
    await _request('POST', 'logout');
    if (!useCookies) {
      await _storage(() async {
        _ensureGeneration(generation);
        await tokenStore.clear();
      });
    }
    _ensureGeneration(generation);
    _token = null;
    _hasSession = false;
    _pendingCleanup = null;
  }
}

class _SessionExpiryNotifier extends ChangeNotifier {
  void notifyExpiry() => notifyListeners();
}

class _SessionCleanup {
  Future<void>? inFlight;
}
