import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:crypto/crypto.dart' as digest;
import 'package:cryptography/cryptography.dart';
import 'package:sqlite3/sqlite3.dart';

class ApiError implements Exception {
  ApiError(this.status, this.message, [this.errors = const {}]);
  final int status;
  final String message;
  final Map<String, String> errors;
}

Future<String> derivePassword(String password, String salt, int iterations) =>
    Isolate.run(() async {
      final key = await Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: iterations,
        bits: 256,
      ).deriveKeyFromPassword(password: password, nonce: base64Decode(salt));
      return base64Encode(await key.extractBytes());
    });

String randomValue(int length) {
  final random = Random.secure();
  return base64UrlEncode(List.generate(length, (_) => random.nextInt(256)));
}

bool constantTimeEquals(String first, String second) {
  final a = base64Decode(first);
  final b = base64Decode(second);
  var difference = a.length ^ b.length;
  for (var i = 0; i < a.length && i < b.length; i++) {
    difference |= a[i] ^ b[i];
  }
  return difference == 0;
}

class AuthDatabase {
  AuthDatabase(String path, {this.passwordIterations = 600000})
    : database = sqlite3.open(path) {
    database.execute('PRAGMA foreign_keys = ON');
    database.execute('PRAGMA journal_mode = WAL');
    database.execute('''CREATE TABLE IF NOT EXISTS users (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL, email TEXT NOT NULL UNIQUE, phone TEXT NOT NULL,
      password_hash TEXT NOT NULL, password_salt TEXT NOT NULL,
      password_iterations INTEGER NOT NULL, created_at INTEGER NOT NULL
    )''');
    database.execute('''CREATE TABLE IF NOT EXISTS sessions (
      token_hash TEXT PRIMARY KEY, user_id INTEGER NOT NULL,
      expires_at INTEGER NOT NULL,
      FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
    )''');
  }

  final Database database;
  final int passwordIterations;

  Map<String, Object?> profile(Row row) => {
    'id': row['id'],
    'name': row['name'],
    'email': row['email'],
    'phone': row['phone'],
  };

  Future<Map<String, Object?>> register(Map<String, dynamic> input) async {
    String text(String key) => input[key] is String ? input[key] as String : '';
    final name = text('name').trim();
    final email = text('email').trim().toLowerCase();
    final phone = text('phone').replaceAll(RegExp(r'[\s()-]'), '');
    final password = text('password');
    final errors = <String, String>{};
    if (name.isEmpty || name.length > 100) {
      errors['name'] = 'Isi nama lengkap, maksimal 100 karakter.';
    }
    final emailParts = email.split('@');
    final domainLabel = RegExp(r'^[a-z0-9](?:[a-z0-9-]*[a-z0-9])?$');
    if (email.length > 254 ||
        !RegExp(r'^[^\s@]+@[^\s@.]+(?:\.[^\s@.]+)+$').hasMatch(email) ||
        emailParts.first.startsWith('.') ||
        emailParts.first.endsWith('.') ||
        emailParts.first.contains('..') ||
        emailParts.last.split('.').any((part) => !domainLabel.hasMatch(part))) {
      errors['email'] = 'Masukkan alamat email yang valid.';
    }
    if (!RegExp(
      r'^(?:08[0-9]{8,11}|(?:\+62|62)8[0-9]{8,11})$',
    ).hasMatch(phone)) {
      errors['phone'] = 'Masukkan nomor telepon Indonesia yang valid.';
    }
    if (password.trim().isEmpty ||
        password.length < 8 ||
        password.length > 128) {
      errors['password'] = 'Gunakan password 8 sampai 128 karakter.';
    }
    if (text('password_confirmation').isEmpty ||
        password != text('password_confirmation')) {
      errors['password_confirmation'] = 'Konfirmasi password tidak cocok.';
    }
    if (errors.isNotEmpty)
      throw ApiError(422, 'Periksa kembali data kamu.', errors);
    if (database.select('SELECT id FROM users WHERE email = ?', [
      email,
    ]).isNotEmpty) {
      throw ApiError(422, 'Email sudah terdaftar.', {
        'email': 'Email sudah terdaftar. Silakan masuk.',
      });
    }
    final salt = base64Encode(base64Url.decode(randomValue(24)));
    final hash = await derivePassword(password, salt, passwordIterations);
    try {
      database.execute(
        '''INSERT INTO users
        (name,email,phone,password_hash,password_salt,password_iterations,created_at)
        VALUES (?,?,?,?,?,?,?)''',
        [
          name,
          email,
          phone,
          hash,
          salt,
          passwordIterations,
          DateTime.now().millisecondsSinceEpoch,
        ],
      );
    } on SqliteException catch (error) {
      if (error.resultCode == 19) {
        throw ApiError(422, 'Email sudah terdaftar.', {
          'email': 'Email sudah terdaftar. Silakan masuk.',
        });
      }
      rethrow;
    }
    return profile(
      database.select('SELECT * FROM users WHERE id = ?', [
        database.lastInsertRowId,
      ]).single,
    );
  }

