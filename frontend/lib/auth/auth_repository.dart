import 'package:flutter/foundation.dart';

import '../models/auth_user.dart';

export '../models/auth_user.dart';

enum AuthFailureKind { network, invalidSession, server, response, other }

class AuthFailure implements Exception {
  const AuthFailure(
    this.message, {
    this.statusCode,
    this.fieldErrors = const {},
    this._kind = AuthFailureKind.other,
  });

  final AuthFailureKind _kind;

  AuthFailureKind get kind => statusCode == 401
      ? AuthFailureKind.invalidSession
      : statusCode != null && statusCode! >= 500
      ? AuthFailureKind.server
      : _kind;

  final String message;
  final int? statusCode;
  final Map<String, String> fieldErrors;
}

class RegistrationInput {
  const RegistrationInput({
    required this.name,
    required this.email,
    required this.phone,
    required this.password,
    required this.confirmation,
  });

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

/// Optional lifecycle contract; demo repositories need not implement expiry.
abstract interface class SessionLifecycle {
  int get sessionGeneration;
  Listenable get sessionExpiry;

  /// Failed cleanup stays pending. Retrying never emits another expiry event.
  bool get sessionCleanupPending;
  Future<void> retrySessionCleanup();
}

class ProfileInput {
  const ProfileInput({
    required this.name,
    required this.phone,
    this.avatar,
    this.avatarFilename,
  });

  final String name, phone;
  final Uint8List? avatar;
  final String? avatarFilename;

  Map<String, dynamic> toJson() => {
    'name': name.trim(),
    'phone': phone.replaceAll(RegExp(r'[\s()-]'), ''),
  };
}

abstract interface class ProfileRepository {
  Future<AuthUser> updateProfile(ProfileInput input);
}
