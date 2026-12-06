import 'test_support.dart';

import 'package:andaz_store/screens/admin_product_editor_screen.dart';
import 'package:andaz_store/screens/admin_orders_screen.dart';

void main() {
  setUpAll(loadTestFonts);
  test(
    'Admin catalog edits remove stale quotes and preserve order snapshots',
    () {
      final s = DemoStore(includeFixtures: true);
      addTearDown(s.dispose);
      final old = s.products.first;
      final order = seedOrder(s);
      s.addToCart(old, 'M', 1);
      s.savePreviewProduct(
        DemoProduct(
          old.id,
          'Updated garment',
          7000,
          old.category,
          old.image,
          old.tag,
          old.color,
          old.description,
          stockQuantity: 3,
        ),
        hidden: true,
      );
      expect(s.cart, isEmpty);
      expect(s.addToCart(old, 'M', 1), isFalse);
      expect(s.products.any((p) => p.id == old.id), isFalse);
      expect(order.items.first.unitPrice, 6450);
      expect(order.items.first.name, old.name);
      s.deletePreviewProduct(old.id);
      expect(s.adminPreviewProducts.any((p) => p.id == old.id), isFalse);
    },
  );
  test('Admin status updates preserve totals and add only local notices when opted in', () {
    final s = DemoStore(includeFixtures: true);
    addTearDown(s.dispose);
    final o = seedOrder(s);
    final notices = s.notices.length;
    s.updatePreviewOrderStatus(
      o.id,
      DemoOrderStatus.shipped,
      notifyCustomer: true,
    );
    expect(s.orders.single.status, DemoOrderStatus.shipped);
    expect(s.orders.single.total, o.total);
    expect(s.notices.length, notices + 1);
    s.setOrderUpdates(false);
    s.updatePreviewOrderStatus(
      o.id,
      DemoOrderStatus.delivered,
      notifyCustomer: true,
    );
    expect(s.notices.length, notices + 1);
  });
  testWidgets(
    'Admin editor rejects incomplete form and saves valid local product',
    (tester) async {
      viewport(tester);
      final s = DemoStore(includeFixtures: true);
      addTearDown(s.dispose);
      final p = s.products.first;
      await tester.pumpWidget(
        testApp(AdminProductEditorScreen(store: s, product: p)),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, '');
      await tap(tester, find.text('Save product'));
      expect(find.text('Enter a product name'), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField).first,
        'Refined sample kurta',
      );
      await tap(tester, find.text('Save product'));
      expect(s.products.first.name, 'Refined sample kurta');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Admin order status selector saves to shared session', (
    tester,
  ) async {
    viewport(tester);
    final s = DemoStore(includeFixtures: true);
    addTearDown(s.dispose);
    seedOrder(s);
    await tester.pumpWidget(testApp(AdminOrdersScreen(store: s)));
    await tester.pumpAndSettle();
    await tap(tester, find.byType(DropdownButtonFormField<DemoOrderStatus>));
    await tap(tester, find.text('Shipped').last);
    await tap(tester, find.text('Save status'));
    expect(s.orders.single.status, DemoOrderStatus.shipped);
    expect(tester.takeException(), isNull);
  });
}
