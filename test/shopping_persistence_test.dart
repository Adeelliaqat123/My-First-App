import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:andaz_store/services/shopping_repository.dart';
import 'package:andaz_store/services/shopping_state.dart';
import 'package:andaz_store/data/demo_store.dart';

class MemoryShoppingCache implements ShoppingCache {
  MemoryShoppingCache(this.storage, this.key);
  final Map<String, String> storage;
  final String key;
  bool failWrites = false;
  @override
  Future<String?> read() async => storage[key];
  @override
  Future<void> write(String value) async {
    if (failWrites) throw StateError('Disk full');
    storage[key] = value;
  }
}

class MemoryShoppingRepository implements ShoppingRepository {
  MemoryShoppingRepository(this.cacheKey);
  @override
  final String cacheKey;
  final cart = <String, SavedCartLine>{};
  final wishlist = <String>{};
  final cartEvents = StreamController<List<SavedCartLine>>.broadcast();
  final wishEvents = StreamController<Set<String>>.broadcast();
  bool offline = false;
  Completer<void>? gate;
  int writes = 0;
  @override
  Stream<List<SavedCartLine>> watchCart() async* {
    yield cart.values.toList();
    yield* cartEvents.stream;
  }

  @override
  Stream<Set<String>> watchWishlist() async* {
    yield Set.of(wishlist);
    yield* wishEvents.stream;
  }

  @override
  Future<void> apply(ShoppingChange change) async {
    writes++;
    if (offline) throw StateError('Offline');
    final waiting = gate;
    gate = null;
    if (waiting != null) await waiting.future;
    if (change.collection == 'cart') {
      cart.remove(change.id);
      if (change.data != null) {
        cart[change.id] = SavedCartLine.fromMap(change.data!);
      }
      cartEvents.add(cart.values.toList());
    } else {
      wishlist.remove(change.id);
      if (change.data != null) wishlist.add(change.id);
      wishEvents.add(Set.of(wishlist));
    }
  }

  Future<void> close() async {
    await cartEvents.close();
    await wishEvents.close();
  }
}

