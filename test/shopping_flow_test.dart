import 'test_support.dart';

import 'package:andaz_store/screens/shop_screen.dart';
import 'package:andaz_store/screens/filter_sort_screen.dart';
import 'package:andaz_store/screens/product_details_screen.dart';
import 'package:andaz_store/screens/cart_screen.dart';
import 'package:andaz_store/screens/checkout_screen.dart';
import 'package:andaz_store/widgets/product_card.dart';

void main() {
  setUpAll(loadTestFonts);
  test('Cart merges variants, enforces aggregate stock and preserves shipping threshold', () {
    final s = DemoStore(includeFixtures: true);
    addTearDown(s.dispose);
    final p = s.products.first;
    expect(s.addToCart(p, 'M', 1), isTrue);
    expect(s.total, 6700);
    expect(s.addToCart(p, 'M', 1), isTrue);
    expect(s.cart.length, 1);
    expect(s.total, 12900);
    expect(s.shipping, 0);
    expect(s.addToCart(p, 'L', 6), isTrue);
    expect(s.addToCart(p, 'S', 1), isFalse);
    expect(s.addToCart(p, 'unknown', 1), isFalse);
    s.changeQuantity(s.cart.first.key, 0);
    expect(s.cart.first.quantity, 2);
    for (final item in List.of(s.cart)) {
      s.removeFromCart(item.key);
    }
    expect(s.total, 0);
  });
  testWidgets('Filter sheet applies category and sorting to actual products', (
    tester,
  ) async {
    viewport(tester);
    final s = DemoStore(includeFixtures: true);
    addTearDown(s.dispose);
    await tester.pumpWidget(testApp(ShopScreen(store: s)));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Filters'));
    expect(find.byType(FilterSortScreen), findsOneWidget);
    await tap(tester, find.text('Men'));
    await tap(tester, find.text('Price: high to low'));
    await tap(tester, find.text('Show 2 results'));
    expect(find.byType(ProductCard), findsNWidgets(2));
    expect(
      tester.widget<ProductCard>(find.byType(ProductCard).first).name,
      'Navy Textured Shalwar Kameez',
    );
    await tester.enterText(find.byType(TextField).first, 'unknown garment');
    await tester.pumpAndSettle();
    expect(find.text('No matching styles'), findsOneWidget);
  });
  testWidgets(
    'Product requires a size, adds quantity and opens shared cart/checkout',
    (tester) async {
      viewport(tester);
      final s = DemoStore(includeFixtures: true);
      addTearDown(s.dispose);
      await tester.pumpWidget(
        testApp(ProductDetailsScreen(product: s.products.first, store: s)),
      );
      await tester.pumpAndSettle();
      await tap(tester, find.text('Add to bag'));
      expect(find.text('Select your size to continue.'), findsOneWidget);
      expect(s.itemCount, 0);
      await tap(tester, find.text('M'));
      await tap(tester, find.byTooltip('Increase quantity'));
      await tap(tester, find.text('Add to bag'));
      expect(s.itemCount, 2);
      await tap(tester, find.text('View bag'));
      expect(find.byType(CartScreen), findsOneWidget);
      await tap(tester, find.byTooltip('Decrease quantity'));
      expect(s.total, 6700);
      await tap(tester, find.text('Review checkout'));
      expect(find.byType(CheckoutScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
