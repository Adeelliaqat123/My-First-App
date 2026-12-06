import 'dart:async';

import 'package:andaz_store/data/demo_extras.dart';
import 'package:andaz_store/data/demo_store.dart';
import 'package:andaz_store/services/product_repository.dart';
import 'package:andaz_store/utils/qr_codes.dart';
import 'package:flutter_test/flutter_test.dart';

class _Catalog implements ProductRepository {
  final changes = StreamController<List<CatalogRecord>>.broadcast();
  @override
  String newId() => 'id';
  @override
  Stream<List<CatalogRecord>> watch({required bool admin}) => changes.stream;
  @override
  Future<void> save(CatalogRecord record, {required bool create}) async {}
  @override
  Future<void> delete(String id) async {}
}

void main() {
  test('Product tags round trip and reject other codes', () {
    expect(productQrPayload('abc123'), 'ANDAZ-VERIFY:abc123');
    expect(productIdFromQr('andaz-verify:AbC_12-x'), 'AbC_12-x');
    expect(productIdFromQr('  ANDAZ-VERIFY:abc  '), 'abc');
    expect(productIdFromQr('ANDAZ-VERIFY:'), isNull);
    expect(productIdFromQr('ANDAZ-VERIFY:../admins'), isNull);
    expect(productIdFromQr('https://example.com'), isNull);
  });

  test('Tags are checked against the live catalog', () async {
    final store = DemoStore();
    final catalog = _Catalog();
    addTearDown(() {
      store.dispose();
      catalog.changes.close();
    });
    store.isAdmin = true; // Admins also load hidden products.
    store.connectCatalog(catalog);
    expect(
      store.previewVerification(productQrPayload('ivory')).status,
      DemoVerificationStatus.unavailable,
      reason: 'catalog still loading',
    );
    catalog.changes.add([
      CatalogRecord(demoProducts[0]),
      CatalogRecord(demoProducts[1], active: false),
    ]);
    await Future<void>.delayed(Duration.zero);
    final ok = store.previewVerification(productQrPayload(demoProducts[0].id));
    expect(ok.status, DemoVerificationStatus.verified);
    expect(ok.productId, demoProducts[0].id);
    expect(
      store.previewVerification(productQrPayload(demoProducts[1].id)).status,
      DemoVerificationStatus.revoked,
    );
    expect(
      store.previewVerification(productQrPayload('missing')).status,
      DemoVerificationStatus.invalid,
    );
    expect(
      store.previewVerification('not a tag').status,
      DemoVerificationStatus.invalid,
    );
  });
}
