import 'package:flutter/material.dart';

import '../data/demo_store.dart';
import '../data/demo_order.dart';
import '../widgets/brand_ui.dart';
import '../widgets/reference_ui.dart';
import '../widgets/shopping_ui.dart';
import '../widgets/order_ui.dart';
import '../widgets/admin_navigation.dart';

class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key, required this.store});
  final DemoStore store;
  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  String _filter = 'All';
  final Map<String, DemoOrderStatus> _drafts = {};
  final Map<String, bool> _notify = {};
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final orders = widget.store.orders
          .where(
            (o) => switch (_filter) {
              'Processing' => [
                DemoOrderStatus.pending,
                DemoOrderStatus.confirmed,
              ].contains(o.status),
              'Shipped' => o.status == DemoOrderStatus.shipped,
              'Delivered' => o.status == DemoOrderStatus.delivered,
              'Cancelled' => o.status == DemoOrderStatus.cancelled,
              _ => true,
            },
          )
          .toList();
      return Scaffold(
        appBar: referenceAppBar(
          'Orders',
          actions: const [
            Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(child: AdminPreviewLabel()),
            ),
          ],
        ),
        bottomNavigationBar: AdminNavigation(store: widget.store, index: 2),
        body: ShoppingBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children:
                      ['All', 'Processing', 'Shipped', 'Delivered', 'Cancelled']
                          .map(
                            (s) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(
                                  s,
                                  style: const TextStyle(fontSize: 11),
                                ),
                                selected: _filter == s,
                                onSelected: (_) => setState(() => _filter = s),
                              ),
                            ),
                          )
                          .toList(),
                ),
              ),
              const SizedBox(height: 20),
              OrderSyncNotice(store: widget.store),
              if (orders.isEmpty)
                const EmptyShoppingState(
                  icon: Icons.receipt_long_outlined,
                  title: 'No orders yet',
                  message: 'Your orders will appear here after checkout.',
                ),
              ...orders.asMap().entries.map((entry) {
                final o = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: ReferencePanel(
                    padding: EdgeInsets.zero,
                    child: ExpansionTile(
                      key: ValueKey('${o.id}-$_filter'),
                      initiallyExpanded: entry.key == 0,
                      shape: const Border(),
                      collapsedShape: const Border(),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              o.id,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            formatPrice(o.total),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          '${o.delivery.name} · ${o.delivery.city}\n${orderDate(o.createdAt)} · ${o.status.label}',
                          style: const TextStyle(fontSize: 10, height: 1.8),
                        ),
                      ),
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Divider(height: 24),
                              ...o.items.map((i) => OrderItemRow(item: i)),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<DemoOrderStatus>(
                                key: ValueKey('${o.id}-${o.status.name}'),
                                initialValue: _drafts[o.id] ?? o.status,
                                decoration: const InputDecoration(
                                  labelText: 'Order status',
                                ),
                                items: DemoOrderStatus.values
                                    .map(
                                      (s) => DropdownMenuItem(
                                        value: s,
                                        child: Text(s.label),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (s) =>
                                    setState(() => _drafts[o.id] = s!),
                              ),
                              CheckboxListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text(
                                  'Show notice on this device',
                                  style: TextStyle(fontSize: 11),
                                ),
                                subtitle: const Text(
                                  'The customer sees the new status in My Orders and their in-app notifications.',
                                  style: TextStyle(fontSize: 9),
                                ),
                                value: _notify[o.id] ?? false,
                                onChanged: (v) =>
                                    setState(() => _notify[o.id] = v!),
                              ),
                              ElevatedButton(
                                onPressed: () {
                                  widget.store.updatePreviewOrderStatus(
                                    o.id,
                                    _drafts[o.id] ?? o.status,
                                    notifyCustomer: _notify[o.id] ?? false,
                                  );
                                  previewMessage(
                                    context,
                                    'Order status updated.',
                                  );
                                },
                                child: const Text('Save status'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 16),
              const Text(
                'Orders and status changes are saved to the store database and shown to the customer straight away. Cancelling an order returns its items to stock.',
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
