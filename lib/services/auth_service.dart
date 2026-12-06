import 'shopping_repository.dart';
import 'product_repository.dart';
import 'order_repository.dart';
import 'profile_repository.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class AuthIdentity {
  const AuthIdentity({required this.uid, required this.email, this.name = ''});
  final String uid, email, name;
}

class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;
}

abstract class AuthService {
  AuthIdentity? get currentUser;
  Stream<AuthIdentity?> get changes;
  bool get supportsPersistenceChoice;
  Stream<bool> adminAccess(String uid);
  ProductRepository? get productRepository;
  ShoppingRepository? shoppingRepository(String uid);
  OrderRepository? orderRepository(String uid, {required bool admin});
  ProfileRepository? profileRepository(String uid);
  SettingsStorage? get settingsStorage;
  Future<void> signIn(String email, String password, {required bool remember});
  Future<void> signUp(String name, String email, String password);
  Future<void> resetPassword(String email);
  Future<void> signOut();
}

class AuthScope extends InheritedWidget {
  const AuthScope({super.key, required this.service, required super.child});
  final AuthService service;
  static AuthService of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AuthScope>()?.service ??
      FirebaseAuthService.instance;
  @override
  bool updateShouldNotify(AuthScope oldWidget) => service != oldWidget.service;
}

class FirebaseAuthService implements AuthService {
  FirebaseAuthService._();
  static final instance = FirebaseAuthService._();
  @override
  final ProductRepository productRepository = FirestoreProductRepository();
  @override
  ShoppingRepository shoppingRepository(String uid) =>
      FirestoreShoppingRepository(uid);
  @override
  OrderRepository orderRepository(String uid, {required bool admin}) =>
      FirestoreOrderRepository(uid: uid, admin: admin);
  @override
  ProfileRepository profileRepository(String uid) =>
      FirebaseProfileRepository(uid);
  @override
  final SettingsStorage settingsStorage = PreferencesSettings();
  FirebaseAuth get _auth => FirebaseAuth.instance;
  @override
  Stream<bool> adminAccess(String uid) => FirebaseFirestore.instance
      .collection('admins')
      .doc(uid)
      .snapshots(includeMetadataChanges: true)
      .map(
        (doc) => !doc.metadata.isFromCache && doc.data()?['enabled'] == true,
      );

  AuthIdentity? _identity(User? u) => u == null
      ? null
      : AuthIdentity(
          uid: u.uid,
          email: u.email ?? '',
          name: u.displayName ?? '',
        );
  @override
  AuthIdentity? get currentUser => _identity(_auth.currentUser);
  @override
  Stream<AuthIdentity?> get changes => _auth.userChanges().map(_identity);
  @override
  bool get supportsPersistenceChoice => kIsWeb;
  Future<void> _request(Future<void> Function() action) async {
    try {
      await action();
    } on AuthFailure {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(authErrorMessage(e.code));
    } catch (_) {
      throw const AuthFailure(
        'Account services are unavailable. Please try again.',
      );
    }
  }

  @override
  Future<void> signIn(
    String email,
    String password, {
    required bool remember,
  }) => _request(() async {
    if (kIsWeb) {
      await _auth.setPersistence(
        remember ? Persistence.LOCAL : Persistence.SESSION,
      );
    }
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  });
  @override
  Future<void> signUp(String name, String email, String password) =>
      _request(() async {
        if (kIsWeb) await _auth.setPersistence(Persistence.LOCAL);
        final credential = await _auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        try {
          await credential.user!.updateDisplayName(name);
        } catch (_) {
          await _auth.signOut();
          throw const AuthFailure(
            'Your account was created, but the name could not be saved. Please log in to continue.',
          );
        }
      });
  @override
  Future<void> resetPassword(String email) =>
      _request(() => _auth.sendPasswordResetEmail(email: email));
  @override
  Future<void> signOut() => _request(_auth.signOut);
}

String authErrorMessage(String code) => switch (code) {
  'invalid-credential' ||
  'wrong-password' ||
  'user-not-found' => 'Email or password is incorrect.',
  'email-already-in-use' => 'An account already exists with this email. Please log in or reset your password.',
  'invalid-email' => 'Please enter a valid email address.',
  'weak-password' => 'Choose a stronger password with at least 8 characters.',
  'user-disabled' => 'This account has been disabled.',
  'too-many-requests' => 'Too many attempts. Please wait and try again.',
  'network-request-failed' => 'Check your internet connection and try again.',
  'operation-not-allowed' =>
    'Email/password sign-in is not enabled. Please contact support.',
  'unauthorized-domain' =>
    'This website is not authorized for sign-in. Please contact support.',
  _ => 'The request could not be completed. Please try again.',
};
