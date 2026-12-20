import 'dart:math';

import 'package:cryptography/cryptography.dart';

import '../data/app_database.dart';
import '../models/app_user.dart';
import 'auth_session.dart';

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  static const int _iterations = 120000;
  final Pbkdf2 _passwordHasher = Pbkdf2.hmacSha256(
    iterations: _iterations,
    bits: 256,
  );

  Future<bool> hasAccounts() => AppDatabase.instance.hasAppUsers();

  String _toHex(List<int> bytes) =>
      bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

  List<int> _fromHex(String value) {
    if (value.length.isOdd) throw const FormatException('Invalid hex value');
    return List<int>.generate(
      value.length ~/ 2,
      (index) => int.parse(value.substring(index * 2, index * 2 + 2), radix: 16),
    );
  }

  Future<Map<String, String>> _createPasswordRecord(String password) async {
    _validatePassword(password);
    final random = Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    final key = await _passwordHasher.deriveKeyFromPassword(
      password: password,
      nonce: salt,
    );
    return {'salt': _toHex(salt), 'hash': _toHex(await key.extractBytes())};
  }

  Future<bool> _verifyPassword(String password, String saltHex, String hashHex) async {
    try {
      final salt = _fromHex(saltHex);
      final expected = _fromHex(hashHex);
      final key = await _passwordHasher.deriveKeyFromPassword(
        password: password,
        nonce: salt,
      );
      final actual = await key.extractBytes();
      if (actual.length != expected.length) return false;
      var difference = 0;
      for (var i = 0; i < actual.length; i++) {
        difference |= actual[i] ^ expected[i];
      }
      return difference == 0;
    } catch (_) {
      return false;
    }
  }

  void _validateUsername(String username) {
    final value = username.trim();
    if (value.length < 3 || value.length > 32 ||
        !RegExp(r'^[a-zA-Z0-9._-]+$').hasMatch(value)) {
      throw ArgumentError('Username must be 3–32 characters using letters, numbers, dot, underscore or hyphen.');
    }
  }

  void _validatePassword(String password) {
    if (password.length < 8) {
      throw ArgumentError('Password must contain at least 8 characters.');
    }
  }

  Future<AppUser> createInitialAdmin({
    required String username,
    required String displayName,
    required String password,
  }) async {
    _validateUsername(username);
    if (displayName.trim().isEmpty) throw ArgumentError('Enter the administrator name.');
    final passwordRecord = await _createPasswordRecord(password);
    final id = await AppDatabase.instance.createInitialAdmin(
      username: username.trim().toLowerCase(),
      displayName: displayName.trim(),
      passwordSalt: passwordRecord['salt']!,
      passwordHash: passwordRecord['hash']!,
    );
    final user = AppUser(
      id: id,
      username: username.trim().toLowerCase(),
      displayName: displayName.trim(),
      role: 'admin',
      isActive: true,
      createdAt: DateTime.now().toIso8601String(),
    );
    AuthSession.instance.signIn(user);
    return user;
  }

  Future<AppUser> signIn({required String username, required String password}) async {
    final row = await AppDatabase.instance.findAppUserForLogin(username.trim().toLowerCase());
    if (row == null || (row['is_active'] as int? ?? 0) != 1) {
      throw StateError('Username or password is incorrect, or this account is inactive.');
    }
    final valid = await _verifyPassword(
      password,
      row['password_salt'] as String,
      row['password_hash'] as String,
    );
    if (!valid) throw StateError('Username or password is incorrect.');
    final user = AppUser.fromMap(row);
    AuthSession.instance.signIn(user);
    return user;
  }

  Future<AppUser> createUser({
    required String username,
    required String displayName,
    required String password,
  }) async {
    AuthSession.instance.requireAdmin();
    _validateUsername(username);
    if (displayName.trim().isEmpty) throw ArgumentError('Enter the user’s full name.');
    final passwordRecord = await _createPasswordRecord(password);
    final id = await AppDatabase.instance.createAppUser(
      username: username.trim().toLowerCase(),
      displayName: displayName.trim(),
      passwordSalt: passwordRecord['salt']!,
      passwordHash: passwordRecord['hash']!,
    );
    return AppUser(
      id: id,
      username: username.trim().toLowerCase(),
      displayName: displayName.trim(),
      role: 'user',
      isActive: true,
      createdAt: DateTime.now().toIso8601String(),
    );
  }

  Future<void> resetUserPassword({required int userId, required String newPassword}) async {
    AuthSession.instance.requireAdmin();
    final passwordRecord = await _createPasswordRecord(newPassword);
    await AppDatabase.instance.updateAppUserPassword(
      userId: userId,
      passwordSalt: passwordRecord['salt']!,
      passwordHash: passwordRecord['hash']!,
    );
  }

  Future<void> setUserActive({required int userId, required bool isActive}) async {
    AuthSession.instance.requireAdmin();
    if (AuthSession.instance.currentUser?.id == userId && !isActive) {
      throw StateError('You cannot deactivate the account currently signed in.');
    }
    await AppDatabase.instance.setAppUserActive(userId: userId, isActive: isActive);
  }

  Future<List<AppUser>> getUsers() => AppDatabase.instance.getAppUsers();
}
