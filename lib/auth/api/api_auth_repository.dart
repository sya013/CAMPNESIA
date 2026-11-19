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
        SessionExpiryRepository,
        ProfileRepository,
        RentalRepository,
        PaymentRepository,
        PickupInfoRepository {
  ApiAuthRepository({
    Uri? baseUri,
    http.Client? client,
    SessionTokenStore? tokenStore,
    bool useCookies = false,
  })  : _api = AuthApiService(
            baseUri: baseUri, client: client, useCookies: useCookies),
        tokenStore = tokenStore ??
            (kIsWeb ? MemorySessionTokenStore() : SecureSessionTokenStore());

  final AuthApiService _api;
  Uri get baseUri => _api.baseUri;
  http.Client get client => _api.client;
  final SessionTokenStore tokenStore;
  bool get useCookies => _api.useCookies;
  String? _token;
  int _sessionVersion = 0;
  bool _sessionActive = false;
  Future<void>? _expiring;
  bool _tokenCleanupPending = false;
  @override
  void Function()? onSessionExpired;

  @override
  bool get isDemo => false;

  @override
  Future<Order> loadOrder(String id) async => Order.fromApi(
      (await _request('GET', 'orders/$id'))['data'] as Map<String, dynamic>);

  @override
  Future<Order> submitPayment(String orderId, int amount, Uint8List proof,
      String filename, String requestKey,
      {void Function(int sent, int total)? onProgress}) async {
    final response = await _request('UPLOAD', 'orders/$orderId/payments',
        proof: proof,
        filename: filename,
        onProgress: onProgress,
        body: {'amount': amount, 'request_key': requestKey});
    return Order.fromApi(response['data'] as Map<String, dynamic>);
  }

  @override
  Future<PickupInfo> loadPickupInfo() async => PickupInfo.fromJson(
      (await _request('GET', 'pickup-info'))['data'] as Map<String, dynamic>);

  Future<Map<String, dynamic>> _request(String method, String path,
      {Map<String, dynamic>? body,
      String? token,
      Uint8List? proof,
      String? filename,
      void Function(int sent, int total)? onProgress}) async {
    final version = _sessionVersion;
    final protected = path != 'login' && path != 'register' && _sessionActive;
    try {
      return await _api.request(method, path,
          body: body,
          token: token ?? _token,
          proof: proof,
          filename: filename,
          onProgress: onProgress);
    } on AuthFailure catch (error) {
      if (protected && error.statusCode == 401) {
        if (version == _sessionVersion && _sessionActive) {
          _sessionActive = false;
          _token = null;
          _sessionVersion++;
          _expiring = _expireSession();
        }
        await _expiring;
        throw const AuthFailure(sessionExpiredMessage, statusCode: 401);
      }
      rethrow;
    }
  }

  Future<void> _expireSession() async {
    try {
      if (!useCookies) await tokenStore.clear();
    } catch (_) {
      _tokenCleanupPending = true;
    } finally {
      onSessionExpired?.call();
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
    );
  }

  @override
  Future<AuthUser?> restoreSession() async {
    if (!useCookies) {
      _token = await tokenStore.read();
      if (_token == null) return null;
    }
    _sessionActive = true;
    _sessionVersion++;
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
    );

    return _user(response);
  }

  @override
  Future<AuthUser> updateProfile(ProfileInput input) async =>
      _user(await _request('PUT', 'profile', body: input.toJson()));

  @override
  Future<List<Order>> loadOrders() async {
    final orders = <Order>[];
    var page = 1;
    var lastPage = 1;
    do {
      final response = await _request('GET', 'orders?page=$page');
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
          rows.map((row) => Order.fromApi(row as Map<String, dynamic>)));
      page++;
    } while (page <= lastPage);
    return orders;
  }

  @override
  Future<Order> submitOrder(List<Cart> items, String requestKey,
      {bool fullPayment = true}) async {
    if (items.isEmpty) throw const AuthFailure('Keranjang masih kosong.');
    final start = apiDate(items.first.startDate);
    final end = apiDate(items.first.endDate);
    if (items.any((item) =>
        apiDate(item.startDate) != start || apiDate(item.endDate) != end)) {
      throw const AuthFailure(
          'Satu pengajuan memakai satu periode sewa. Samakan tanggal semua alat di keranjang.');
    }
    final quantities = <int, int>{};
    for (final item in items) {
      quantities.update(item.product.id, (value) => value + item.numOfItem,
          ifAbsent: () => item.numOfItem);
    }
    final data = await _request('POST', 'orders', body: {
      'request_key': requestKey,
      'payment_option': fullPayment ? 'full' : 'deposit_50',
      'start_date': start,
      'end_date': end,
      'items': quantities.entries
          .map((item) => {'product_id': item.key, 'quantity': item.value})
          .toList(),
    });
    final order = data['data'];
    if (order is! Map<String, dynamic>) {
      throw const AuthFailure('Respons pesanan tidak valid.');
    }
    return Order.fromApi(order);
  }

  @override
  Future<AuthUser> signIn(String email, String password) async {
    await _expiring;
    if (_tokenCleanupPending) {
      try {
        await tokenStore.clear();
        _tokenCleanupPending = false;
      } catch (_) {
        throw const AuthFailure(
            'Sesi lama belum dapat dihapus. Silakan coba lagi.');
      }
    }
    final data = await _request('POST', 'login', body: {
      'email': email.trim().toLowerCase(),
      'password': password,
    });
    final user = _user(data);
    await _expiring;
    if (!useCookies) {
      final payload = data['data'];
      final token = payload is Map<String, dynamic> ? payload['token'] : null;

      if (token is! String || token.isEmpty) {
        throw const AuthFailure('Sesi dari layanan tidak valid.');
      }
      _sessionVersion++;
      _sessionActive = false;
      try {
        await tokenStore.write(token);
      } catch (_) {
        try {
          await _request('POST', 'logout', token: token);
        } catch (_) {}
        throw const AuthFailure(
            'Sesi belum dapat disimpan. Silakan coba lagi.');
      }
      _token = token;
    } else {
      _sessionVersion++;
    }
    _sessionActive = true;
    return user;
  }

  @override
  Future<void> signOut() async {
    await _request('POST', 'logout');
    if (!useCookies) await tokenStore.clear();
    _token = null;
    _sessionActive = false;
    _sessionVersion++;
  }
}
