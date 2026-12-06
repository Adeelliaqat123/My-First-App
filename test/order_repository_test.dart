import 'dart:async';

import 'package:andaz_store/data/demo_order.dart';
import 'package:andaz_store/data/demo_store.dart';
import 'package:andaz_store/services/order_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class MemoryOrders implements OrderRepository {
  final changes = StreamController<List<DemoOrder>>.broadcast();
  final created = <DemoOrder>[];
  final statusUpdates = <String, DemoOrderStatus>{};
  bool failWrites = false;
  @override
  String newId() => 'AND-261207-TEST01';
  @override
  Stream<List<DemoOrder>> watch() => changes.stream;
  @override
  Future<void> create(DemoOrder order) async {
    if (failWrites) throw StateError('Denied');
    created.add(order);
  }

  @override
  Future<void> updateStatus(String id, DemoOrderStatus status) async {
    if (failWrites) throw StateError('Denied');
    statusUpdates[id] = status;
  }
}

const _delivery = DemoDeliveryAddress(
  name: 'Ayesha Khan',
  email: 'ayesha@example.com',
  phone: '03001234567',
  line: '12 Main Boulevard, Gulberg',
  city: 'Lahore',
  province: 'Punjab',
  postalCode: '54000',
);

void main() {
  test('Order schema round trips through the Firestore map', () {
    final store = DemoStore(includeFixtures: true);
    addTearDown(store.dispose);
    store.addToCart(store.products.first, store.products.first.sizes.first, 2);
    final order = store.createDemoOrder(_delivery, express: true);
    final map = orderToMap(order, 'customer-1');
    expect(map['userId'], 'customer-1');
    expect(map['status'], 'pending');
    expect(map['total'], order.total);
    final parsed = orderFromMap(order.id, map);
    expect(parsed.id, order.id);
    expect(parsed.total, order.total);
    expect(parsed.itemCount, 2);
    expect(parsed.delivery.city, 'Lahore');
    expect(parsed.status, DemoOrderStatus.pending);
  });

  test('Malformed order records are rejected', () {
    expect(
      () => orderFromMap('x', {'status': 'pending'}),
      throwsFormatException,
    );
  });

  test('Generated order IDs match the security-rule pattern', () {
    final id = FirestoreOrderRepository(uid: 'u', admin: false).newId();
    expect(RegExp(r'^AND-[0-9]{6}-[A-Z0-9]{6}$').hasMatch(id), isTrue);
  });

  test('Connected store writes orders and follows live updates', () async {
    final store = DemoStore(includeFixtures: true);
    final repo = MemoryOrders();
    addTearDown(() {
      store.dispose();
      repo.changes.close();
    });
    store.connectOrders(repo);
    store.addToCart(store.products.first, store.products.first.sizes.first, 1);
    final order = store.createDemoOrder(_delivery);
    await Future<void>.delayed(Duration.zero);
    expect(order.id, 'AND-261207-TEST01');
    expect(repo.created.single.id, order.id);
    expect(store.cart, isEmpty);

    store.updatePreviewOrderStatus(order.id, DemoOrderStatus.shipped);
    await Future<void>.delayed(Duration.zero);
    expect(repo.statusUpdates[order.id], DemoOrderStatus.shipped);

    // The database is the source of truth once its snapshot arrives.
    repo.changes.add([]);
    await Future<void>.delayed(Duration.zero);
    expect(store.orders, isEmpty);
    expect(store.ordersLoading, isFalse);
  });

  test('A rejected order write is reported to the store', () async {
    final store = DemoStore(includeFixtures: true);
    final repo = MemoryOrders()..failWrites = true;
    addTearDown(() {
      store.dispose();
      repo.changes.close();
    });
    store.connectOrders(repo);
    store.addToCart(store.products.first, store.products.first.sizes.first, 1);
    store.createDemoOrder(_delivery);
    await Future<void>.delayed(Duration.zero);
    expect(store.orderError, isNotNull);
  });
}
