import '../auth_repository.dart';

/// Public presentation credentials, never a production authentication secret.
abstract final class DemoAccount {
  static const enabled = bool.fromEnvironment(
    'CAMPNESIA_DEMO',
    defaultValue: false,
  );
  static const email = 'demo@campnesia.test';
  static const password = 'CampnesiaDemo123!';
  static const user = AuthUser(
    id: 1,
    name: 'Pendaki Demo',
    email: email,
    phone: '081234567890',
  );
}
