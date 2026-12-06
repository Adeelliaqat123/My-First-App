import 'demo_store.dart';

enum DemoOrderStatus {
  pending('Pending'),
  confirmed('Confirmed'),
  shipped('Shipped'),
  delivered('Delivered'),
  cancelled('Cancelled');

  const DemoOrderStatus(this.label);
  final String label;
}

class DemoDeliveryAddress {
  const DemoDeliveryAddress({
    required this.name,
    required this.email,
    required this.phone,
    required this.line,
    required this.city,
    required this.province,
    this.postalCode = '',
  });
  final String name, email, phone, line, city, province, postalCode;
  String get formatted => [
    line,
    '$city, $province',
    if (postalCode.isNotEmpty) postalCode,
  ].join('\n');
  bool get isValid =>
      name.trim().isNotEmpty &&
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email.trim()) &&
      RegExp(r'^(?:\+92|0)3\d{9}$')
          .hasMatch(phone.replaceAll(RegExp(r'[\s()-]'), '')) &&
      line.trim().length >= 5 &&
      city.trim().isNotEmpty &&
      province.trim().isNotEmpty;
}

/// Immutable snapshots keep a demo order independent of later bag changes.
class DemoOrderItem {
  /// Rebuilds a saved order line from the database.
  const DemoOrderItem.restore({
    required this.productId,
    required this.name,
    required this.image,
    required this.color,
    required this.size,
    required this.unitPrice,
    required this.quantity,
  });
  DemoOrderItem.fromCart(DemoCartItem item)
    : productId = item.product.id,
      name = item.product.name,
      image = item.product.image,
      color = item.product.color,
      size = item.size,
      unitPrice = item.product.amount,
      quantity = item.quantity;
  final String productId, name, image, color, size;
  final int unitPrice, quantity;
  int get total => unitPrice * quantity;
}

class DemoOrder {
  DemoOrder({
    required this.id,
    required this.createdAt,
    required List<DemoOrderItem> items,
    required this.delivery,
    required this.shippingFee,
    this.status = DemoOrderStatus.pending,
  }) : items = List.unmodifiable(items);
  final String id;
  final DateTime createdAt;
  final List<DemoOrderItem> items;
  final DemoDeliveryAddress delivery;
  final int shippingFee;
  final DemoOrderStatus status;
  int get subtotal => items.fold(0, (sum, item) => sum + item.total);
  int get total => subtotal + shippingFee;
  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);
  String get paymentMethod => 'Cash on Delivery';
}

String orderDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}
