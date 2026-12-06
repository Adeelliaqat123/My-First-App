import 'product_image_cleanup.dart';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/demo_store.dart';

class CatalogRecord {
  const CatalogRecord(this.product, {this.active = true});
  final DemoProduct product;
  final bool active;
  factory CatalogRecord.fromMap(String id, Map<String, dynamic> data) {
    final name = data['name'];
    final price = data['price'];
    final stock = data['stockQuantity'];
    final sizes = data['availableSizes'];
    if (name is! String ||
        name.trim().length < 3 ||
        price is! int ||
        price <= 0 ||
        stock is! int ||
        stock < 0 ||
        sizes is! List ||
        sizes.isEmpty ||
        sizes.any((s) => s is! String || s.isEmpty) ||
        !['Women', 'Men', 'Kids'].contains(data['category']) ||
        data['isActive'] is! bool ||
        data['imagePath'] is! String ||
        data['color'] is! String ||
        data['description'] is! String ||
        (data['tag'] != null && data['tag'] is! String)) {
      throw const FormatException('Invalid product record');
    }
    return CatalogRecord(
      DemoProduct(
        id,
        name,
        price,
        data['category'] as String,
        data['imagePath'] as String,
        data['tag'] as String? ?? 'NEW',
        data['color'] as String,
        data['description'] as String,
        stockQuantity: stock,
        customSizes: List<String>.from(sizes),
      ),
      active: data['isActive'] as bool,
    );
  }
  Map<String, dynamic> toMap() => {
    'name': product.name,
    'price': product.amount,
    'category': product.category,
    'description': product.description,
    'imagePath': product.image,
    'availableSizes': product.sizes,
    'color': product.color,
    'tag': product.tag,
    'stockQuantity': product.stock,
    'isActive': active,
  };
}

abstract class ProductRepository {
  String newId();
  Stream<List<CatalogRecord>> watch({required bool admin});
  Future<void> save(CatalogRecord record, {required bool create});
  Future<void> delete(String id);
}

abstract interface class CatalogFreshness {
  bool get hasServerCatalog;
}

class FirestoreProductRepository
    implements ProductRepository, ProductCleanupRepository, CatalogFreshness {
  @override
  bool hasServerCatalog = false;
  final _cleanup = ProductImageCleanup.instance;
  @override
  String? get imageCleanupIssue => _cleanup.lastIssue;
  @override
  Future<int> pendingImageCleanup() => _cleanup.pending();
  @override
  Future<int> retryImageCleanup() => AutomaticProductImageCleanup(
    service: _cleanup,
    loadTasks: () async {
      final snapshot = await _products.get(
        const GetOptions(source: Source.server),
      );
      return snapshot.docs
          .map((doc) {
            final urls = doc.data()['pendingImageCleanupUrls'];
            if (urls != null &&
                (urls is! List || urls.any((value) => value is! String))) {
              throw const FormatException('Invalid cleanup task');
            }
            return RetiredProductImages(
              doc.id,
              urls == null ? [] : List<String>.from(urls as List),
            );
          })
          .where((task) => task.urls.isNotEmpty)
          .toList();
    },
    clearTask: (task) async {
      // A concurrent edit can add another URL: remove only this completed batch.
      await FirebaseFirestore.instance.runTransaction<void>((
        transaction,
      ) async {
        final ref = _products.doc(task.productId);
        final snapshot = await transaction.get(ref);
        if (snapshot.exists) {
          transaction.update(ref, {
            'pendingImageCleanupUrls': FieldValue.arrayRemove(task.urls),
          });
        }
      });
    },
  ).run();
  Future<void> _clean(bool prepared) async {
    if (!prepared) return;
    try {
      if (await retryImageCleanup() > 0) throw const ImageCleanupPending();
    } catch (_) {
      throw const ImageCleanupPending();
    }
  }

  CollectionReference<Map<String, dynamic>> get _products =>
      FirebaseFirestore.instance.collection('products');
  @override
  String newId() => _products.doc().id;
  @override
  Stream<List<CatalogRecord>> watch({required bool admin}) {
    final Query<Map<String, dynamic>> query = admin
        ? _products
        : _products.where('isActive', isEqualTo: true);
    return query
        .snapshots(includeMetadataChanges: true)
        .where((snapshot) => !snapshot.metadata.hasPendingWrites)
        .map((snapshot) {
          hasServerCatalog = !snapshot.metadata.isFromCache;
          return snapshot.docs
              .map((doc) => CatalogRecord.fromMap(doc.id, doc.data()))
              .toList();
        });
  }

  @override
  Future<void> save(CatalogRecord record, {required bool create}) async {
    final data = {...record.toMap(), 'updatedAt': FieldValue.serverTimestamp()};
    final before = create
        ? null
        : await _products
              .doc(record.product.id)
              .get(const GetOptions(source: Source.server));
    final expectedImage = before?.data()?['imagePath'] as String?;
    final prepared =
        expectedImage != null && expectedImage != record.product.image
        ? await _cleanup.prepare(expectedImage)
        : false;
    await FirebaseFirestore.instance.runTransaction<void>((transaction) async {
      final ref = _products.doc(record.product.id);
      final snapshot = await transaction.get(ref);
      if (create && snapshot.exists) throw StateError('Product already exists');
      if (!create && !snapshot.exists) {
        throw StateError('Product no longer exists');
      }
      final oldImage = snapshot.data()?['imagePath'] as String?;
      if (!create && oldImage != expectedImage) {
        throw StateError('Product image changed. Refresh before editing.');
      }
      if (create) {
        transaction.set(ref, {
          ...data,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        transaction.update(ref, {
          ...data,
          if (prepared)
            'pendingImageCleanupUrls': FieldValue.arrayUnion([expectedImage]),
        });
      }
    });
    // Also resume a previous incomplete cleanup on an ordinary edit.
    await _clean(!create || prepared);
  }

  @override
  Future<void> delete(String id) async {
    final before = await _products
        .doc(id)
        .get(const GetOptions(source: Source.server));
    final expectedImage = before.data()?['imagePath'] as String?;
    final older = before.data()?['pendingImageCleanupUrls'];
    if (older != null &&
        (older is! List || older.any((url) => url is! String))) {
      throw const FormatException('Invalid cleanup task');
    }
    bool prepared = false;
    for (final image in [?expectedImage, ...?older?.cast<String>()]) {
      if (await _cleanup.prepare(image)) prepared = true;
    }
    await FirebaseFirestore.instance.runTransaction<void>((transaction) async {
      final ref = _products.doc(id);
      final snapshot = await transaction.get(ref);
      final image = snapshot.data()?['imagePath'] as String?;
      if (snapshot.exists && image != expectedImage) {
        throw StateError('Product image changed. Refresh before deleting.');
      }
      if (snapshot.exists) transaction.delete(ref);
    });
    await _clean(prepared);
  }
}

String productErrorMessage(Object error) {
  if (error is FirebaseException && error.code == 'permission-denied') {
    return 'Product access was denied. Check your account permissions.';
  }
  if (error is FirebaseException && error.code == 'not-found') {
    return 'This product no longer exists. Refresh the catalog.';
  }
  if (error is FormatException) {
    return 'Some product information is invalid. Please contact the store.';
  }
  return 'Unable to connect to products. Check your connection and try again.';
}
