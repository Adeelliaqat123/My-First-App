import '../widgets/store_dialogs.dart';

import 'package:flutter/material.dart';

import '../data/demo_order.dart';
import '../data/demo_store.dart';
import '../widgets/brand_ui.dart';
import '../widgets/reference_ui.dart';
import '../widgets/shopping_ui.dart';
import 'qr_scanner_screen.dart';

class OrderTrackingScreen extends StatelessWidget {
  const OrderTrackingScreen({super.key, required this.order, this.store});
  final DemoOrder order;
  final DemoStore? store;
  @override
  Widget build(BuildContext context) {
    final current =
        store?.orders.where((o) => o.id == order.id).firstOrNull ?? order;
    final stage = switch (current.status) {
      DemoOrderStatus.pending => 0,
      DemoOrderStatus.confirmed => 1,
      DemoOrderStatus.shipped => 2,
      DemoOrderStatus.delivered => 4,
      DemoOrderStatus.cancelled => -1,
    };
    return Scaffold(
      appBar: referenceAppBar('Order tracking'),
      bottomNavigationBar: ReferenceFooter(
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: store == null
                    ? () => previewMessage(
                        context,
                        'This is a local tracking local view. No courier is connected.',
                      )
                    : () => showStoreInfo(
                        context,
                        'Order help',
                        'This is a local order local view. No courier or support channel is connected.',
                      ),
                child: const Text('Need help?', style: TextStyle(fontSize: 11)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: store == null
                    ? null
                    : () => openScreen(context, QrScannerScreen(store: store!)),
                child: const Text(
                  'Verify on arrival',
                  style: TextStyle(fontSize: 11),
                ),
              ),
            ),
          ],
        ),
      ),
      body: ShoppingBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AndazColors.ink,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.local_shipping_outlined,
                    color: AndazColors.gold,
                    size: 34,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'ORDER STATUS',
                          style: TextStyle(
                            color: AndazColors.gold,
                            fontSize: 9,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          current.status.label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontFamily: 'Cormorant',
                            fontSize: 28,
                          ),
                        ),
                        Text(
                          current.id,
                          style: const TextStyle(
                            color: AndazColors.cream,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            if (stage < 0)
              const ReferencePanel(child: Text('This order was cancelled.'))
            else
              ...List.generate(
                5,
                (i) => IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: 40,
                        child: Column(
                          children: [
                            Icon(
                              i <= stage
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
                              color: i <= stage
                                  ? AndazColors.bronze
                                  : AndazColors.muted,
                              size: 24,
                            ),
                            if (i < 4)
                              Expanded(
                                child: Container(
                                  width: 1,
                                  color: AndazColors.line,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(10, 0, 0, 28),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                [
                                  'Order placed',
                                  'Confirmed',
                                  'Shipped',
                                  'Out for delivery',
                                  'Delivered',
                                ][i],
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: i == stage
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                i == 0
                                    ? '${orderDate(current.createdAt)} · Saved in this session'
                                    : i <= stage
                                    ? 'Updated in administration · No live courier'
                                    : 'Awaiting local update',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AndazColors.muted,
                                  height: 1.7,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const ReferenceLabel('Delivery address'),
            ReferencePanel(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.location_on_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${current.delivery.name}\n${current.delivery.formatted}\n${current.delivery.phone}',
                      style: const TextStyle(fontSize: 12, height: 1.8),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Illustrative timeline · No courier or real shipment is connected.',
              style: TextStyle(color: AndazColors.muted, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }
}
