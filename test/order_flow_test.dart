import 'test_support.dart';

import 'package:andaz_store/screens/checkout_screen.dart';
import 'package:andaz_store/screens/order_confirmation_screen.dart';
import 'package:andaz_store/screens/order_history_screen.dart';
import 'package:andaz_store/screens/order_tracking_screen.dart';

void main() {
  setUpAll(loadTestFonts);
  test(
    'Order snapshots are immutable and COD never implies collected payment',
    () {
      final s = DemoStore(includeFixtures: true);
      addTearDown(s.dispose);
      final o = seedOrder(s);
      expect(s.cart, isEmpty);
      expect(o.total, 6700);
      expect(o.paymentMethod, 'Cash on Delivery');
      expect(o.status, DemoOrderStatus.pending);
      s.addToCart(s.products.last, s.products.last.sizes.first, 2);
      expect(o.items.first.unitPrice, 6450);
      expect(o.itemCount, 1);
      expect(() => o.items.clear(), throwsUnsupportedError);
      final express = s.createDemoOrder(delivery, express: true);
      expect(express.shippingFee, 500);
      expect(express.total, 8200);
    },
  );
  test('Checkout rejects empty cart and invalid delivery', () {
    final s = DemoStore(includeFixtures: true);
    addTearDown(s.dispose);
    expect(() => s.createDemoOrder(delivery), throwsStateError);
    s.addToCart(s.products.first, 'M', 1);
    expect(
      () => s.createDemoOrder(
        const DemoDeliveryAddress(
          name: '',
          email: 'bad',
          phone: '',
          line: '',
          city: '',
          province: '',
        ),
      ),
      throwsArgumentError,
    );
    expect(s.itemCount, 1);
  });
  testWidgets(
    'Saved delivery proceeds through payment/review once and creates confirmation',
    (tester) async {
      viewport(tester);
      final s = DemoStore(includeFixtures: true);
      addTearDown(s.dispose);
      s.saveAddress(delivery, label: 'Home', makeDefault: true);
      s.addToCart(s.products.first, 'M', 1);
      await tester.pumpWidget(testApp(CheckoutScreen(store: s)));
      await tester.pumpAndSettle();
      expect(find.text('Change'), findsOneWidget);
      await tap(tester, find.text('Continue'));
      expect(find.text('Order summary'), findsOneWidget);
      await tap(tester, find.text('Place order'));
      expect(find.byType(OrderConfirmationScreen), findsOneWidget);
      expect(s.orders.length, 1);
      expect(s.cart, isEmpty);
      await tap(tester, find.text('Track order'));
      expect(find.byType(OrderTrackingScreen), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Customer order list routes to tracking without status mutation controls',
    (tester) async {
      viewport(tester);
      final s = DemoStore(includeFixtures: true);
      addTearDown(s.dispose);
      seedOrder(s);
      await tester.pumpWidget(testApp(OrderHistoryScreen(store: s)));
      await tester.pumpAndSettle();
      expect(
        find.byType(DropdownButtonFormField<DemoOrderStatus>),
        findsNothing,
      );
      await tap(tester, find.text('Track order'));
      expect(find.byType(OrderTrackingScreen), findsOneWidget);
      expect(s.orders.single.status, DemoOrderStatus.pending);
    },
  );
}