  Future<Map<String, Object?>> login(String email, String password) async {
    if (password.length > 128 || email.length > 254) {
      throw ApiError(401, 'Email atau password tidak sesuai.');
    }
    final rows = database.select('SELECT * FROM users WHERE email = ?', [
      email.trim().toLowerCase(),
    ]);
    final row = rows.isEmpty ? null : rows.single;
    // Unknown accounts do the same KDF work; no default user is created.
    final salt =
        row?['password_salt'] as String? ?? base64Encode(List.filled(24, 0));
    final expected =
        row?['password_hash'] as String? ?? base64Encode(List.filled(32, 0));
    final hash = await derivePassword(
      password,
      salt,
      row?['password_iterations'] as int? ?? passwordIterations,
    );
    if (!constantTimeEquals(hash, expected) || row == null) {
      throw ApiError(401, 'Email atau password tidak sesuai.');
    }
    return profile(row);
  }

  String createSession(int userId) {
    final now = DateTime.now().millisecondsSinceEpoch;
    database.execute('DELETE FROM sessions WHERE expires_at <= ?', [now]);
    final token = randomValue(32);
    database.execute(
      'INSERT INTO sessions(token_hash,user_id,expires_at) VALUES (?,?,?)',
      [
        digest.sha256.convert(utf8.encode(token)).toString(),
        userId,
        now + const Duration(days: 7).inMilliseconds,
      ],
    );
    return token;
  }

  Map<String, Object?>? session(String? token) {
    if (token == null || token.length > 128) return null;
    final rows = database.select(
      '''SELECT users.* FROM users JOIN sessions
      ON users.id = sessions.user_id WHERE token_hash = ? AND expires_at > ?''',
      [
        digest.sha256.convert(utf8.encode(token)).toString(),
        DateTime.now().millisecondsSinceEpoch,
      ],
    );
    return rows.isEmpty ? null : profile(rows.single);
  }

  void revoke(String? token) {
    if (token == null || token.length > 128) return;
    database.execute('DELETE FROM sessions WHERE token_hash = ?', [
      digest.sha256.convert(utf8.encode(token)).toString(),
    ]);
  }

  Map<String, Object?> updateProfile(int userId, Map<String, dynamic> input) {
    final name = input['name'] is String
        ? (input['name'] as String).trim()
        : '';
    final phone = input['phone'] is String
        ? (input['phone'] as String).replaceAll(RegExp(r'[\s()-]'), '')
        : '';
    final errors = <String, String>{};
    if (name.isEmpty || name.length > 100) {
      errors['name'] = 'Isi nama lengkap, maksimal 100 karakter.';
    }
    if (!RegExp(
      r'^(?:08[0-9]{8,11}|(?:\+62|62)8[0-9]{8,11})$',
    ).hasMatch(phone)) {
      errors['phone'] = 'Masukkan nomor telepon Indonesia yang valid.';
    }
    if (errors.isNotEmpty)
      throw ApiError(422, 'Periksa kembali data kamu.', errors);
    database.execute('UPDATE users SET name = ?, phone = ? WHERE id = ?', [
      name,
      phone,
      userId,
    ]);
    return profile(
      database.select('SELECT * FROM users WHERE id = ?', [userId]).single,
    );
  }

