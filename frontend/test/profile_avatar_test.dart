import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shop_app/auth/api/api_auth_repository.dart';
import 'package:shop_app/auth/auth_repository.dart';

void main() {
  test('Profile photo uses multipart and restores the server avatar URL', () async {
    final repository = ApiAuthRepository(
      baseUri: Uri.parse('http://10.0.2.2:8000/api/v1/'),
      client: MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v1/profile');
        expect(request.headers['content-type'], startsWith('multipart/form-data'));
        final body = utf8.decode(request.bodyBytes, allowMalformed: true);
        expect(body, contains('name="avatar"; filename="avatar.png"'));
        expect(body, contains('name="_method"\r\n\r\nPUT'));
        expect(body, isNot(contains('name="proof"')));
        return http.Response(jsonEncode({'data': {
          'id': 9, 'name': 'Ayu', 'email': 'ayu@example.test', 'phone': '081234567890',
          'avatar_url': '/storage/avatars/photo.png',
        }}), 200);
      }),
    );
    final user = await repository.updateProfile(ProfileInput(
      name: 'Ayu', phone: '081234567890',
      avatar: Uint8List.fromList([137, 80, 78, 71]), avatarFilename: 'avatar.png',
    ));
    expect(user.avatarUrl, 'http://10.0.2.2:8000/storage/avatars/photo.png');
  });
}
