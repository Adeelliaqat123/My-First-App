import '../widgets/store_dialogs.dart';

import 'package:flutter/material.dart';

import '../utils/image_helpers.dart';

import '../data/demo_store.dart';
import '../widgets/brand_ui.dart';
import '../widgets/reference_ui.dart';
import '../widgets/shopping_ui.dart';
import '../widgets/customer_navigation.dart';
import 'auth_gate.dart';
import '../services/auth_service.dart';
import 'cart_screen.dart';
import 'wishlist_screen.dart';
import 'order_history_screen.dart';
import 'settings_screen.dart';
import 'edit_profile_screen.dart';
import 'notifications_screen.dart';
import 'admin_dashboard_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.store});
  final DemoStore store;
  Widget _tile(
    BuildContext context,
    IconData icon,
    String label,
    Widget screen,
  ) => ListTile(
    leading: Icon(icon, size: 21, color: AndazColors.bronze),
    title: Text(label, style: const TextStyle(fontSize: 13)),
    trailing: const Icon(Icons.chevron_right, size: 20),
    onTap: () => openScreen(context, screen),
  );
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => Scaffold(
      appBar: referenceAppBar('Profile'),
      bottomNavigationBar: CustomerNavigation(store: store, index: 4),
      body: ShoppingBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ReferencePanel(
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AndazColors.line,
                    backgroundImage: store.profileImage == null
                        ? null
                        : photoProvider(store.profileImage!),
                    child: store.profileImage == null
                        ? Text(
                            store.displayName.trim().isEmpty
                                ? 'A'
                                : store.displayName.trim()[0].toUpperCase(),
                            style: const TextStyle(
                              fontSize: 22,
                              color: AndazColors.bronze,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          store.displayName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          store.email,
                          style: const TextStyle(
                            fontSize: 10,
                            color: AndazColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit profile',
                    onPressed: () =>
                        openScreen(context, EditProfileScreen(store: store)),
                    icon: const Icon(Icons.edit_outlined, size: 20),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                for (final entry in [
                  ('${store.orders.length}', 'Orders'),
                  ('${store.favourites.length}', 'Favorites'),
                  ('${store.verificationHistory.length}', 'QR checks'),
                ])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: ReferencePanel(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Column(
                          children: [
                            Text(
                              entry.$1,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              entry.$2,
                              style: const TextStyle(
                                fontSize: 10,
                                color: AndazColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            ReferencePanel(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _tile(
                    context,
                    Icons.receipt_long_outlined,
                    'My orders',
                    OrderHistoryScreen(store: store),
                  ),
                  const Divider(height: 1, indent: 55),
                  _tile(
                    context,
                    Icons.favorite_border,
                    'Favorites',
                    WishlistScreen(store: store),
                  ),
                  const Divider(height: 1, indent: 55),
                  ListTile(
                    leading: const Icon(
                      Icons.location_on_outlined,
                      color: AndazColors.bronze,
                    ),
                    title: const Text(
                      'Saved addresses',
                      style: TextStyle(fontSize: 13),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => showSavedAddresses(context, store),
                  ),
                  const Divider(height: 1, indent: 55),
                  ListTile(
                    leading: const Icon(
                      Icons.qr_code_scanner,
                      color: AndazColors.bronze,
                    ),
                    title: const Text(
                      'Verification history',
                      style: TextStyle(fontSize: 13),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => showVerificationHistory(context, store),
                  ),
                  const Divider(height: 1, indent: 55),
                  _tile(
                    context,
                    Icons.notifications_none,
                    'Notifications',
                    NotificationsScreen(store: store),
                  ),
                  const Divider(height: 1, indent: 55),
                  _tile(
                    context,
                    Icons.settings_outlined,
                    'Settings',
                    SettingsScreen(store: store),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            ReferencePanel(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _tile(
                    context,
                    Icons.shopping_bag_outlined,
                    'Shopping bag',
                    CartScreen(store: store),
                  ),
                  if (store.isAdmin)
                    _tile(
                      context,
                      Icons.admin_panel_settings_outlined,
                      'Admin application',
                      AdminDashboardScreen(store: store),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            ReferencePanel(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(Icons.logout, size: 21),
                title: const Text('Log out', style: TextStyle(fontSize: 13)),
                onTap: () async {
                  final auth = AuthScope.of(context);
                  try {
                    await auth.signOut();
                    if (context.mounted) openAuthenticatedApp(context);
                  } on AuthFailure catch (e) {
                    if (context.mounted) previewMessage(context, e.message);
                  }
                },
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Profile details are saved to your account.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AndazColors.muted, fontSize: 10),
            ),
          ],
        ),
      ),
    ),
  );
}
