import 'package:flutter/foundation.dart';

import '../models/app_user.dart';

class AuthSession extends ChangeNotifier {
  AuthSession._();

  static final AuthSession instance = AuthSession._();

  AppUser? _currentUser;
  AppUser? get currentUser => _currentUser;
  bool get isSignedIn => _currentUser != null;
  bool get isAdmin => _currentUser?.isAdmin ?? false;

  void signIn(AppUser user) {
    _currentUser = user;
    notifyListeners();
  }

  void signOut() {
    _currentUser = null;
    notifyListeners();
  }

  void requireSignedIn() {
    if (_currentUser == null) {
      throw StateError('Please sign in before using the app.');
    }
  }

  void requireAdmin() {
    requireSignedIn();
    if (!isAdmin) {
      throw StateError('Admin permission is required for this action.');
    }
  }
}
