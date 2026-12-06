import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'shopping_repository.dart';

/// Per-account optimistic state with a persisted, idempotent outbox.
class ShoppingState extends ChangeNotifier {
  ShoppingState(this.repository, this.cache);
  final ShoppingRepository repository;
  final ShoppingCache cache;
  final Map<String, SavedCartLine> _cart = {};
  final Set<String> _wishlist = {};
  final Map<String, ShoppingChange> _outbox = {};
  StreamSubscription<List<SavedCartLine>>? _cartSubscription;
  StreamSubscription<Set<String>>? _wishSubscription;
  Timer? _timer;
  Future<void> _localTail = Future<void>.value();
  bool ready = false, syncing = false, _disposed = false;
  bool cartSeen = false, wishlistSeen = false;
  int _revision = 0;
  String? _cartError, _wishError, _writeError, _deviceError;
  String? get error => _deviceError ?? _writeError ?? _cartError ?? _wishError;
  bool get hasPendingChanges => _outbox.isNotEmpty;
  List<SavedCartLine> get cart => List.unmodifiable(_cart.values);
  Set<String> get wishlist => Set.unmodifiable(_wishlist);

  Future<void> initialize() async {
    try {
      final text = await cache.read();
      if (text != null) {
        final data = jsonDecode(text) as Map;
        for (final item in data['cart'] as List) {
          final line = SavedCartLine.fromMap(
            Map<String, dynamic>.from(item as Map),
          );
          _cart[line.key] = line;
        }
        _wishlist.addAll((data['wishlist'] as List).cast<String>());
        for (final item in data['pending'] as List) {
          final change = ShoppingChange.fromMap(
            Map<String, dynamic>.from(item as Map),
          );
          _outbox[change.key] = change;
          if (change.revision > _revision) _revision = change.revision;
        }
      }
    } catch (_) {
      _deviceError = 'Saved items could not be loaded from this device. Checking your account.';
    }
    if (_disposed) return;
    ready = true;
    _subscribeCart();
    _subscribeWishlist();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => retry());
    notifyListeners();
    unawaited(flush());
  }

  void _subscribeCart() {
    _cartSubscription?.cancel();
    _cartSubscription = repository.watchCart().listen(
      (items) {
        if (_disposed) return;
        _cart
          ..clear()
          ..addEntries(items.map((line) => MapEntry(line.key, line)));
        for (final change in _outbox.values.where(
          (item) => item.collection == 'cart',
        )) {
          _cart.removeWhere((_, line) => line.documentId == change.id);
          if (change.data != null) {
            final line = SavedCartLine.fromMap(change.data!);
            _cart[line.key] = line;
          }
        }
        cartSeen = true;
        _cartError = null;
        _saveInBackground();
        notifyListeners();
      },
      onError: (Object error) {
        if (!_disposed) {
          _cartError = _message(error);
          notifyListeners();
        }
      },
    );
  }

  void _subscribeWishlist() {
    _wishSubscription?.cancel();
    _wishSubscription = repository.watchWishlist().listen(
      (items) {
        if (_disposed) return;
        _wishlist
          ..clear()
          ..addAll(items);
        for (final change in _outbox.values.where(
          (item) => item.collection == 'wishlist',
        )) {
          if (change.data == null) {
            _wishlist.remove(change.id);
          } else {
            _wishlist.add(change.id);
          }
        }
        wishlistSeen = true;
        _wishError = null;
        _saveInBackground();
        notifyListeners();
      },
      onError: (Object error) {
        if (!_disposed) {
          _wishError = _message(error);
          notifyListeners();
        }
      },
    );
  }

  String _message(Object error) =>
      error is FirebaseException && error.code == 'permission-denied'
      ? 'Your saved items cannot sync. Store access needs updating.'
      : 'Your items are waiting to sync. Check your connection; we will retry automatically.';

  Future<void> _persist() {
    final value = jsonEncode({
      'cart': _cart.values.map((line) => line.toMap()).toList(),
      'wishlist': _wishlist.toList(),
      'pending': _outbox.values.map((change) => change.toMap()).toList(),
    });
    final next = _localTail.then((_) => cache.write(value)).catchError((
      Object error,
      StackTrace stack,
    ) {
      if (!_disposed) {
        _deviceError = 'Changes could not be saved on this device. Keep the app open and retry.';
        notifyListeners();
      }
      Error.throwWithStackTrace(error, stack);
    });
    _localTail = next.catchError((Object error) {});
    return next;
  }

  void _saveInBackground() {
    unawaited(
      _persist()
          .then((_) {
            if (!_disposed && _deviceError != null) {
              _deviceError = null;
              notifyListeners();
            }
          })
          .catchError((Object error) {
            if (!_disposed) {
              _deviceError = 'Changes could not be saved on this device. Keep the app open and retry.';
              notifyListeners();
            }
          }),
    );
  }

  void _enqueue(String collection, String id, Map<String, dynamic>? data) {
    if (!ready || _disposed) return;
    final change = ShoppingChange(collection, id, data, ++_revision);
    _outbox[change.key] = change;
    notifyListeners();
    unawaited(flush());
  }

  void setCart(SavedCartLine line) {
    if (!ready || _disposed) return;
    _cart[line.key] = line;
    _enqueue('cart', line.documentId, line.toMap());
  }

  void removeCart(String key) {
    if (!ready || _disposed) return;
    final line = _cart.remove(key);
    if (line != null) _enqueue('cart', line.documentId, null);
  }

  void setFavourite(String id, bool selected) {
    if (!ready || _disposed) return;
    if (selected) {
      _wishlist.add(id);
    } else {
      _wishlist.remove(id);
    }
    _enqueue('wishlist', id, selected ? {'productId': id} : null);
  }

  void clearCart() {
    for (final key in _cart.keys.toList()) {
      removeCart(key);
    }
  }

  Future<void> flush() async {
    if (_disposed || !ready) return;
    if (syncing) {
      _saveInBackground();
      return;
    }
    syncing = true;
    notifyListeners();
    try {
      await _persist(); // Never send a write before the outbox is durable.
      _deviceError = null;
      final attempted = <String, int>{};
      String? failure;
      while (!_disposed) {
        final changes = _outbox.values
            .where((change) => attempted[change.key] != change.revision)
            .toList();
        if (changes.isEmpty) break;
        for (final change in changes) {
          if (_disposed) return;
          attempted[change.key] = change.revision;
          await _persist();
          try {
            await repository.apply(change);
            if (_disposed) return;
            if (_outbox[change.key]?.revision == change.revision) {
              _outbox.remove(change.key);
            }
            await _persist();
          } catch (error) {
            failure = _message(error);
          }
        }
      }
      _writeError = _outbox.isEmpty ? null : failure;
    } catch (error) {
      if (!_disposed) _writeError = _message(error);
    } finally {
      if (!_disposed) {
        syncing = false;
        notifyListeners();
      }
    }
  }

  void retry() {
    if (_disposed || !ready) return;
    if (_cartError != null) _subscribeCart();
    if (_wishError != null) _subscribeWishlist();
    if (hasPendingChanges || error != null) unawaited(flush());
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _cartSubscription?.cancel();
    _wishSubscription?.cancel();
    super.dispose();
  }
}
