import 'package:flutter/material.dart';

import '../data/demo_store.dart';
import '../data/demo_order.dart';
import '../widgets/brand_ui.dart';
import '../widgets/reference_ui.dart';
import '../widgets/shopping_ui.dart';
import '../widgets/admin_navigation.dart';
import 'admin_product_editor_screen.dart';
import 'admin_products_screen.dart';
import 'admin_orders_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key, required this.store});
  final DemoStore store;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final pending = store.orders
          .where((o) => o.status == DemoOrderStatus.pending)
          .length;
      final revenue = store.orders
          .where((o) => o.status == DemoOrderStatus.delivered)
          .fold(0, (sum, o) => sum + o.total);
      final days = List.generate(
        7,
        (i) => DateTime.now().subtract(Duration(days: 6 - i)),
      );
      final counts = days
          .map(
            (d) => store.orders
                .where(
                  (o) =>
                      o.createdAt.year == d.year &&
                      o.createdAt.month == d.month &&
                      o.createdAt.day == d.day,
                )
                .length,
          )
          .toList();
      final max = counts.fold(1, (a, b) => a > b ? a : b);
      return Scaffold(
        appBar: AppBar(
          title: const AdminPreviewLabel(),
          actions: [
            IconButton(
              tooltip: 'Add product',
              onPressed: () =>
                  openScreen(context, AdminProductEditorScreen(store: store)),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        bottomNavigationBar: AdminNavigation(store: store, index: 0),
        body: ShoppingBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const EditorialHeading('Dashboard', size: 36),
              if (store.catalogLoading || store.catalogError != null)
                CatalogStatus(store: store),
              const SizedBox(height: 8),
              const Text(
                'Your store at a glance Ã‚Â· Local session data',
                style: TextStyle(fontSize: 11, color: AndazColors.muted),
              ),
              const SizedBox(height: 24),
              LayoutBuilder(
                builder: (context, c) => Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final v in [
                      (
                        Icons.shopping_bag_outlined,
                        '${store.orders.length}',
                        'Orders',
                      ),
                      (
                        Icons.payments_outlined,
                        formatPrice(revenue),
                        'Delivered order value',
                      ),
                      (Icons.hourglass_top, '$pending', 'Pending orders'),
                      (
                        Icons.inventory_2_outlined,
                        '${store.products.length}',
                        'Visible products',
                      ),
                    ])
                      SizedBox(
                        width: (c.maxWidth - 12) / 2,
                        child: ReferencePanel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(v.$1, color: AndazColors.bronze, size: 22),
                              const SizedBox(height: 18),
                              Text(
                                v.$2,
                                style: const TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                v.$3,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AndazColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              ReferencePanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Orders this week',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Orders this week',
                      style: TextStyle(fontSize: 10, color: AndazColors.muted),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 150,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: List.generate(
                          7,
                          (i) => Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(
                                  '${counts[i]}',
                                  style: const TextStyle(fontSize: 9),
                                ),
                                const SizedBox(height: 5),
                                Container(
                                  width: 18,
                                  height: 4 + 80 * counts[i] / max,
                                  decoration: BoxDecoration(
                                    color: i == 6
                                        ? AndazColors.ink
                                        : AndazColors.gold,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  [
                                    'M',
                                    'T',
                                    'W',
                                    'T',
                                    'F',
                                    'S',
                                    'S',
                                  ][days[i].weekday - 1],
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
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              ReferencePanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const EditorialHeading('Needs action', size: 26),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.receipt_long_outlined,
                        color: AndazColors.bronze,
                      ),
                      title: Text(
                        '$pending pending orders',
                        style: const TextStyle(fontSize: 13),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () =>
                          openScreen(context, AdminOrdersScreen(store: store)),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.inventory_2_outlined,
                        color: AndazColors.bronze,
                      ),
                      title: Text(
                        '${store.adminPreviewProducts.where((p) => p.stock < 5).length} products low in stock',
                        style: const TextStyle(fontSize: 13),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => openScreen(
                        context,
                        AdminProductsScreen(store: store),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Product management is connected to the store. Order management and sales reporting are awaiting integration.',
                style: TextStyle(
                  fontSize: 10,
                  height: 1.8,
                  color: AndazColors.muted,
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
