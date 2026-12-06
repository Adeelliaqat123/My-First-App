import '../widgets/store_dialogs.dart';

import 'package:flutter/material.dart';

import '../data/demo_order.dart';
import '../data/demo_store.dart';
import '../widgets/brand_ui.dart';
import '../widgets/reference_ui.dart';
import '../widgets/shopping_ui.dart';
import '../widgets/order_ui.dart';
import 'order_tracking_screen.dart';
import 'shop_screen.dart';

class OrderConfirmationScreen extends StatelessWidget {
  const OrderConfirmationScreen({
    super.key,
    required this.store,
    required this.order,
  });
  final DemoStore store;
  final DemoOrder order;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: ShoppingBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 25),
          Center(
            child: Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                color: AndazColors.gold.withValues(alpha: .18),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_rounded,
                color: AndazColors.bronze,
                size: 46,
              ),
            ),
          ),
          const SizedBox(height: 26),
          const Center(child: EditorialHeading('Order Placed', size: 36)),
          const SizedBox(height: 12),
          const Text(
            'Thank you for choosing ANDAZ.\nYour order has been placed successfully.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AndazColors.muted,
              fontSize: 13,
              height: 1.8,
            ),
          ),
          const SizedBox(height: 30),
          OrderSyncNotice(store: store),
          ReferencePanel(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: _detail('Order ID', order.id)),
                    Expanded(
                      child: _detail('Items', '${order.itemCount} pieces'),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(child: _detail('Payment', order.paymentMethod)),
                    Expanded(child: _detail('Delivery', 'Not dispatched')),
                  ],
                ),
                const Divider(height: 32),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Total',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text(
                      formatPrice(order.total),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const ReferencePanel(
            child: Row(
              children: [
                Icon(Icons.qr_code_scanner, color: AndazColors.bronze),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Explore the QR authenticity service.\nLocal records do not verify a real garment.',
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.8,
                      color: AndazColors.muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),
          ElevatedButton(
            onPressed: () => openScreen(
              context,
              OrderTrackingScreen(order: order, store: store),
            ),
            child: const Text('Track order'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute<void>(builder: (_) => ShopScreen(store: store)),
            ),
            child: const Text('Continue shopping'),
          ),
          TextButton(
            onPressed: () => showOrderSummary(context, order),
            child: const Text('View order details'),
          ),
        ],
      ),
    ),
  );
  Widget _detail(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(fontSize: 10, color: AndazColors.muted),
      ),
      const SizedBox(height: 7),
      Text(
        value,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    ],
  );
}
