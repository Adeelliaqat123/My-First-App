import 'dart:convert';
import 'dart:typed_data';

import 'test_support.dart';

import 'package:andaz_store/services/product_photo_service.dart';
import 'package:andaz_store/screens/admin_product_editor_screen.dart';

final png = Uint8List.fromList(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aFOsAAAAASUVORK5CYII=',
  ),
);

class FakePhotos extends ProductPhotoService {
  ProductPhoto? selected;
  bool fail = false;
  int uploads = 0;
  @override
  Future<ProductPhoto?> choose() async => selected;
  @override
  Future<String> upload(ProductPhoto photo) async {
    uploads++;
    if (fail) throw const PhotoFailure('Upload denied.');
    return 'https://example.com/product.png';
  }
}

void main() {
  testWidgets('Editing replaces image and details on the existing product ID', (
    tester,
  ) async {
    viewport(tester);
    final store = DemoStore(includeFixtures: true);
    addTearDown(store.dispose);
    final original = store.products.first;
    final count = store.products.length;
    final photos = FakePhotos()..selected = ProductPhoto.validate(png);
    await tester.pumpWidget(
      testApp(
        AdminProductEditorScreen(
          store: store,
          product: original,
          photoService: photos,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Edited garment');
    await tap(tester, find.text('Choose from gallery'));
    await tap(tester, find.text('Save product'));
    final updated = store.products.firstWhere((p) => p.id == original.id);
    expect(updated.name, 'Edited garment');
    expect(updated.image, 'https://example.com/product.png');
    expect(store.products.length, count);
    expect(photos.uploads, 1);
  });

  setUpAll(loadTestFonts);
  test('Only PNG/JPEG under 2 MB are accepted', () {
    expect(ProductPhoto.validate(png).contentType, 'image/png');
    expect(
      () => ProductPhoto.validate(Uint8List.fromList([1, 2, 3])),
      throwsA(isA<PhotoFailure>()),
    );
    expect(
      () => ProductPhoto.validate(Uint8List(ProductPhoto.maxBytes)),
      throwsA(isA<PhotoFailure>()),
    );
  });
  testWidgets('Gallery cancellation preserves the original product image', (
    tester,
  ) async {
    viewport(tester);
    final store = DemoStore(includeFixtures: true);
    addTearDown(store.dispose);
    final photos = FakePhotos();
    await tester.pumpWidget(
      testApp(
        AdminProductEditorScreen(
          store: store,
          product: store.products.first,
          photoService: photos,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text('Choose from gallery'));
    expect(find.text('Edit product'), findsOneWidget);
    expect(photos.uploads, 0);
    expect(store.products.first.image, demoProducts.first.image);
  });
  testWidgets(
    'Failed gallery upload keeps the form and does not save a product',
    (tester) async {
      viewport(tester);
      final store = DemoStore(includeFixtures: true);
      addTearDown(store.dispose);
      final photos = FakePhotos()
        ..selected = ProductPhoto.validate(png)
        ..fail = true;
      await tester.pumpWidget(
        testApp(
          AdminProductEditorScreen(
            store: store,
            product: store.products.first,
            photoService: photos,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tap(tester, find.text('Choose from gallery'));
      await tap(tester, find.text('Save product'));
      expect(photos.uploads, 1);
      expect(find.text('Upload denied.'), findsOneWidget);
      expect(find.text('Edit product'), findsOneWidget);
      expect(store.products.first.image, demoProducts.first.image);
    },
  );
}