  void close() => database.close();
}

/// Persistent rental requests. The inventory below mirrors the application's
/// existing demonstration catalog; an administrator still verifies availability.
class RentalStore {
  RentalStore(this.database) {
    database.execute('''CREATE TABLE IF NOT EXISTS rental_products (
      id INTEGER PRIMARY KEY, name TEXT NOT NULL, category TEXT NOT NULL,
      daily_rate INTEGER NOT NULL CHECK(daily_rate >= 0), stock INTEGER NOT NULL
    )''');
    for (final row in [
      [1, 'Tenda Camping 4 Orang', 'Tenda', 75000, 8],
      [2, 'Carrier Gunung 60L', 'Carrier', 45000, 12],
      [3, 'Sleeping Bag', 'Perlengkapan Tidur', 25000, 15],
      [4, 'Kompor Portable', 'Aksesori', 30000, 6],
    ]) {
      database.execute(
        'INSERT OR IGNORE INTO rental_products VALUES (?,?,?,?,?)',
        row,
      );
    }
    database.execute('''CREATE TABLE IF NOT EXISTS rental_orders (
      id TEXT PRIMARY KEY, user_id INTEGER NOT NULL,
      request_key TEXT NOT NULL, request_hash TEXT NOT NULL, payload TEXT NOT NULL,
      UNIQUE(user_id, request_key),
      FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
    )''');
  }
  final Database database;

  List<Map<String, dynamic>> list(int userId) => database
      .select(
        'SELECT payload FROM rental_orders WHERE user_id = ? ORDER BY rowid DESC',
        [userId],
      )
      .map(
        (row) => jsonDecode(row['payload'] as String) as Map<String, dynamic>,
      )
      .toList();

  Map<String, dynamic> submit(int userId, Map<String, dynamic> input) {
    final key = input['request_key'];
    final rows = input['items'];
    if (key is! String ||
        !RegExp(r'^[a-zA-Z0-9_-]{16,100}$').hasMatch(key) ||
        rows is! List ||
        rows.isEmpty ||
        rows.length > 50) {
      throw ApiError(422, 'Periksa kembali isi keranjang.');
    }
    final hash = digest.sha256
        .convert(utf8.encode(jsonEncode(rows)))
        .toString();
    final previous = database.select(
      'SELECT request_hash, payload FROM rental_orders WHERE user_id = ? AND request_key = ?',
      [userId, key],
    );
    if (previous.isNotEmpty) {
      if (previous.single['request_hash'] != hash)
        throw ApiError(409, 'Isi pengajuan telah berubah. Silakan coba lagi.');
      return jsonDecode(previous.single['payload'] as String)
          as Map<String, dynamic>;
    }
    final now = DateTime.now().toUtc().add(const Duration(hours: 7));
    final today = DateTime.utc(now.year, now.month, now.day);
    DateTime parseDate(Object? value) {
      if (value is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
        throw ApiError(422, 'Tanggal sewa tidak valid.');
      }
      final parsed = DateTime.tryParse('${value}T00:00:00Z');
      if (parsed == null ||
          parsed.toIso8601String().substring(0, 10) != value) {
        throw ApiError(422, 'Tanggal sewa tidak valid.');
      }
      return parsed;
    }

    final items = <Map<String, dynamic>>[];
    var total = 0;
    for (final row in rows) {
      if (row is! Map<String, dynamic> ||
          row['product_id'] is! int ||
          row['quantity'] is! int ||
          row['daily_rate'] is! int) {
        throw ApiError(422, 'Data alat tidak valid.');
      }
      final products = database.select(
        'SELECT * FROM rental_products WHERE id = ?',
        [row['product_id']],
      );
      if (products.isEmpty)
        throw ApiError(422, 'Alat tidak ditemukan di katalog.');
      final product = products.single;
      final quantity = row['quantity'] as int;
      final rate = product['daily_rate'] as int;
      if (quantity < 1 || quantity > (product['stock'] as int))
        throw ApiError(422, 'Jumlah melebihi stok katalog.');
      if (row['daily_rate'] != rate)
        throw ApiError(
          409,
          'Tarif katalog berubah. Perbarui pilihan alat sebelum mengajukan.',
        );
      final start = parseDate(row['start_date']);
      final end = parseDate(row['end_date']);
      if (start.isBefore(today) ||
          end.isBefore(start) ||
          end.year > today.year + 5) {
        throw ApiError(422, 'Periksa kembali periode sewa.');
      }
      final days = max(1, end.difference(start).inDays);
      final subtotal = rate * quantity * days;
      total += subtotal;
      if (total > 1000000000000)
        throw ApiError(422, 'Nilai pengajuan terlalu besar.');
      items.add({
        'product_id': product['id'],
        'product_name': product['name'],
        'category': product['category'],
        'quantity': quantity,
        'daily_rate': rate,
        'start_date': row['start_date'],
        'end_date': row['end_date'],
        'rental_days': days,
        'subtotal': subtotal,
      });
    }
    // Different cart rows cannot bypass the per-product catalog stock limit.
    for (final item in items) {
      final productId = item['product_id'];
      final day = item['start_date'] as String;
      final occupied = items
          .where(
            (other) =>
                other['product_id'] == productId &&
                (other['start_date'] as String).compareTo(day) <= 0 &&
                (other['end_date'] as String).compareTo(day) >= 0,
          )
          .fold(0, (sum, other) => sum + (other['quantity'] as int));
      final stock =
          database.select('SELECT stock FROM rental_products WHERE id = ?', [
                productId,
              ]).single['stock']
              as int;
      if (occupied > stock)
        throw ApiError(
          422,
          'Jumlah alat pada periode beririsan melebihi stok katalog.',
        );
    }
    final order = <String, dynamic>{
      'id': randomValue(18),
      'user_id': userId,
      'items': items,
      'total_rent': total,
      'minimum_dp': (total + 1) ~/ 2,
      'dp_amount': 0,
      'status': 'Menunggu pemeriksaan admin',
      'created_at': DateTime.now().toUtc().toIso8601String(),
    };
    database.execute('INSERT INTO rental_orders VALUES (?,?,?,?,?)', [
      order['id'],
      userId,
      key,
      hash,
      jsonEncode(order),
    ]);
    return order;
  }
}

