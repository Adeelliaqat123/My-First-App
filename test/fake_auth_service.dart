import 'package:andaz_store/services/shopping_repository.dart';
import 'package:andaz_store/services/product_repository.dart';
import 'package:andaz_store/services/order_repository.dart';
import 'package:andaz_store/services/profile_repository.dart';

import 'dart:async';

import 'package:andaz_store/services/auth_service.dart';
export 'package:andaz_store/services/auth_service.dart';

/// Test-only adapter. Production always defaults to FirebaseAuthService.
class FakeAuthService implements AuthService {
  AuthIdentity? _user;
  final _updates = StreamController<AuthIdentity?>.broadcast();
  AuthFailure? failNext;
  @override
  ProductRepository? get productRepository => null;
  @override
  ShoppingRepository? shoppingRepository(String uid) => null;
  @override
  OrderRepository? orderRepository(String uid, {required bool admin}) => null;
  @override
  ProfileRepository? profileRepository(String uid) => null;
  @override
  SettingsStorage? get settingsStorage => null;
  bool isAdmin = false;
  bool adminLookupFails = false;
  @override
  Stream<bool> adminAccess(String uid) => adminLookupFails
      ? Stream<bool>.error(Exception('Access unavailable'))
      : Stream<bool>.value(isAdmin);
  int signInCalls = 0, signupCalls = 0, resetCalls = 0, signOutCalls = 0;
  bool? remembered;
  @override
  bool get supportsPersistenceChoice => true;
  @override
  AuthIdentity? get currentUser => _user;
  @override
  Stream<AuthIdentity?> get changes async* {
    yield _user;
    yield* _updates.stream;
  }

  void _check() {
    final error = failNext;
    failNext = null;
    if (error != null) throw error;
  }

  void setUser(AuthIdentity? user) {
    _user = user;
    _updates.add(user);
  }

  @override
  Future<void> signIn(
    String email,
    String password, {
    required bool remember,
  }) async {
    signInCalls++;
    _check();
    remembered = remember;
    setUser(
      AuthIdentity(uid: 'test-user', email: email, name: 'Test Customer'),
    );
  }

  @override
  Future<void> signUp(String name, String email, String password) async {
    signupCalls++;
    _check();
    setUser(AuthIdentity(uid: 'new-test-user', email: email, name: name));
  }

  @override
  Future<void> resetPassword(String email) async {
    resetCalls++;
    _check();
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    _check();
    setUser(null);
  }

  Future<void> dispose() => _updates.close();
}
