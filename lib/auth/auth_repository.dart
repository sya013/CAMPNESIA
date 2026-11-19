import '../models/auth_user.dart';

export '../models/auth_user.dart';

class AuthFailure implements Exception {
  const AuthFailure(this.message,
      {this.statusCode, this.fieldErrors = const {}});
  final String message;
  final int? statusCode;
  final Map<String, String> fieldErrors;
  bool get canRetry => statusCode == null || statusCode! >= 500;
}

const sessionExpiredMessage = 'Sesi berakhir, silakan masuk lagi';

abstract interface class SessionExpiryRepository {
  void Function()? onSessionExpired;
}

class RegistrationInput {
  const RegistrationInput(
      {required this.name,
      required this.email,
      required this.phone,
      required this.password,
      required this.confirmation});
  final String name, email, phone, password, confirmation;
  Map<String, String> toJson() => {
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'phone': phone.replaceAll(RegExp(r'[\s()-]'), ''),
        'password': password,
        'password_confirmation': confirmation,
      };
}

class RegisteredAccount {
  const RegisteredAccount(this.email);
  final String email;
}

/// Forms use this contract; REST and the opt-in legacy demo stay separate.
abstract interface class AuthRepository {
  bool get isDemo;
  Future<AuthUser> register(RegistrationInput input);
  Future<AuthUser?> restoreSession();
  Future<AuthUser> signIn(String email, String password);
  Future<void> signOut();
}

class ProfileInput {
  const ProfileInput({required this.name, required this.phone});
  final String name, phone;
  Map<String, dynamic> toJson() =>
      {'name': name.trim(), 'phone': phone.replaceAll(RegExp(r'[\s()-]'), '')};
}

abstract interface class ProfileRepository {
  Future<AuthUser> updateProfile(ProfileInput input);
}
