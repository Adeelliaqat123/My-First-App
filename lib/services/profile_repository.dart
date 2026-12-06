import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'product_photo_service.dart';
import 'supabase_service.dart';

/// Account details kept in `users/{uid}` (Cloud Firestore).
class UserProfile {
  const UserProfile({
    required this.name,
    required this.contactEmail,
    this.phone = '',
    this.address = '',
    this.photoUrl,
  });
  final String name, contactEmail, phone, address;
  final String? photoUrl;

  Map<String, dynamic> toMap() => {
    'name': name,
    'contactEmail': contactEmail,
    'phone': phone,
    'address': address,
    if (photoUrl != null) 'photoUrl': photoUrl,
  };

  factory UserProfile.fromMap(Map<String, dynamic> data) {
    String text(String key) => data[key] is String ? data[key] as String : '';
    final photo = data['photoUrl'];
    return UserProfile(
      name: text('name'),
      contactEmail: text('contactEmail'),
      phone: text('phone'),
      address: text('address'),
      photoUrl: photo is String && photo.isNotEmpty ? photo : null,
    );
  }
}

class ProfileFailure implements Exception {
  const ProfileFailure(this.message);
  final String message;
}

/// What happened when a profile was saved.
class ProfileSaveResult {
  const ProfileSaveResult({this.emailVerificationSentTo});

  /// Set when a new sign-in email must be confirmed from the inbox first.
  final String? emailVerificationSentTo;
}

abstract interface class ProfileRepository {
  Stream<UserProfile?> watch();
  Future<ProfileSaveResult> save(UserProfile profile);
  Future<String> uploadPhoto(ProductPhoto photo);
}

class FirebaseProfileRepository implements ProfileRepository {
  FirebaseProfileRepository(this.uid);
  final String uid;

  DocumentReference<Map<String, dynamic>> get _doc =>
      FirebaseFirestore.instance.collection('users').doc(uid);

  @override
  Stream<UserProfile?> watch() => _doc.snapshots().map((snapshot) {
    final data = snapshot.data();
    return data == null ? null : UserProfile.fromMap(data);
  });

  @override
  Future<ProfileSaveResult> save(UserProfile profile) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.uid != uid) {
      throw const ProfileFailure('Please log in again to save your profile.');
    }
    try {
      await _doc.set({
        ...profile.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (user.displayName != profile.name) {
        await user.updateDisplayName(profile.name);
      }
      final email = profile.contactEmail.trim();
      if (email.isNotEmpty && email != user.email) {
        // Firebase changes the sign-in email only after the link is opened.
        await user.verifyBeforeUpdateEmail(email);
        return ProfileSaveResult(emailVerificationSentTo: email);
      }
      return const ProfileSaveResult();
    } on FirebaseAuthException catch (e) {
      throw ProfileFailure(switch (e.code) {
        'requires-recent-login' =>
          'Your details were saved. To change your sign-in email, log out, log in again and retry.',
        'email-already-in-use' =>
          'Your details were saved, but another account already uses that email.',
        'invalid-email' => 'Please enter a valid email address.',
        _ => 'Your details were saved, but the sign-in email could not be changed.',
      });
    } on FirebaseException catch (e) {
      throw ProfileFailure(
        e.code == 'permission-denied'
            ? 'Your profile could not be saved. The store database rules need updating.'
            : 'Your profile could not be saved. Check your connection and try again.',
      );
    }
  }

  @override
  Future<String> uploadPhoto(ProductPhoto photo) async {
    final validated = ProductPhoto.validate(photo.bytes);
    final path = '$uid/avatar';
    final bucket = SupabaseService.client.storage.from('avatars');
    try {
      await bucket.uploadBinary(
        path,
        validated.bytes,
        fileOptions: FileOptions(
          contentType: validated.contentType,
          upsert: true,
        ),
      );
    } on StorageException {
      throw const ProfilePhotoUploadFailure();
    }
    // One file per user is overwritten; the version busts image caches.
    return '${bucket.getPublicUrl(path)}?v=${DateTime.now().millisecondsSinceEpoch}';
  }
}

class ProfilePhotoUploadFailure extends ProfileFailure {
  const ProfilePhotoUploadFailure()
    : super(
        'Your photo could not be uploaded. Check your connection and try again.',
      );
}

/// Opens the camera or gallery and returns a validated, compressed photo.
class ProfilePhotoPicker {
  Future<ProductPhoto?> pick(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
        preferredCameraDevice: CameraDevice.front,
      );
      if (file == null) return null;
      return ProductPhoto.validate(await file.readAsBytes());
    } on PlatformException {
      throw PhotoFailure(
        source == ImageSource.camera
            ? 'The camera is not available. Allow camera access or choose from the gallery.'
            : 'Photos could not be opened. Allow photo access and try again.',
      );
    }
  }
}

/// Device-level app settings (shared_preferences).
abstract interface class SettingsStorage {
  Future<Map<String, Object>> load();
  Future<void> write(String key, Object value);
}

class PreferencesSettings implements SettingsStorage {
  static const _prefix = 'andaz.settings.';
  @override
  Future<Map<String, Object>> load() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      for (final key in prefs.getKeys().where((k) => k.startsWith(_prefix)))
        key.substring(_prefix.length): ?prefs.get(key),
    };
  }

  @override
  Future<void> write(String key, Object value) async {
    final prefs = await SharedPreferences.getInstance();
    final name = '$_prefix$key';
    final ok = switch (value) {
      bool v => await prefs.setBool(name, v),
      String v => await prefs.setString(name, v),
      int v => await prefs.setInt(name, v),
      _ => throw ArgumentError.value(value, key, 'Unsupported setting'),
    };
    if (!ok) throw StateError('Device storage unavailable');
  }
}
