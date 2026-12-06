import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SavedCartLine {
  const SavedCartLine(this.productId, this.size, this.quantity);
  final String productId, size;
  final int quantity;
  String get key => '$productId:$size';
  String get documentId => base64Url
      .encode(utf8.encode(jsonEncode([productId, size])))
      .replaceAll('=', '');
  Map<String, dynamic> toMap() => {
    'productId': productId,
    'selectedSize': size,
    'quantity': quantity,
  };
  factory SavedCartLine.fromMap(Map<String, dynamic> data) {
    if (data['productId'] is! String ||
        (data['productId'] as String).isEmpty ||
        data['selectedSize'] is! String ||
        (data['selectedSize'] as String).isEmpty ||
        data['quantity'] is! int ||
        (data['quantity'] as int) < 1 ||
        (data['quantity'] as int) > 99) {
      throw const FormatException('Invalid saved cart item');
    }
    return SavedCartLine(
      data['productId'] as String,
      data['selectedSize'] as String,
      data['quantity'] as int,
    );
  }
}

class ShoppingChange {
  const ShoppingChange(this.collection, this.id, this.data, this.revision);
  final String collection, id;
  final Map<String, dynamic>? data;
  final int revision;
  String get key => '$collection/$id';
  Map<String, dynamic> toMap() => {
    'collection': collection,
    'id': id,
    'data': data,
    'revision': revision,
  };
  factory ShoppingChange.fromMap(Map<String, dynamic> value) {
    final collection = value['collection'];
    final id = value['id'];
    final revision = value['revision'];
    if (!['cart', 'wishlist'].contains(collection) ||
        id is! String ||
        id.isEmpty ||
        id.contains('/') ||
        revision is! int) {
      throw const FormatException('Invalid pending change');
    }
    final data = value['data'] == null
        ? null
        : Map<String, dynamic>.from(value['data'] as Map);
    if (data != null &&
        collection == 'cart' &&
        SavedCartLine.fromMap(data).documentId != id) {
      throw const FormatException('Invalid cart identity');
    }
    if (data != null && collection == 'wishlist' && data['productId'] != id) {
      throw const FormatException('Invalid wishlist identity');
    }
    return ShoppingChange(collection as String, id, data, revision);
  }
}

abstract interface class ShoppingRepository {
  String get cacheKey;
  Stream<List<SavedCartLine>> watchCart();
  Stream<Set<String>> watchWishlist();
  Future<void> apply(ShoppingChange change);
}

class FirestoreShoppingRepository implements ShoppingRepository {
  FirestoreShoppingRepository(this.uid);
  final String uid;
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  @override
  String get cacheKey => 'andaz.shopping.v1.${_db.app.options.projectId}.$uid';
  CollectionReference<Map<String, dynamic>> _collection(String name) =>
      _db.collection('users').doc(uid).collection(name);
  @override
  Stream<List<SavedCartLine>> watchCart() => _collection('cart')
      .snapshots(includeMetadataChanges: true)
      .where(
        (snapshot) =>
            !snapshot.metadata.isFromCache &&
            !snapshot.metadata.hasPendingWrites,
      )
      .map(
        (snapshot) => snapshot.docs
            .map((doc) => SavedCartLine.fromMap(doc.data()))
            .toList(),
      );
  @override
  Stream<Set<String>> watchWishlist() => _collection('wishlist')
      .snapshots(includeMetadataChanges: true)
      .where(
        (snapshot) =>
            !snapshot.metadata.isFromCache &&
            !snapshot.metadata.hasPendingWrites,
      )
      .map((snapshot) => snapshot.docs.map((doc) => doc.id).toSet());
  @override
  Future<void> apply(ShoppingChange change) async {
    if (FirebaseAuth.instance.currentUser?.uid != uid) {
      throw StateError('Account changed');
    }
    if (!['cart', 'wishlist'].contains(change.collection)) {
      throw StateError('Invalid collection');
    }
    final ref = _collection(change.collection).doc(change.id);
    if (change.data == null) {
      await ref.delete();
    } else {
      await ref.set({
        ...change.data!,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }
}

abstract interface class ShoppingCache {
  Future<String?> read();
  Future<void> write(String value);
}

class PreferencesShoppingCache implements ShoppingCache {
  PreferencesShoppingCache(this.key);
  final String key;
  @override
  Future<String?> read() async =>
      (await SharedPreferences.getInstance()).getString(key);
  @override
  Future<void> write(String value) async {
    if (!await (await SharedPreferences.getInstance()).setString(key, value)) {
      throw StateError('Device storage unavailable');
    }
  }
}
