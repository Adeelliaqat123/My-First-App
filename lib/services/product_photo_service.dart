import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_service.dart';

class PhotoFailure implements Exception {
  const PhotoFailure(this.message);
  final String message;
}

class ProductPhoto {
  const ProductPhoto(this.bytes, this.contentType);
  final Uint8List bytes;
  final String contentType;
  static const maxBytes = 2 * 1024 * 1024;
  factory ProductPhoto.validate(Uint8List bytes) {
    if (bytes.isEmpty || bytes.length >= maxBytes) {
      throw const PhotoFailure('Choose an image smaller than 2 MB.');
    }
    final png =
        bytes.length >= 8 &&
        List.generate(8, (i) => bytes[i]).join(',') ==
            '137,80,78,71,13,10,26,10';
    final jpeg =
        bytes.length >= 3 &&
        bytes[0] == 255 &&
        bytes[1] == 216 &&
        bytes[2] == 255;
    if (!png && !jpeg) throw const PhotoFailure('Choose a JPEG or PNG image.');
    return ProductPhoto(bytes, png ? 'image/png' : 'image/jpeg');
  }
}

class ProductPhotoService {
  Future<ProductPhoto?> choose() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 80,
    );
    if (file == null) return null;
    if (await file.length() >= ProductPhoto.maxBytes) {
      throw const PhotoFailure('Choose an image smaller than 2 MB.');
    }
    return ProductPhoto.validate(await file.readAsBytes());
  }

  Future<String> upload(ProductPhoto photo) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw const PhotoFailure('Please log in before uploading.');
    }
    final admin = await FirebaseFirestore.instance
        .collection('admins')
        .doc(user.uid)
        .get(const GetOptions(source: Source.server));
    if (admin.data()?['enabled'] != true) {
      throw const PhotoFailure(
        'Admin access is required to upload product images.',
      );
    }
    // Supabase's policy independently restricts the verified Firebase UID.
    final validated = ProductPhoto.validate(photo.bytes);
    final extension = validated.contentType == 'image/png' ? 'png' : 'jpg';
    final path =
        '${user.uid}/${DateTime.now().microsecondsSinceEpoch}.$extension';
    final bucket = SupabaseService.client.storage.from('product-images');
    await bucket.uploadBinary(
      path,
      validated.bytes,
      fileOptions: FileOptions(
        contentType: validated.contentType,
        upsert: false,
      ),
    );
    return bucket.getPublicUrl(path);
  }
}
