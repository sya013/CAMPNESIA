import 'dart:async';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:shop_app/auth/auth_controller.dart';
import 'package:shop_app/auth/demo/demo_auth_repository.dart';
import 'package:shop_app/auth/demo/demo_session_store.dart';

/// Platform preference double; independent repository/controller instances share
/// this map to simulate application restarts without persisting test data.
class MemoryPreferences implements SharedPreferencesAsync {
  final Map<String, String> values = {};
  final Set<String> _failures = {};
  bool get failReads => _failures.contains('read');
  bool get failWrites => _failures.contains('write');
  bool get failRemovals => _failures.contains('remove');
  set failReads(bool value) => _setFailure('read', value);
  set failWrites(bool value) => _setFailure('write', value);
  set failRemovals(bool value) => _setFailure('remove', value);

  void _setFailure(String operation, bool enabled) {
    if (enabled) {
      _failures.add(operation);
    } else {
      _failures.remove(operation);
    }
  }

  @override
  Future<String?> getString(String key) async {
    if (failReads) throw StateError('read failed');
    return values[key];
  }

  @override
  Future<void> setString(String key, String value) async {
    if (failWrites) throw StateError('write failed');
    values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    if (failRemovals) throw StateError('remove failed');
    values.remove(key);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<AuthController> testAuth({
  MemoryPreferences? preferences,
  bool enabled = true,
}) async {
  final controller = AuthController(DemoAuthRepository(
    PreferencesDemoSessionStore(preferences ?? MemoryPreferences()),
    enabled: enabled,
  ));
  await controller.initialize();
  return controller;
}

/// Auth tests do not depend on external product/avatar image hosts.
class ImageHttpOverrides extends HttpOverrides {
  ImageHttpOverrides(this.bytes);
  final List<int> bytes;
  @override
  HttpClient createHttpClient(SecurityContext? context) => _ImageClient(bytes);
}

class _ImageClient implements HttpClient {
  _ImageClient(this.bytes);
  final List<int> bytes;
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _ImageRequest(bytes);
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _ImageHeaders implements HttpHeaders {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _ImageRequest implements HttpClientRequest {
  _ImageRequest(this.bytes);
  final List<int> bytes;
  @override
  final headers = _ImageHeaders();
  @override
  Future<HttpClientResponse> close() async => _ImageResponse(bytes);
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _ImageResponse extends Stream<List<int>> implements HttpClientResponse {
  _ImageResponse(this._bytes);
  final List<int> _bytes;
  @override
  int get statusCode => 200;
  @override
  int get contentLength => _bytes.length;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) =>
      Stream<List<int>>.value(_bytes).listen(
        onData,
        onError: onError,
        onDone: onDone,
        cancelOnError: cancelOnError,
      );
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
