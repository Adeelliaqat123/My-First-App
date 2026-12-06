import '../widgets/store_dialogs.dart';

import 'package:flutter/material.dart';

import '../data/demo_order.dart';
import '../data/demo_store.dart';
import '../widgets/brand_ui.dart';
import '../widgets/reference_ui.dart';
import '../widgets/shopping_ui.dart';
import '../widgets/customer_navigation.dart';
import '../widgets/order_ui.dart';
import 'order_tracking_screen.dart';
import 'shop_screen.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key, required this.store});
  final DemoStore store;
  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  String _filter = 'Active';
  bool _matches(DemoOrder o) => switch (_filter) {
    'Active' => ![
      DemoOrderStatus.cancelled,
      DemoOrderStatus.delivered,
    ].contains(o.status),
    'Completed' => o.status == DemoOrderStatus.delivered,
    'Cancelled' => o.status == DemoOrderStatus.cancelled,
    _ => true,
  };
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final orders = widget.store.orders.where(_matches).toList();
      return Scaffold(
        appBar: referenceAppBar('My orders'),
        bottomNavigationBar: CustomerNavigation(store: widget.store, index: 3),
        body: ShoppingBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ['Active', 'Completed', 'Cancelled', 'All']
                      .map(
                        (s) => Padding(
                          padding: const EdgeInsets.only(right: 16),
                          child: InkWell(
                            onTap: () => setState(() => _filter = s),
                            child: Container(
                              padding: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(
                                    color: s == _filter
                                        ? AndazColors.bronze
                                        : Colors.transparent,
                                    width: 2,
                                  ),
                                ),
                              ),
                              child: Text(
                                s,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: s == _filter
                                      ? context.andazInk
                                      : AndazColors.muted,
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 22),
              OrderSyncNotice(store: widget.store),
              if (orders.isEmpty)
                EmptyShoppingState(
                  icon: Icons.receipt_long_outlined,
                  title: 'No orders here yet',
                  message: 'Your orders will appear here.',
                  action: 'Explore styles',
                  onAction: () =>
                      openScreen(context, ShopScreen(store: widget.store)),
                ),
              ...orders.map(
                (o) => Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: ReferencePanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                o.id,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            OrderStatusBadge(status: o.status),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          orderDate(o.createdAt),
                          style: const TextStyle(
                            fontSize: 11,
                            color: AndazColors.muted,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            for (final i in o.items.take(3))
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: SizedBox(
                                    width: 50,
                                    height: 58,
                                    child: FashionImage(i.image),
                                  ),
                                ),
                              ),
                            Expanded(
                              child: Text(
                                '${o.itemCount} items',
                                textAlign: TextAlign.right,
                                style: const TextStyle(fontSize: 11),
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 30),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: 16,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              formatPrice(o.total),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 18,
                              ),
                            ),
                            OutlinedButton(
                              onPressed: () => openScreen(
                                context,
                                OrderTrackingScreen(
                                  order: o,
                                  store: widget.store,
                                ),
                              ),
                              child: const Text(
                                'Track order',
                                style: TextStyle(fontSize: 11),
                              ),
                            ),
                          ],
                        ),
                        TextButton(
                          onPressed: () => showOrderSummary(context, o),
                          child: const Text(
                            'View details',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Text(
                'Orders only · No shipment is created.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10, color: AndazColors.muted),
              ),
            ],
          ),
        ),
      );
    },
  );
}
