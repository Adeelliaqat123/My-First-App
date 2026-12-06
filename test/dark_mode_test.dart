import 'test_support.dart';

import 'package:andaz_store/screens/checkout_screen.dart';
import 'package:andaz_store/screens/order_history_screen.dart';
import 'package:andaz_store/screens/profile_screen.dart';
import 'package:andaz_store/screens/settings_screen.dart';
import 'package:andaz_store/services/app_settings.dart';
import 'package:andaz_store/widgets/brand_ui.dart';

Widget darkApp(Widget screen) => AuthScope(
  service: FakeAuthService(),
  child: MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: andazTheme(),
    darkTheme: andazDarkTheme(),
    themeMode: ThemeMode.dark,
    home: screen,
  ),
);

void main() {
  setUpAll(loadTestFonts);
  tearDown(() {
    AppSettings.instance.setThemeMode(ThemeMode.light);
    AppSettings.instance.setTextSize(AppTextSize.standard);
  });

  testWidgets('Text size setting scales text across the app', (tester) async {
    viewport(tester);
    final s = DemoStore(includeFixtures: true);
    addTearDown(s.dispose);
    await tester.pumpWidget(
      ListenableBuilder(
        listenable: AppSettings.instance,
        builder: (context, _) => AuthScope(
          service: FakeAuthService(),
          child: MaterialApp(
            theme: andazTheme(),
            builder: AppSettings.instance.applyTextSize,
            home: SettingsScreen(store: s),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Large'));
    await tester.tap(find.text('Large'));
    await tester.pumpAndSettle();
    expect(AppSettings.instance.textSize, AppTextSize.large);
    final context = tester.element(find.text('Text size'));
    expect(MediaQuery.textScalerOf(context).scale(10), closeTo(11.5, .01));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Settings switches the app theme immediately', (tester) async {
    viewport(tester);
    final s = DemoStore(includeFixtures: true);
    addTearDown(s.dispose);
    await tester.pumpWidget(testApp(SettingsScreen(store: s)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(AppSettings.instance.themeMode, ThemeMode.dark);
    await tester.tap(find.text('System'));
    await tester.pumpAndSettle();
    expect(AppSettings.instance.themeMode, ThemeMode.system);
  });

  for (final entry in <String, Widget Function(DemoStore)>{
    'Settings': (s) => SettingsScreen(store: s),
    'Profile': (s) => ProfileScreen(store: s),
    'Orders': (s) => OrderHistoryScreen(store: s),
    'Checkout': (s) => CheckoutScreen(store: s),
  }.entries) {
    testWidgets('${entry.key} renders in dark mode without errors', (
      tester,
    ) async {
      viewport(tester);
      final s = DemoStore(includeFixtures: true);
      addTearDown(s.dispose);
      seedOrder(s);
      s.addToCart(s.products.first, 'M', 1);
      await tester.pumpWidget(darkApp(entry.value(s)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final context = tester.element(find.byType(Scaffold).first);
      expect(Theme.of(context).brightness, Brightness.dark);
      expect(context.andazSurface, AndazDarkColors.surface);
    });
  }
}
