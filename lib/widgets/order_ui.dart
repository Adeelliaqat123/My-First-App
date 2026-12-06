import 'package:flutter/material.dart';

import '../data/demo_order.dart';
import '../data/demo_store.dart';
import 'brand_ui.dart';

/// Retained for source compatibility; order screens no longer show a test notice.
class DemoOrderNotice extends StatelessWidget {
  const DemoOrderNotice({super.key});
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class OrderSection extends StatelessWidget {
  const OrderSection({super.key, required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: context.andazSurface,
      borderRadius: BorderRadius.circular(22),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EditorialHeading(title, size: 28),
        const SizedBox(height: 18),
        child,
      ],
    ),
  );
}

class OrderStatusBadge extends StatelessWidget {
  const OrderStatusBadge({super.key, required this.status});
  final DemoOrderStatus status;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
    decoration: BoxDecoration(
      color: status == DemoOrderStatus.cancelled
          ? const Color(0xFFF5E4E1)
          : const Color(0xFFF0E8D8),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      status.label,
      style: const TextStyle(
        fontSize: 10,
        color: AndazColors.bronze,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class OrderTotals extends StatelessWidget {
  const OrderTotals({
    super.key,
    required this.subtotal,
    required this.shipping,
  });
  final int subtotal, shipping;
  Widget _row(
    BuildContext context,
    String label,
    String value, {
    bool strong = false,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: strong ? 15 : 12,
              fontWeight: strong ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: strong ? 17 : 12,
              color: strong ? AndazColors.bronze : context.andazInk,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => Column(
    children: [
      _row(context, 'Subtotal', formatPrice(subtotal)),
      _row(
        context,
        'Delivery',
        shipping == 0 ? 'Complimentary' : formatPrice(shipping),
      ),
      const Padding(
        padding: EdgeInsets.symmetric(vertical: 9),
        child: Divider(color: AndazColors.line),
      ),
      _row(context, 'Total', formatPrice(subtotal + shipping), strong: true),
    ],
  );
}

class OrderItemRow extends StatelessWidget {
  const OrderItemRow({super.key, required this.item});
  final DemoOrderItem item;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 15),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 64,
          height: 83,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: FashionImage(item.image),
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${item.color} / ${item.size} / Qty ${item.quantity}',
                style: const TextStyle(
                  color: AndazColors.muted,
                  fontSize: 10,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                formatPrice(item.total),
                style: const TextStyle(
                  color: AndazColors.bronze,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Explains when orders could not be saved to or loaded from the store,
/// with a retry. Hidden while everything is in sync.
class OrderSyncNotice extends StatelessWidget {
  const OrderSyncNotice({super.key, required this.store});
  final DemoStore store;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final error = store.orderError;
      if (error == null) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Semantics(
          liveRegion: true,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
            decoration: BoxDecoration(
              color: AndazColors.gold.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AndazColors.gold),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.cloud_off_outlined,
                  size: 18,
                  color: AndazColors.bronze,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    error,
                    style: const TextStyle(fontSize: 11, height: 1.5),
                  ),
                ),
                TextButton(
                  onPressed: store.retryOrders,
                  child: const Text('Retry', style: TextStyle(fontSize: 11)),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
