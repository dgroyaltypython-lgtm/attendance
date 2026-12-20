import 'package:flutter_test/flutter_test.dart';

import 'package:coastal_pearl_staff/models/app_user.dart';
import 'package:coastal_pearl_staff/services/auth_session.dart';

void main() {
  final session = AuthSession.instance;

  tearDown(() => session.signOut());

  AppUser user({String role = 'user'}) => AppUser(
        id: 1,
        username: 'operator',
        displayName: 'Restaurant Operator',
        role: role,
        isActive: true,
        createdAt: '2026-12-20T00:00:00.000',
      );

  test('regular account is signed in but is not an administrator', () {
    session.signIn(user());

    expect(session.isSignedIn, isTrue);
    expect(session.isAdmin, isFalse);
    expect(session.requireSignedIn, returnsNormally);
    expect(session.requireAdmin, throwsA(isA<StateError>()));
  });

  test('administrator account receives administrator permission', () {
    session.signIn(user(role: 'admin'));

    expect(session.isSignedIn, isTrue);
    expect(session.isAdmin, isTrue);
    expect(session.requireAdmin, returnsNormally);
  });

  test('sign out clears the current account', () {
    session.signIn(user(role: 'admin'));
    session.signOut();

    expect(session.isSignedIn, isFalse);
    expect(session.currentUser, isNull);
    expect(session.requireSignedIn, throwsA(isA<StateError>()));
  });
}
