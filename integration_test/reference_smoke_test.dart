import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/widget_test.dart' as references;
import '../test/test_support.dart' as fixtures;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('All 25 interfaces run in Android portrait and landscape', (
    tester,
  ) async {
    try {
      for (final orientation in [
        DeviceOrientation.portraitUp,
        DeviceOrientation.landscapeLeft,
      ]) {
        await SystemChrome.setPreferredOrientations([orientation]);
        await tester.pump(const Duration(seconds: 1));
        final store = fixtures.DemoStore(includeFixtures: true);
        final order = fixtures.seedOrder(store);
        store.saveAddress(fixtures.delivery, label: 'Home', makeDefault: true);
        store.addToCart(store.products.first, 'M', 1);
        final screens = references.screens(store, order);
        for (final entry in screens.entries) {
          await tester.pumpWidget(fixtures.testApp(entry.value));
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: '${entry.key} ${orientation.name}',
          );
          final scroll = find.byType(Scrollable);
          if (scroll.evaluate().isNotEmpty) {
            await tester.drag(scroll.first, const Offset(0, -250));
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: '${entry.key} scroll ${orientation.name}',
            );
          }
          debugPrint('ANDROID_SCREEN_PASSED: ${orientation.name} ${entry.key}');
          await tester.pumpWidget(const SizedBox());
          await tester.pumpAndSettle();
        }
        store.dispose();
      }
    } finally {
      await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    }
  });
}