class AuthServer {
  AuthServer(
    this.database, {
    this.allowedOrigins = const {
      'http://localhost:8080',
      'http://127.0.0.1:8080',
    },
    this.secureCookies = false,
  }) : rentals = RentalStore(database.database);
  final AuthDatabase database;
  final RentalStore rentals;
  final Set<String> allowedOrigins;
  final bool secureCookies;
  final _attempts = <String, ({DateTime start, int count})>{};
  int _hashJobs = 0;

  String? _token(HttpRequest request) {
    final bearer = request.headers.value('authorization');
    if (bearer != null && bearer.startsWith('Bearer '))
      return bearer.substring(7);
    for (final cookie in request.cookies) {
      if (cookie.name == 'campnesia_session') return cookie.value;
    }
    return null;
  }

  void _cookie(HttpResponse response, String value, {bool remove = false}) {
    response.cookies.add(
      Cookie('campnesia_session', value)
        ..httpOnly = true
        ..secure = secureCookies
        ..sameSite = SameSite.strict
        ..path = '/api/v1/auth'
        ..maxAge = remove ? 0 : 604800,
    );
  }

  Future<Map<String, dynamic>> _body(HttpRequest request) async {
    if (request.headers.contentType?.mimeType != 'application/json') {
      throw ApiError(415, 'Gunakan format JSON.');
    }
    final bytes = <int>[];
    await for (final chunk in request.timeout(const Duration(seconds: 10))) {
      bytes.addAll(chunk);
      if (bytes.length > 16384) throw ApiError(413, 'Data terlalu besar.');
    }
    try {
      final value = jsonDecode(utf8.decode(bytes));
      if (value is Map<String, dynamic>) return value;
    } on FormatException {
      throw ApiError(400, 'Data JSON tidak valid.');
    }
    throw ApiError(400, 'Data JSON tidak valid.');
  }

