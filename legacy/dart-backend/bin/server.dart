import 'dart:io';

import 'package:campnesia_auth_server/auth_server.dart';

Future<void> main() async {
  final data = Directory(Platform.environment['CAMPNESIA_DATA_DIR'] ?? '.data');
  await data.create(recursive: true);
  final database = AuthDatabase('${data.path}/auth.sqlite');
  final app = AuthServer(
    database,
    allowedOrigins:
        (Platform.environment['CAMPNESIA_ALLOWED_ORIGINS'] ??
                'http://localhost:8080,http://127.0.0.1:8080')
            .split(',')
            .map((v) => v.trim())
            .toSet(),
    secureCookies: Platform.environment['CAMPNESIA_SECURE_COOKIES'] == 'true',
  );
  final server = await HttpServer.bind(
    Platform.environment['CAMPNESIA_HOST'] ?? '127.0.0.1',
    int.parse(Platform.environment['CAMPNESIA_PORT'] ?? '8081'),
  );
  stdout.writeln(
    'CAMPNESIA auth API: http://${server.address.host}:${server.port}',
  );
  server.listen(app.handle);
  ProcessSignal.sigint.watch().listen((_) async {
    await server.close(force: true);
    database.close();
    exit(0);
  });
}
