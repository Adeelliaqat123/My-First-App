import '../widgets/store_dialogs.dart';

import 'package:flutter/material.dart';

import '../data/demo_store.dart';
import '../data/demo_extras.dart';
import '../data/demo_order.dart';
import '../widgets/brand_ui.dart';
import '../widgets/reference_ui.dart';
import '../widgets/shopping_ui.dart';
import 'shop_screen.dart';
import 'settings_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, required this.store});
  final DemoStore store;
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  String _filter = 'All';
  void _open(DemoNotice n) {
    widget.store.markNoticeRead(n.id);
    switch (n.type) {
      case DemoNoticeType.collection:
        openScreen(context, ShopScreen(store: widget.store));
      case DemoNoticeType.account:
        openScreen(context, SettingsScreen(store: widget.store));
      case DemoNoticeType.order:
        final order = widget.store.orders
            .where((o) => o.id == n.entityId)
            .firstOrNull;
        if (order != null) {
          showOrderSummary(context, order);
        } else {
          previewMessage(context, 'This local order is no longer available.');
        }
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final notices =
          widget.store.notices
              .where(
                (n) => switch (_filter) {
                  'Orders' => n.type == DemoNoticeType.order,
                  'Offers' => n.type == DemoNoticeType.collection,
                  'Unread' => !n.isRead,
                  _ => true,
                },
              )
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return Scaffold(
        appBar: referenceAppBar(
          'Notifications',
          actions: [
            TextButton(
              onPressed: widget.store.markAllNoticesRead,
              child: const Text(
                'Mark all read',
                style: TextStyle(fontSize: 10),
              ),
            ),
          ],
        ),
        body: ShoppingBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 10,
                children: ['All', 'Orders', 'Offers', 'Unread']
                    .map(
                      (s) => ChoiceChip(
                        label: Text(s, style: const TextStyle(fontSize: 12)),
                        selected: _filter == s,
                        onSelected: (_) => setState(() => _filter = s),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 24),
              if (notices.isEmpty)
                const EmptyShoppingState(
                  icon: Icons.notifications_none,
                  title: 'All caught up',
                  message: 'No notifications in this view.',
                ),
              ...notices.map(
                (n) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        orderDate(n.createdAt).toUpperCase(),
                        style: const TextStyle(
                          fontSize: 9,
                          letterSpacing: 1,
                          color: AndazColors.muted,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Material(
                        color: n.isRead
                            ? context.andazSurface
                            : AndazColors.gold.withValues(alpha: .10),
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => _open(n),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: context.andazBackground,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    switch (n.type) {
                                      DemoNoticeType.order =>
                                        Icons.local_shipping_outlined,
                                      DemoNoticeType.collection =>
                                        Icons.local_offer_outlined,
                                      _ => Icons.person_outline,
                                    },
                                    size: 21,
                                    color: AndazColors.bronze,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        n.title,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        n.body,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          height: 1.8,
                                          color: AndazColors.muted,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      const Text(
                                        'Order update',
                                        style: TextStyle(
                                          fontSize: 9,
                                          color: AndazColors.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (!n.isRead)
                                  const Icon(
                                    Icons.circle,
                                    size: 6,
                                    color: AndazColors.bronze,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              TextButton(
                onPressed: () =>
                    openScreen(context, SettingsScreen(store: widget.store)),
                child: const Text(
                  'Manage notification preferences',
                  style: TextStyle(fontSize: 11),
                ),
              ),
              const Text(
                'Notifications · Offers arrive by push (Firebase Cloud Messaging); order updates also appear on your phone.',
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
