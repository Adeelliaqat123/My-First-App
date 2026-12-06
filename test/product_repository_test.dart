import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:andaz_store/data/demo_store.dart';
import 'package:andaz_store/services/product_repository.dart';

class MemoryProducts implements ProductRepository {
  final changes = StreamController<List<CatalogRecord>>.broadcast();
  bool? requestedAdmin;
  bool failWrites = false;
  CatalogRecord? saved;
  bool? created;
  String? deleted;
  @override
  String newId() => 'generated-id';
  @override
  Stream<List<CatalogRecord>> watch({required bool admin}) {
    requestedAdmin = admin;
    return changes.stream;
  }

  @override
  Future<void> save(CatalogRecord record, {required bool create}) async {
    if (failWrites) throw StateError('Denied');
    saved = record;
    created = create;
  }

  @override
  Future<void> delete(String id) async {
    if (failWrites) throw StateError('Denied');
    deleted = id;
  }
}

void main() {
  test('Product schema round trips and rejects malformed prices and sizes', () {
    final record = CatalogRecord(demoProducts.first, active: false);
    final parsed = CatalogRecord.fromMap('id', record.toMap());
    expect(parsed.product.amount, 6450);
    expect(parsed.active, false);
    expect(
      () => CatalogRecord.fromMap('id', {...record.toMap(), 'price': '6450'}),
      throwsFormatException,
    );
    expect(
      () => CatalogRecord.fromMap('id', {
        ...record.toMap(),
        'availableSizes': [1],
      }),
      throwsFormatException,
    );
  });
  test('Catalog updates replace fixtures, retain hidden records for admins, and remove stale carts', () async {
    final repository = MemoryProducts();
    final store = DemoStore()..isAdmin = true;
    addTearDown(() async {
      store.dispose();
      await repository.changes.close();
    });
    store.connectCatalog(repository);
    expect(store.catalogLoading, true);
    repository.changes.add([
      CatalogRecord(demoProducts.first),
      CatalogRecord(demoProducts.last, active: false),
    ]);
    await Future<void>.delayed(Duration.zero);
    expect(store.products.length, 1);
    expect(store.adminPreviewProducts.length, 2);
    store.addToCart(store.products.first, 'M', 1);
    repository.changes.add([]);
    await Future<void>.delayed(Duration.zero);
    expect(store.products, isEmpty);
    expect(store.itemCount, 0);
    expect(store.catalogLoading, false);
  });
  test('Cloud writes require admin, propagate failures, and never simulate local success', () async {
    final repository = MemoryProducts();
    final store = DemoStore();
    addTearDown(() async {
      store.dispose();
      await repository.changes.close();
    });
    store.connectCatalog(repository);
    expect(repository.requestedAdmin, false);
    await expectLater(
      store.saveProduct(demoProducts.first, create: true),
      throwsStateError,
    );
    store.isAdmin = true;
    await store.saveProduct(demoProducts.first, create: true, hidden: true);
    expect(repository.saved!.active, false);
    expect(repository.created, true);
    expect(store.products, isEmpty);
    repository.failWrites = true;
    await expectLater(store.deleteProduct('id'), throwsStateError);
    expect(repository.deleted, isNull);
  });
  test('Catalog error is actionable and retry subscribes again', () async {
    final repository = MemoryProducts();
    final store = DemoStore();
    addTearDown(() async {
      store.dispose();
      await repository.changes.close();
    });
    store.connectCatalog(repository);
    repository.changes.addError(StateError('network'));
    await Future<void>.delayed(Duration.zero);
    expect(store.catalogError, contains('connection'));
    store.reloadCatalog();
    repository.changes.add([CatalogRecord(demoProducts.first)]);
    await Future<void>.delayed(Duration.zero);
    expect(store.catalogError, isNull);
    expect(store.products.single.id, 'ivory');
  });
}
