import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../auth_repository.dart';
import 'auth_api_service.dart';
import 'session_token_store.dart';
import '../../helper/rental_repository.dart';
import '../../models/Cart.dart';
import '../../models/Order.dart';

export '../../config/api_config.dart' show defaultAuthBaseUri;

class ApiAuthRepository
    implements AuthRepository, ProfileRepository, RentalRepository {
  ApiAuthRepository({
    Uri? baseUri,
    http.Client? client,
    SessionTokenStore? tokenStore,
    bool useCookies = kIsWeb,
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

  @override
  bool get isDemo => false;

  Future<Map<String, dynamic>> _request(String method, String path,
          {Map<String, dynamic>? body, String? token}) =>
      _api.request(method, path, body: body, token: token ?? _token);

  AuthUser _user(Map<String, dynamic> data) {
    final user = data['user'];
    if (user is! Map<String, dynamic> ||
        user['id'] is! int ||
        user['name'] is! String ||
        user['email'] is! String ||
        user['phone'] is! String) {
      throw const AuthFailure('Data akun dari layanan tidak valid.');
    }
    return AuthUser(
        id: user['id'] as int,
        name: user['name'] as String,
        email: user['email'] as String,
        phone: user['phone'] as String);
  }

  @override
  Future<AuthUser?> restoreSession() async {
    if (!useCookies) {
      _token = await tokenStore.read();
      if (_token == null) return null;
    }
    try {
      return _user(await _request('GET', 'auth/session'));
    } on AuthFailure catch (error) {
      if (error.statusCode != 401) rethrow;
      _token = null;
      if (!useCookies) await tokenStore.clear();
      return null;
    }
  }

  @override
  Future<AuthUser> register(RegistrationInput input) async =>
      _user(await _request('POST', 'auth/register', body: input.toJson()));

  @override
  Future<AuthUser> updateProfile(ProfileInput input) async =>
      _user(await _request('POST', 'auth/profile', body: input.toJson()));

  @override
  Future<List<Order>> loadOrders() async {
    final data = await _request('GET', 'auth/orders');
    if (data['orders'] is! List) {
      throw const AuthFailure('Daftar pesanan tidak valid.');
    }
    return (data['orders'] as List)
        .map((row) => Order.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<Order> submitOrder(List<Cart> items, String requestKey) async {
    String date(DateTime value) => value.toIso8601String().substring(0, 10);
    final data = await _request('POST', 'auth/orders', body: {
      'request_key': requestKey,
      'items': items
          .map((item) => {
                'product_id': item.product.id,
                'quantity': item.numOfItem,
                'daily_rate': item.dailyRate,
                'start_date': date(item.startDate),
                'end_date': date(item.endDate)
              })
          .toList(),
    });
    return Order.fromJson(data['order'] as Map<String, dynamic>);
  }

  @override
  Future<AuthUser> signIn(String email, String password) async {
    final data = await _request('POST', 'auth/login', body: {
      'email': email.trim().toLowerCase(),
      'password': password,
    });
    final user = _user(data);
    if (!useCookies) {
      final token = data['token'];
      if (token is! String || token.isEmpty) {
        throw const AuthFailure('Sesi dari layanan tidak valid.');
      }
      try {
        await tokenStore.write(token);
      } catch (_) {
        try {
          await _request('POST', 'auth/logout', token: token);
        } catch (_) {}
        throw const AuthFailure(
            'Sesi belum dapat disimpan. Silakan coba lagi.');
      }
      _token = token;
    }
    return user;
  }

  @override
  Future<void> signOut() async {
    await _request('POST', 'auth/logout');
    if (!useCookies) await tokenStore.clear();
    _token = null;
  }
}
