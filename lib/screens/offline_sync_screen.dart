import 'package:flutter/material.dart';

import '../data/demo_store.dart';
import '../widgets/brand_ui.dart';
import '../widgets/connection_banner.dart';
import '../widgets/reference_ui.dart';
import '../widgets/shopping_ui.dart';

/// Live connection and sync status for the bag, favourites and orders.
class OfflineSyncScreen extends StatelessWidget {
  const OfflineSyncScreen({super.key, required this.store});
  final DemoStore store;

  void _retry(BuildContext context, bool online) {
    store.retryShopping();
    store.retryOrders();
    previewMessage(
      context,
      online
          ? 'Sync started.'
          : 'You are offline. Sync starts automatically when you reconnect.',
    );
  }

  Widget _status(
    IconData icon,
    String title,
    String state, {
    String? error,
    bool waiting = false,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AndazColors.bronze),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                error ?? state,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.5,
                  color: error != null || waiting
                      ? AndazColors.bronze
                      : AndazColors.muted,
                ),
              ),
            ],
          ),
        ),
        Icon(
          error != null
              ? Icons.error_outline
              : waiting
              ? Icons.schedule
              : Icons.check_circle_outline,
          size: 18,
          color: error != null || waiting
              ? AndazColors.bronze
              : AndazColors.gold,
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([store, ConnectionBanner.online]),
    builder: (context, _) {
      final online = ConnectionBanner.online.value;
      final unsaved = store.unsavedOrderCount;
      return Scaffold(
        appBar: referenceAppBar('Offline & sync'),
        bottomNavigationBar: ReferenceFooter(
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _retry(context, online),
              icon: const Icon(Icons.sync, size: 18),
              label: const Text('Retry sync'),
            ),
          ),
        ),
        body: ShoppingBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AndazColors.ink,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(
                      online ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
                      color: AndazColors.gold,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        online
                            ? 'Online · Connected to the ANDAZ store'
                            : 'Offline · Showing items saved on this phone',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AndazColors.cream,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const EditorialHeading('Sync status', size: 34),
              const SizedBox(height: 12),
              ReferencePanel(
                child: Column(
                  children: [
                    _status(
                      Icons.shopping_bag_outlined,
                      'Bag & favourites',
                      store.shoppingSyncing
                          ? 'Syncing...'
                          : store.shoppingPending
                          ? 'Changes saved on this phone, waiting to sync'
                          : 'Up to date',
                      error: store.shoppingError,
                      waiting: store.shoppingPending,
                    ),
                    const Divider(height: 1),
                    _status(
                      Icons.receipt_long_outlined,
                      'Orders',
                      unsaved > 0
                          ? '$unsaved ${unsaved == 1 ? 'order' : 'orders'} waiting to be saved'
                          : store.ordersLoading
                          ? 'Loading...'
                          : 'Up to date',
                      error: store.orderError,
                      waiting: unsaved > 0,
                    ),
                    const Divider(height: 1),
                    _status(
                      Icons.tune,
                      'Profile & settings',
                      'Profile on your account · settings on this phone',
                      error: store.settingsError,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const ReferencePanel(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, color: AndazColors.bronze),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'How offline mode works\nYour bag, favourites and new orders are saved on this phone first and sent to the store automatically when you are back online. The store re-checks prices and stock when they arrive.',
                        style: TextStyle(fontSize: 11, height: 1.8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
