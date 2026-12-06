import 'test_support.dart';
import 'widget_test.dart' as reference;

import 'package:andaz_store/screens/login_screen.dart';
import 'package:andaz_store/splash_screen.dart';

void main() {
  setUpAll(loadTestFonts);
  for (final size in [const Size(844, 390), const Size(640, 320)]) {
    final fixture = DemoStore(includeFixtures: true);
    final names = reference.screens(fixture, seedOrder(fixture)).keys;
    for (final name in names) {
      testWidgets('$name landscape ${size.width}x${size.height}', (
        tester,
      ) async {
        viewport(tester, width: size.width, height: size.height);
        final store = DemoStore(includeFixtures: true);
        addTearDown(store.dispose);
        final order = seedOrder(store);
        store.addToCart(store.products.first, 'M', 1);
        await tester.pumpWidget(
          testApp(reference.screens(store, order)[name]!),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (find.byType(Scrollable).evaluate().isNotEmpty) {
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, -250),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      });
    }
  }
  test('Normal store contains no seeded products, notifications or account identity', () {
    final s = DemoStore();
    expect(s.products, isEmpty);
    expect(s.notices, isEmpty);
    expect(s.displayName, isEmpty);
    expect(s.email, isEmpty);
    s.dispose();
  });
  testWidgets('Splash and CTA remain horizontally centered', (tester) async {
    viewport(tester);
    await tester.pumpWidget(testApp(const SplashScreen()));
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.text('ANDAZ')).dx, closeTo(195, 1));
    expect(
      tester.getCenter(find.widgetWithText(ElevatedButton, 'Get Started')).dx,
      closeTo(195, 1),
    );
  });
  testWidgets(
    'Login has no guest access and retains entered values after rotation',
    (tester) async {
      viewport(tester);
      await tester.pumpWidget(testApp(const LoginScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Continue as guest'), findsNothing);
      expect(find.text('or'), findsNothing);
      await tester.enterText(
        find.byType(TextFormField).first,
        'customer@example.com',
      );
      await tester.enterText(
        find.byType(TextFormField).last,
        'private-password',
      );
      tester.view.physicalSize = const Size(844, 390);
      await tester.pumpAndSettle();
      expect(find.text('customer@example.com'), findsOneWidget);
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField).last)
            .controller!
            .text,
        'private-password',
      );
      expect(tester.takeException(), isNull);
    },
  );
}