  void _rateLimit(HttpRequest request) {
    final now = DateTime.now();
    _attempts.removeWhere(
      (_, value) => now.difference(value.start).inMinutes >= 10,
    );
    final key = request.connectionInfo?.remoteAddress.address ?? 'local';
    final previous = _attempts[key];
    if ((previous?.count ?? 0) >= 30 ||
        _hashJobs >= 4 ||
        _attempts.length > 10000) {
      throw ApiError(429, 'Terlalu banyak percobaan. Silakan coba lagi nanti.');
    }
    _attempts[key] = (
      start: previous?.start ?? now,
      count: (previous?.count ?? 0) + 1,
    );
  }

  Future<void> handle(HttpRequest request) async {
    final response = request.response;
    response.headers.set('Cache-Control', 'no-store');
    response.headers.set('X-Content-Type-Options', 'nosniff');
    response.headers.contentType = ContentType.json;
    void json(int status, Object body) {
      response.statusCode = status;
      response.write(jsonEncode(body));
    }

    try {
      final origin = request.headers.value('origin');
      if (origin != null) {
        if (!allowedOrigins.contains(origin))
          throw ApiError(403, 'Origin tidak diizinkan.');
        response.headers.set('Access-Control-Allow-Origin', origin);
        response.headers.set('Access-Control-Allow-Credentials', 'true');
        response.headers.set('Vary', 'Origin');
      }
      if (request.method == 'OPTIONS') {
        response.headers.set(
          'Access-Control-Allow-Methods',
          'GET, POST, OPTIONS',
        );
        response.headers.set(
          'Access-Control-Allow-Headers',
          'Content-Type, Authorization',
        );
        response.statusCode = 204;
      } else if (request.uri.path == '/health' && request.method == 'GET') {
        json(200, {'status': 'ok', 'api_version': 2});
      } else if (request.uri.path == '/api/v1/auth/profile' &&
          request.method == 'POST') {
        final user = database.session(_token(request));
        if (user == null) throw ApiError(401, 'Silakan masuk kembali.');
        json(200, {
          'user': database.updateProfile(
            user['id'] as int,
            await _body(request),
          ),
        });
      } else if (request.uri.path == '/api/v1/auth/orders' &&
          (request.method == 'GET' || request.method == 'POST')) {
        final user = database.session(_token(request));
        if (user == null) throw ApiError(401, 'Silakan masuk kembali.');
        if (request.method == 'GET') {
          json(200, {'orders': rentals.list(user['id'] as int)});
        } else {
          json(201, {
            'order': rentals.submit(user['id'] as int, await _body(request)),
          });
        }
      } else if (request.uri.path == '/api/v1/auth/session' &&
          request.method == 'GET') {
        final user = database.session(_token(request));
        if (user == null) throw ApiError(401, 'Silakan masuk kembali.');
        json(200, {'user': user});
      } else if (request.uri.path == '/api/v1/auth/logout' &&
          request.method == 'POST') {
        database.revoke(_token(request));
        _cookie(response, '', remove: true);
        response.statusCode = 204;
      } else if (request.method == 'POST' &&
          {
            '/api/v1/auth/register',
            '/api/v1/auth/login',
          }.contains(request.uri.path)) {
        _rateLimit(request);
        _hashJobs++;
        try {
          final input = await _body(request);
          if (request.uri.path.endsWith('/register')) {
            json(201, {'user': await database.register(input)});
          } else {
            final email = input['email'] is String
                ? input['email'] as String
                : '';
            final password = input['password'] is String
                ? input['password'] as String
                : '';
            final user = await database.login(email, password);
            database.revoke(_token(request));
            final token = database.createSession(user['id'] as int);
            _cookie(response, token);
            json(200, {'user': user, if (origin == null) 'token': token});
          }
        } finally {
          _hashJobs--;
        }
      } else {
        throw ApiError(404, 'Endpoint tidak ditemukan.');
      }
    } on ApiError catch (error) {
      json(error.status, {
        'message': error.message,
        if (error.errors.isNotEmpty) 'errors': error.errors,
      });
    } catch (_) {
      // Never log request payloads, passwords, cookies, tokens or SQL errors.
      json(500, {'message': 'Layanan belum dapat memproses permintaan.'});
    } finally {
      await response.close();
    }
  }
}
