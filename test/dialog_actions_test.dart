import 'dart:io';

import 'test_support.dart';

import 'package:andaz_store/screens/profile_screen.dart';
import 'package:andaz_store/screens/product_details_screen.dart';
import 'package:andaz_store/screens/checkout_screen.dart';
import 'package:andaz_store/screens/order_confirmation_screen.dart';

void main() {
  setUpAll(loadTestFonts);
  test('Project contains exactly the 25 ZIP screen files including Splash', () {
    final screens = Directory('lib/screens')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('_screen.dart'))
        .toList();
    expect(screens.length, 24);
    expect(File('lib/splash_screen.dart').existsSync(), isTrue);
  });
  testWidgets(
    'Profile manages saved addresses in a dialog without another page',
    (tester) async {
      viewport(tester);
      final s = DemoStore(includeFixtures: true);
      addTearDown(s.dispose);
      s.saveAddress(delivery, label: 'Home', makeDefault: true);
      await tester.pumpWidget(testApp(ProfileScreen(store: s)));
      await tester.pumpAndSettle();
      await tap(tester, find.text('Saved addresses'));
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Home · Default'), findsOneWidget);
      await tap(tester, find.text('Add address'));
      expect(find.byType(AlertDialog), findsNWidgets(2));
      await tap(tester, find.text('Save'));
      expect(find.text('Required'), findsWidgets);
      await tap(tester, find.text('Cancel'));
      await tap(tester, find.text('Close'));
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Product photo and size guide use dialogs on Product Details', (
    tester,
  ) async {
    viewport(tester, width: 320);
    final s = DemoStore(includeFixtures: true);
    addTearDown(s.dispose);
    final p = s.products.first;
    await tester.pumpWidget(
      testApp(ProductDetailsScreen(product: p, store: s), scale: 1.3),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Image).first);
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await tap(tester, find.byTooltip('Close photo'));
    await tap(tester, find.text('Size guide'));
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.textContaining('Available sizes:'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Checkout selects a saved address through a dialog', (
    tester,
  ) async {
    viewport(tester);
    final s = DemoStore(includeFixtures: true);
    addTearDown(s.dispose);
    s.saveAddress(delivery, label: 'Home', makeDefault: true);
    s.addToCart(s.products.first, 'M', 1);
    await tester.pumpWidget(testApp(CheckoutScreen(store: s)));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Change'));
    await tap(tester, find.text('Saved'));
    expect(find.byType(AlertDialog), findsOneWidget);
    await tap(tester, find.text('Home · Default'));
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(CheckoutScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Confirmation opens order summary in a dialog', (tester) async {
    viewport(tester);
    final s = DemoStore(includeFixtures: true);
    addTearDown(s.dispose);
    final order = seedOrder(s);
    await tester.pumpWidget(
      testApp(OrderConfirmationScreen(store: s, order: order)),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text('View order details'));
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text(order.id), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
