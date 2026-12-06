import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/demo_order.dart';

/// Stores customer orders in Cloud Firestore (`orders/{orderId}`).
///
/// Customers see only their own orders; admins see every order and may change
/// only the status. The same limits are enforced by `firestore.rules`.
abstract interface class OrderRepository {
  /// A short, human-readable order ID such as `AND-261207-K3QZ7M`.
  String newId();

  /// Live orders, oldest first.
  Stream<List<DemoOrder>> watch();
  Future<void> create(DemoOrder order);
  Future<void> updateStatus(String id, DemoOrderStatus status);
}

class FirestoreOrderRepository implements OrderRepository {
  FirestoreOrderRepository({required this.uid, required this.admin});
  final String uid;
  final bool admin;

  static const _alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static final _random = Random.secure();

  CollectionReference<Map<String, dynamic>> get _orders =>
      FirebaseFirestore.instance.collection('orders');

  @override
  String newId() {
    final now = DateTime.now();
    String two(int value) => value.toString().padLeft(2, '0');
    final date = '${two(now.year % 100)}${two(now.month)}${two(now.day)}';
    final suffix = List.generate(
      6,
      (_) => _alphabet[_random.nextInt(_alphabet.length)],
    ).join();
    return 'AND-$date-$suffix';
  }

  @override
  Stream<List<DemoOrder>> watch() {
    // Customers query by owner so the security rules can allow the list.
    final Query<Map<String, dynamic>> query = admin
        ? _orders
        : _orders.where('userId', isEqualTo: uid);
    return query.snapshots().map((snapshot) {
      final orders = <DemoOrder>[];
      for (final doc in snapshot.docs) {
        try {
          orders.add(orderFromMap(doc.id, doc.data()));
        } on FormatException {
          // Skip one malformed record instead of hiding every order.
        }
      }
      orders.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return orders;
    });
  }

  @override
  Future<void> create(DemoOrder order) =>
      _orders.doc(order.id).set(orderToMap(order, uid));

  @override
  Future<void> updateStatus(String id, DemoOrderStatus status) =>
      _orders.doc(id).update({
        'status': status.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
}

Map<String, dynamic> orderToMap(DemoOrder order, String uid) => {
  'userId': uid,
  'status': order.status.name,
  'createdAt': Timestamp.fromDate(order.createdAt),
  'shippingFee': order.shippingFee,
  'subtotal': order.subtotal,
  'total': order.total,
  'paymentMethod': order.paymentMethod,
  'delivery': {
    'name': order.delivery.name,
    'email': order.delivery.email,
    'phone': order.delivery.phone,
    'line': order.delivery.line,
    'city': order.delivery.city,
    'province': order.delivery.province,
    'postalCode': order.delivery.postalCode,
  },
  'items': order.items
      .map(
        (item) => {
          'productId': item.productId,
          'name': item.name,
          'image': item.image,
          'color': item.color,
          'size': item.size,
          'unitPrice': item.unitPrice,
          'quantity': item.quantity,
        },
      )
      .toList(),
};

DemoOrder orderFromMap(String id, Map<String, dynamic> data) {
  String text(Map<dynamic, dynamic> map, String key) {
    final value = map[key];
    if (value is! String) throw FormatException('Invalid order field $key');
    return value;
  }

  int number(Map<dynamic, dynamic> map, String key) {
    final value = map[key];
    if (value is! int || value < 0) {
      throw FormatException('Invalid order field $key');
    }
    return value;
  }

  final created = data['createdAt'];
  final delivery = data['delivery'];
  final items = data['items'];
  if (created is! Timestamp || delivery is! Map || items is! List) {
    throw const FormatException('Invalid order');
  }
  final status = DemoOrderStatus.values
      .where((s) => s.name == data['status'])
      .firstOrNull;
  if (status == null) throw const FormatException('Invalid order status');
  return DemoOrder(
    id: id,
    createdAt: created.toDate(),
    shippingFee: number(data, 'shippingFee'),
    status: status,
    delivery: DemoDeliveryAddress(
      name: text(delivery, 'name'),
      email: text(delivery, 'email'),
      phone: text(delivery, 'phone'),
      line: text(delivery, 'line'),
      city: text(delivery, 'city'),
      province: text(delivery, 'province'),
      postalCode: text(delivery, 'postalCode'),
    ),
    items: items.map((value) {
      if (value is! Map) throw const FormatException('Invalid order item');
      return DemoOrderItem.restore(
        productId: text(value, 'productId'),
        name: text(value, 'name'),
        image: text(value, 'image'),
        color: text(value, 'color'),
        size: text(value, 'size'),
        unitPrice: number(value, 'unitPrice'),
        quantity: number(value, 'quantity'),
      );
    }).toList(),
  );
}

String orderErrorMessage(Object error) =>
    error is FirebaseException && error.code == 'permission-denied'
    ? 'Order access was denied. Check your account permissions.'
    : 'Orders could not be updated. Check your connection and try again.';
