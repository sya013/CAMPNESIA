import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shop_app/auth/auth_repository.dart';
import 'package:shop_app/auth/demo/demo_account.dart';
import 'package:shop_app/auth/demo/demo_session_store.dart';

import 'support/auth_test_support.dart';

void main() {
  test('Only the fixed demo credentials open a session', () async {
    final prefs = MemoryPreferences();
    final auth = await testAuth(preferences: prefs);
    addTearDown(auth.dispose);
    for (final credentials in [
      ('other@example.com', DemoAccount.password),
      (DemoAccount.email, 'incorrect-password'),
      (DemoAccount.email, '${DemoAccount.password} '),
      ('', ''),
    ]) {
      await expectLater(
        auth.signIn(credentials.$1, credentials.$2),
        throwsA(isA<AuthFailure>()),
      );
      expect(auth.isSignedIn, isFalse);
      expect(prefs.values, isEmpty);
    }
    await auth.signIn(' DEMO@CAMPNESIA.TEST ', DemoAccount.password);
    expect(auth.user, same(DemoAccount.user));
    final saved = jsonDecode(prefs.values[PreferencesDemoSessionStore.key]!);
    expect(saved, {
      'mode': 'demo',
      'version': 1,
      'signedIn': true,
      'id': 1,
      'name': 'Pendaki Demo',
      'email': DemoAccount.email,
      'phone': DemoAccount.user.phone,
    });
    expect(prefs.values.length, 1);
    expect(prefs.values.values.single, isNot(contains(DemoAccount.password)));
    expect(saved.keys, isNot(contains('password')));
    expect(saved.keys, isNot(contains('password_hash')));
    expect(saved.keys, isNot(contains('token')));
  });

  test('Session survives recreation and logout survives the next recreation',
      () async {
    final prefs = MemoryPreferences();
    prefs.values['unrelated-setting'] = 'keep';
    final first = await testAuth(preferences: prefs);
    await first.signIn(DemoAccount.email, DemoAccount.password);
    first.dispose();
    final restored = await testAuth(preferences: prefs);
    expect(restored.isSignedIn, isTrue);
    expect(restored.user!.email, DemoAccount.email);
    await restored.signOut();
    expect(restored.isSignedIn, isFalse);
    expect(prefs.values, {'unrelated-setting': 'keep'});
    restored.dispose();
    final loggedOut = await testAuth(preferences: prefs);
    expect(loggedOut.isSignedIn, isFalse);
    loggedOut.dispose();
  });

  test('Corrupt, foreign and modified profile data cannot restore a session',
      () async {
    final prefs = MemoryPreferences();
    final auth = await testAuth(preferences: prefs);
    await auth.signIn(DemoAccount.email, DemoAccount.password);
    final valid = jsonDecode(prefs.values[PreferencesDemoSessionStore.key]!)
        as Map<String, dynamic>;
    auth.dispose();
    for (final data in [
      '{bad json',
      'null',
      '[]',
      jsonEncode({...valid, 'email': 'other@example.com'}),
      jsonEncode({...valid, 'signedIn': false}),
      jsonEncode({...valid, 'role': 'admin'}),
      jsonEncode({...valid, 'mode': 'production'}),
    ]) {
      prefs.values[PreferencesDemoSessionStore.key] = data;
      final restored = await testAuth(preferences: prefs);
      expect(restored.isSignedIn, isFalse, reason: data);
      expect(prefs.values, isEmpty);
      restored.dispose();
    }
  });

  test('Disabled demo ignores saved demo state and rejects public credentials',
      () async {
    final prefs = MemoryPreferences();
    final demo = await testAuth(preferences: prefs);
    await demo.signIn(DemoAccount.email, DemoAccount.password);
    demo.dispose();
    final disabled = await testAuth(preferences: prefs, enabled: false);
    expect(disabled.isDemo, isFalse);
    expect(disabled.isSignedIn, isFalse);
    expect(prefs.values, isEmpty);
    await expectLater(disabled.signIn(DemoAccount.email, DemoAccount.password),
        throwsA(isA<AuthFailure>()));
    disabled.dispose();
  });

  test('Storage failures never claim a successful login or logout', () async {
    final prefs = MemoryPreferences()..failReads = true;
    final auth = await testAuth(preferences: prefs);
    addTearDown(auth.dispose);
    expect(auth.initialized, isTrue);
    expect(auth.isSignedIn, isFalse);
    expect(auth.startupNotice, isNotNull);
    prefs.failReads = false;
    prefs.failWrites = true;
    await expectLater(auth.signIn(DemoAccount.email, DemoAccount.password),
        throwsA(isA<AuthFailure>()));
    expect(auth.isSignedIn, isFalse);
    expect(prefs.values, isEmpty);
    prefs.failWrites = false;
    await auth.signIn(DemoAccount.email, DemoAccount.password);
    prefs.failRemovals = true;
    await expectLater(auth.signOut(), throwsA(isA<AuthFailure>()));
    expect(auth.isSignedIn, isTrue);
    expect(prefs.values, isNotEmpty);
    prefs.failRemovals = false;
    await auth.signOut();
    expect(prefs.values, isEmpty);
  });
}