Future<void> settle() async {
  for (var i = 0; i < 12; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  test(
    'Variant IDs are stable, distinct and safe Firestore document paths',
    () {
      expect(
        const SavedCartLine('product', 'M', 1).documentId,
        const SavedCartLine('product', 'M', 9).documentId,
      );
      expect(
        const SavedCartLine('product', 'M', 1).documentId,
        isNot(const SavedCartLine('product', 'L', 1).documentId),
      );
      expect(
        const SavedCartLine('product/a', '6-7Y', 1).documentId,
        isNot(contains('/')),
      );
      expect(
        () => SavedCartLine.fromMap({
          'productId': 'id',
          'selectedSize': 'M',
          'quantity': 0,
        }),
        throwsFormatException,
      );
    },
  );
  test(
    'Cart variants and wishlist restore from the same account after restart',
    () async {
      final storage = <String, String>{};
      final repo = MemoryShoppingRepository('project/user-a');
      final cache = MemoryShoppingCache(storage, repo.cacheKey);
      final first = ShoppingState(repo, cache);
      await first.initialize();
      await settle();
      first.setCart(const SavedCartLine('ivory', 'M', 2));
      first.setFavourite('emerald', true);
      await settle();
      first.dispose();
      final restarted = ShoppingState(repo, cache);
      try {
        await restarted.initialize();
        await settle();
        expect(restarted.cart.single.quantity, 2);
        expect(restarted.cart.single.size, 'M');
        expect(restarted.wishlist, {'emerald'});
        expect(restarted.hasPendingChanges, false);
      } finally {
        restarted.dispose();
        await repo.close();
      }
    },
  );
  test('Offline outbox survives restart and is not erased by an empty server snapshot', () async {
    final storage = <String, String>{};
    final repo = MemoryShoppingRepository('project/user-a')..offline = true;
    final cache = MemoryShoppingCache(storage, repo.cacheKey);
    final first = ShoppingState(repo, cache);
    await first.initialize();
    await settle();
    first.setCart(const SavedCartLine('ivory', 'M', 2));
    first.setFavourite('rose', true);
    await settle();
    expect(first.hasPendingChanges, true);
    first.dispose();
    repo.offline = false;
    final restarted = ShoppingState(repo, cache);
    try {
      await restarted.initialize();
      await settle();
      expect(repo.cart.values.single.quantity, 2);
      expect(repo.wishlist, {'rose'});
      expect(restarted.cart.single.productId, 'ivory');
      expect((jsonDecode(storage[repo.cacheKey]!) as Map)['pending'], isEmpty);
    } finally {
      restarted.dispose();
      await repo.close();
    }
  });
  test(
    'Different account caches never restore the previous account shopping data',
    () async {
      final storage = <String, String>{};
      final a = MemoryShoppingRepository('project/user-a');
      final b = MemoryShoppingRepository('project/user-b');
      final first = ShoppingState(a, MemoryShoppingCache(storage, a.cacheKey));
      await first.initialize();
      await settle();
      first.setFavourite('ivory', true);
      await settle();
      first.dispose();
      final second = ShoppingState(b, MemoryShoppingCache(storage, b.cacheKey));
      try {
        await second.initialize();
        await settle();
        expect(second.wishlist, isEmpty);
        expect(second.cart, isEmpty);
        expect(b.writes, 0);
        expect(a.wishlist, {'ivory'});
      } finally {
        second.dispose();
        await a.close();
        await b.close();
      }
    },
  );
  test(
    'Rapid quantity changes keep the newest value despite an older server echo',
    () async {
      final repo = MemoryShoppingRepository('user');
      final cache = MemoryShoppingCache({}, 'user');
      final state = ShoppingState(repo, cache);
      try {
        await state.initialize();
        await settle();
        final gate = Completer<void>();
        repo.gate = gate;
        state.setCart(const SavedCartLine('ivory', 'M', 1));
        await settle();
        state.setCart(const SavedCartLine('ivory', 'M', 3));
        gate.complete();
        await settle();
        expect(state.cart.single.quantity, 3);
        expect(repo.cart.values.single.quantity, 3);
        expect(state.hasPendingChanges, false);
      } finally {
        state.dispose();
        await repo.close();
      }
    },
  );
  test(
    'Removing favorites and cart lines persists remotely and locally',
    () async {
      final repo = MemoryShoppingRepository('user');
      final cache = MemoryShoppingCache({}, 'user');
      final state = ShoppingState(repo, cache);
      try {
        await state.initialize();
        await settle();
        state.setCart(const SavedCartLine('ivory', 'M', 1));
        state.setFavourite('ivory', true);
        await settle();
        state.removeCart('ivory:M');
        state.setFavourite('ivory', false);
        await settle();
        expect(repo.cart, isEmpty);
        expect(repo.wishlist, isEmpty);
        expect(state.cart, isEmpty);
        expect(state.wishlist, isEmpty);
      } finally {
        state.dispose();
        await repo.close();
      }
    },
  );
  test(
    'Device write failure prevents a cloud request until the outbox is durable',
    () async {
      final repo = MemoryShoppingRepository('user');
      final cache = MemoryShoppingCache({}, 'user');
      final state = ShoppingState(repo, cache);
      try {
        await state.initialize();
        await settle();
        cache.failWrites = true;
        state.setFavourite('ivory', true);
        await settle();
        expect(repo.writes, 0);
        expect(state.hasPendingChanges, true);
        expect(state.error, contains('device'));
        cache.failWrites = false;
        state.retry();
        await settle();
        expect(repo.wishlist, {'ivory'});
        expect(state.hasPendingChanges, false);
      } finally {
        state.dispose();
        await repo.close();
      }
    },
  );
  test('Store restores current catalog prices and requires confirmation of stock adjustments', () async {
    final repo = MemoryShoppingRepository('user');
    final line = const SavedCartLine('ivory', 'M', 12);
    repo.cart[line.documentId] = line;
    final store = DemoStore(includeFixtures: true);
    try {
      await store.connectShopping(repo, cache: MemoryShoppingCache({}, 'user'));
      await settle();
      expect(store.cart.single.quantity, 8);
      expect(store.subtotal, 8 * 6450);
      expect(store.shoppingAdjustments, true);
      store.confirmCartUpdates();
      await settle();
      expect(store.shoppingAdjustments, false);
      expect(repo.cart.values.single.quantity, 8);
    } finally {
      store.dispose();
      await repo.close();
    }
  });
}
