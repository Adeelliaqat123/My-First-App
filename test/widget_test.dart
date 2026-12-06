import 'test_support.dart';

import 'package:andaz_store/splash_screen.dart';
import 'package:andaz_store/screens/login_screen.dart';
import 'package:andaz_store/screens/sign_up_screen.dart';
import 'package:andaz_store/screens/forgot_password_screen.dart';
import 'package:andaz_store/screens/home_screen.dart';
import 'package:andaz_store/screens/shop_screen.dart';
import 'package:andaz_store/screens/filter_sort_screen.dart';
import 'package:andaz_store/screens/product_details_screen.dart';
import 'package:andaz_store/screens/wishlist_screen.dart';
import 'package:andaz_store/screens/cart_screen.dart';
import 'package:andaz_store/screens/checkout_screen.dart';
import 'package:andaz_store/screens/order_confirmation_screen.dart';
import 'package:andaz_store/screens/order_history_screen.dart';
import 'package:andaz_store/screens/order_tracking_screen.dart';
import 'package:andaz_store/screens/qr_scanner_screen.dart';
import 'package:andaz_store/screens/verification_result_screen.dart';
import 'package:andaz_store/screens/notifications_screen.dart';
import 'package:andaz_store/screens/offline_sync_screen.dart';
import 'package:andaz_store/screens/profile_screen.dart';
import 'package:andaz_store/screens/edit_profile_screen.dart';
import 'package:andaz_store/screens/settings_screen.dart';
import 'package:andaz_store/screens/admin_dashboard_screen.dart';
import 'package:andaz_store/screens/admin_products_screen.dart';
import 'package:andaz_store/screens/admin_product_editor_screen.dart';
import 'package:andaz_store/screens/admin_orders_screen.dart';

Map<String, Widget> screens(DemoStore store, DemoOrder order) => {
  '01-splash': const SplashScreen(),
  '02-login': const LoginScreen(),
  '03-signup': const SignUpScreen(),
  '04-home': const HomeScreen(),
  '05-products': ShopScreen(store: store),
  '06-details': ProductDetailsScreen(
    product: store.products.first,
    store: store,
  ),
  '07-cart': CartScreen(store: store),
  '08-checkout': CheckoutScreen(store: store),
  '09-confirmation': OrderConfirmationScreen(store: store, order: order),
  '10-orders': OrderHistoryScreen(store: store),
  '11-scanner': QrScannerScreen(store: store),
  '12-verification': VerificationResultScreen(
    store: store,
    result: store.previewVerification('ANDAZ-VERIFY-IVORY'),
  ),
  '13-profile': ProfileScreen(store: store),
  '14-settings': SettingsScreen(store: store),
  '15-forgot': const ForgotPasswordScreen(),
  '16-filter': Scaffold(
    body: FilterSortScreen(
      initial: const CatalogFilter(),
      products: store.products,
    ),
  ),
  '17-favorites': WishlistScreen(store: store),
  '18-tracking': OrderTrackingScreen(order: order, store: store),
  '19-edit-profile': EditProfileScreen(store: store),
  '20-notifications': NotificationsScreen(store: store),
  '21-offline': OfflineSyncScreen(store: store),
  'A1-dashboard': AdminDashboardScreen(store: store),
  'A2-admin-products': AdminProductsScreen(store: store),
  'A3-editor': AdminProductEditorScreen(
    store: store,
    product: store.products.first,
  ),
  'A4-admin-orders': AdminOrdersScreen(store: store),
};
void main() {
  setUpAll(loadTestFonts);
  final names = screens(
    DemoStore(includeFixtures: true),
    seedOrder(DemoStore(includeFixtures: true)),
  ).keys.toList();
  for (final width in [390.0, 320.0, 800.0]) {
    for (final name in names) {
      testWidgets(
        '$name fits width $width with ${width == 320 ? 'larger' : 'normal'} text',
        (tester) async {
          viewport(tester, width: width);
          final store = DemoStore(includeFixtures: true);
          addTearDown(store.dispose);
          final order = seedOrder(store);
          store.saveAddress(delivery, label: 'Home', makeDefault: true);
          store.addToCart(store.products.first, 'M', 1);
          store.toggleFavourite(store.products.first.id);
          final key = GlobalKey();
          await tester.pumpWidget(
            RepaintBoundary(
              key: key,
              child: testApp(
                screens(store, order)[name]!,
                scale: width == 320 ? 1.3 : 1,
              ),
            ),
          );
          await tester.runAsync(() async {
            final context = tester.element(find.byType(MaterialApp));
            await Future.wait(
              demoProducts.map(
                (p) => precacheImage(AssetImage(p.image), context),
              ),
            );
          });
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: '$name initial layout',
          );
          await capture(
            tester,
            key,
            width == 390 ? name : name + width.toInt().toString(),
          );
          final scroll = find.byType(Scrollable);
          if (scroll.evaluate().isNotEmpty) {
            await tester.drag(scroll.first, const Offset(0, -380));
            await tester.runAsync(() async {
              final context = tester.element(find.byType(MaterialApp));
              await Future.wait(
                demoProducts.map(
                  (p) => precacheImage(AssetImage(p.image), context),
                ),
              );
            });
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: '$name scrolled layout',
            );
          }
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }
}
