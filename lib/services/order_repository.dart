import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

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

  /// Saves the order and reserves its stock in one atomic write.
  Future<void> create(DemoOrder order);

  /// Changes the status; cancelling returns the items to stock.
  Future<void> updateStatus(DemoOrder order, DemoOrderStatus status);
}

/// Total quantity per product, so each product is updated once per write.
Map<String, int> orderQuantities(DemoOrder order) {
  final totals = <String, int>{};
  for (final item in order.items) {
    totals[item.productId] = (totals[item.productId] ?? 0) + item.quantity;
  }
  return totals;
}

class FirestoreOrderRepository implements OrderRepository {
  FirestoreOrderRepository({required this.uid, required this.admin});
  final String uid;
  final bool admin;

  static const _alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static final _random = Random.secure();

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _orders =>
      _db.collection('orders');
  CollectionReference<Map<String, dynamic>> get _products =>
      _db.collection('products');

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
  Future<void> create(DemoOrder order) {
    // A batch (not a transaction) still works offline and syncs later.
    // The rules accept the stock change only together with this new order.
    final batch = _db.batch()
      ..set(_orders.doc(order.id), orderToMap(order, uid));
    orderQuantities(order).forEach((productId, quantity) {
      batch.update(_products.doc(productId), {
        'stockQuantity': FieldValue.increment(-quantity),
        'lastOrderId': order.id,
      });
    });
    return batch.commit().catchError((Object error, StackTrace stack) {
      debugPrint('Order ${order.id} was not saved: $error');
      Error.throwWithStackTrace(error, stack);
    });
  }

  @override
  Future<void> updateStatus(DemoOrder order, DemoOrderStatus status) async {
    final batch = _db.batch()
      ..update(_orders.doc(order.id), {
        'status': status.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    final wasCancelled = order.status == DemoOrderStatus.cancelled;
    final nowCancelled = status == DemoOrderStatus.cancelled;
    if (wasCancelled != nowCancelled) {
      for (final entry in orderQuantities(order).entries) {
        final product = await _products.doc(entry.key).get();
        if (!product.exists) continue; // Deleted products are not restocked.
        final stock = product.data()?['stockQuantity'];
        if (!nowCancelled && (stock is! int || stock < entry.value)) {
          throw const OrderStockException();
        }
        batch.update(product.reference, {
          'stockQuantity': FieldValue.increment(
            nowCancelled ? entry.value : -entry.value,
          ),
        });
      }
    }
    await batch.commit();
  }
}

/// Reopening a cancelled order needs its items back in stock.
class OrderStockException implements Exception {
  const OrderStockException();
}

Map<String, dynamic> orderToMap(DemoOrder order, String uid) => {
  'userId': uid,
  'status': order.status.name,
  'createdAt': Timestamp.fromDate(order.createdAt),
  'shippingFee': order.shippingFee,
  'subtotal': order.subtotal,
  'total': order.total,
  'paymentMethod': order.paymentMethod,
  // Per product: the stock it takes and the price paid. The security rules
  // compare these with the catalog when stock is reserved.
  'reservations': {
    for (final entry in orderQuantities(order).entries)
      entry.key: {
        'quantity': entry.value,
        'unitPrice': order.items
            .firstWhere((item) => item.productId == entry.key)
            .unitPrice,
      },
  },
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

String orderErrorMessage(Object error) {
  if (error is OrderStockException) {
    return 'There is not enough stock to reopen this order.';
  }
  if (error is FirebaseException && error.code == 'permission-denied') {
    return 'An order could not be saved to the store. An item may be out of stock, or the store database rules need updating.';
  }
  if (error is FirebaseException && error.code == 'not-found') {
    return 'An item in this order is no longer in the catalog.';
  }
  return 'Orders could not be updated. Check your connection and try again.';
}
