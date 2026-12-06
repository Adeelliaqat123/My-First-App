import 'package:flutter/material.dart';

import '../data/demo_store.dart';
import '../screens/admin_dashboard_screen.dart';
import '../screens/admin_products_screen.dart';
import '../screens/admin_orders_screen.dart';
import '../screens/profile_screen.dart';
import 'brand_ui.dart';
import 'shopping_ui.dart';

class AdminNavigation extends StatelessWidget {
  const AdminNavigation({super.key, required this.store, required this.index});
  final DemoStore store;
  final int index;
  @override
  Widget build(BuildContext context) => NavigationBar(
    selectedIndex: index,
    backgroundColor: context.andazSurface,
    indicatorColor: AndazColors.gold.withValues(alpha: .2),
    onDestinationSelected: (i) {
      if (i == index) return;
      if (i == 3) {
        openScreen(context, ProfileScreen(store: store));
        return;
      }
      openScreen(context, switch (i) {
        0 => AdminDashboardScreen(store: store),
        1 => AdminProductsScreen(store: store),
        _ => AdminOrdersScreen(store: store),
      });
    },
    destinations: const [
      NavigationDestination(
        icon: Icon(Icons.dashboard_outlined),
        label: 'Dashboard',
      ),
      NavigationDestination(
        icon: Icon(Icons.inventory_2_outlined),
        label: 'Products',
      ),
      NavigationDestination(
        icon: Icon(Icons.receipt_long_outlined),
        label: 'Orders',
      ),
      NavigationDestination(icon: Icon(Icons.person_outline), label: 'Account'),
    ],
  );
}

class AdminPreviewLabel extends StatelessWidget {
  const AdminPreviewLabel({super.key});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: AndazColors.gold.withValues(alpha: .16),
      borderRadius: BorderRadius.circular(6),
    ),
    child: const Text(
      'ADMIN',
      style: TextStyle(
        fontSize: 8,
        letterSpacing: 1,
        color: AndazColors.bronze,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}
