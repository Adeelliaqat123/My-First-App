import '../services/shopping_repository.dart';
import '../services/shopping_state.dart';
import '../services/product_image_cleanup.dart';

import 'dart:async';

import '../services/product_repository.dart';
import '../services/order_repository.dart';
import '../services/product_photo_service.dart';
import '../services/profile_repository.dart';
import '../utils/qr_codes.dart';

import 'package:flutter/foundation.dart';

import 'demo_order.dart';
import 'demo_extras.dart';

String formatPrice(int value) =>
    'Rs ${value.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';

class DemoProduct {
  const DemoProduct(
    this.id,
    this.name,
    this.amount,
    this.category,
    this.image,
    this.tag,
    this.color,
    this.description, {
    this.stockQuantity = 8,
    this.customSizes,
  });
  final String id, name, category, image, tag, color, description;
  final int amount;
  String get price => formatPrice(amount);
  final int stockQuantity;
  final List<String>? customSizes;
  List<String> get sizes =>
      customSizes ??
      (category == 'Kids'
          ? ['4-5Y', '6-7Y', '8-9Y', '10-11Y']
          : ['XS', 'S', 'M', 'L', 'XL']);
  int get stock => stockQuantity;
}

const demoProducts = [
  DemoProduct(
    'ivory',
    'Ivory Chikankari Kurta',
    6450,
    'Women',
    'assets/images/ivory_campaign.png',
    'BESTSELLER',
    'Ivory',
    'Delicate chikankari-inspired embroidery meets a relaxed silhouette. An elegant choice for everyday gatherings, styled with matching trousers and a soft dupatta.',
  ),
  DemoProduct(
    'emerald',
    'Emerald Lawn 3-Piece',
    8900,
    'Women',
    'assets/images/emerald_campaign.png',
    'NEW',
    'Emerald',
    'A rich emerald three-piece look with subtle tonal embroidery. The coordinated kurta, trousers and dupatta bring effortless polish to your wardrobe.',
  ),
  DemoProduct(
    'rose',
    'Rose Embroidered 3-Piece',
    7950,
    'Women',
    'assets/images/women_rose.png',
    'NEW',
    'Dusty rose',
    'Soft rose tones and fine embroidered details for occasions big and small. A graceful three-piece ensemble with a flowing dupatta.',
  ),
  DemoProduct(
    'men-ivory',
    'Classic Ivory Kurta Pajama',
    5450,
    'Men',
    'assets/images/men_ivory.png',
    'ESSENTIAL',
    'Ivory',
    'A timeless ivory kurta pajama with a refined embroidered collar. Clean tailoring and a comfortable silhouette make this a wardrobe essential.',
  ),
  DemoProduct(
    'men-navy',
    'Navy Textured Shalwar Kameez',
    6950,
    'Men',
    'assets/images/men_navy.png',
    'NEW',
    'Navy',
    'A deep navy shalwar kameez with understated texture and a smart mandarin collar. Designed for a considered, everyday look.',
  ),
  DemoProduct(
    'boy-sage',
    'Boys Sage Kurta Set',
    3250,
    'Kids',
    'assets/images/kids_boy.png',
    'LITTLE EDIT',
    'Sage',
    'A fresh sage kurta set for little celebrations and family days. A relaxed shape leaves room for comfort and movement.',
  ),
  DemoProduct(
    'girl-blush',
    'Girls Blush Embroidered Set',
    3850,
    'Kids',
    'assets/images/kids_girl.png',
    'LITTLE EDIT',
    'Blush pink',
    'A playful blush-pink set with charming embroidered details. A coordinated kurta and trousers for your little one.',
  ),
];

class DemoCartItem {
  DemoCartItem(this.product, this.size, {this.quantity = 1});
  final DemoProduct product;
  final String size;
  int quantity;
  String get key => '${product.id}:$size';
  int get total => product.amount * quantity;
}

/// In-memory UI state only. No real account, order, payment or shipment is created.
class DemoStore extends ChangeNotifier {
  DemoStore({this.includeFixtures = false})
    : _catalog = includeFixtures ? List.of(demoProducts) : [],
      _notices = includeFixtures
          ? [
              DemoNotice(
                id: 'welcome',
                title: 'Welcome to your ANDAZ',
                body: 'Your sample inbox is ready. Explore the settings to make this preview yours.',
                type: DemoNoticeType.account,
              ),
              DemoNotice(
                id: 'collection',
                title: 'A fresh edit to explore',
                body: 'Discover the sample collection for women, men and little ones.',
                type: DemoNoticeType.collection,
              ),
            ]
          : [] {
    if (includeFixtures) {
      displayName = 'Sample Customer';
      email = 'sample@example.com';
    }
  }

  /// Explicit local frontend session, separate from a future connected store.
  factory DemoStore.frontend() => DemoStore(includeFixtures: true)
    .._notices.clear()
    ..displayName = ''
    ..email = '';
  final bool includeFixtures;
  bool isAdmin = false;
  ShoppingState? _shopping;
  bool shoppingAdjustments = false;
  bool get shoppingCatalogConfirmed =>
      !catalogLoading &&
      catalogError == null &&
      (productRepository is! CatalogFreshness ||
          (productRepository as CatalogFreshness).hasServerCatalog);
  bool get shoppingConnected => _shopping != null;
  bool get shoppingReady => _shopping?.ready ?? true;
  bool get shoppingPending => _shopping?.hasPendingChanges ?? false;
  bool get shoppingSyncing => _shopping?.syncing ?? false;
  bool get shoppingChecking =>
      _shopping != null && (!_shopping!.cartSeen || !_shopping!.wishlistSeen);
  String? get shoppingError => _shopping?.error;
  Future<void> connectShopping(
    ShoppingRepository repository, {
    ShoppingCache? cache,
  }) async {
    if (_shopping != null) return;
    final state = ShoppingState(
      repository,
      cache ?? PreferencesShoppingCache(repository.cacheKey),
    );
    _shopping = state;
    state.addListener(_restoreShopping);
    await state.initialize();
  }

  void retryShopping() => _shopping?.retry();
  void _restoreShopping() {
    final state = _shopping;
    if (_disposed || state == null || !state.ready) return;
    _favourites
      ..clear()
      ..addAll(state.wishlist);
    final available = {for (final product in products) product.id: product};
    _cart.clear();
    final used = <String, int>{};
    shoppingAdjustments = false;
    for (final line in state.cart) {
      final product = available[line.productId];
      if (product == null || !product.sizes.contains(line.size)) {
        shoppingAdjustments = true;
        continue;
      }
      final remaining = product.stock - (used[product.id] ?? 0);
      final quantity = line.quantity.clamp(0, remaining < 0 ? 0 : remaining);
      if (quantity != line.quantity) shoppingAdjustments = true;
      if (quantity > 0) {
        _cart.add(DemoCartItem(product, line.size, quantity: quantity));
        used[product.id] = (used[product.id] ?? 0) + quantity;
      }
    }
    notifyListeners();
  }

  void confirmCartUpdates() {
    final state = _shopping;
    if (state == null || !state.ready || !shoppingCatalogConfirmed) return;
    final desired = {
      for (final item in _cart)
        item.key: SavedCartLine(item.product.id, item.size, item.quantity),
    };
    for (final old in state.cart.toList()) {
      final next = desired[old.key];
      if (next == null) {
        state.removeCart(old.key);
      } else if (next.quantity != old.quantity) {
        state.setCart(next);
      }
    }
  }

  ProductRepository? productRepository;

  // Orders: Firestore-backed when connected, in-memory otherwise (tests/preview).
  OrderRepository? orderRepository;
  StreamSubscription<List<DemoOrder>>? _orderSubscription;
  bool ordersLoading = false;
  String? orderError;
  // Orders the database refused; kept visible so they can be retried.
  final Map<String, DemoOrder> _unsavedOrders = {};
  bool get hasUnsavedOrders => _unsavedOrders.isNotEmpty;
  int get unsavedOrderCount => _unsavedOrders.length;

  /// Replaces the in-memory order list with live orders from the repository.
  void connectOrders(OrderRepository repository) {
    orderRepository = repository;
    _orderSubscription?.cancel();
    ordersLoading = true;
    orderError = null;
    _orderSubscription = repository.watch().listen(
      (orders) {
        if (_disposed) return;
        final firstLoad = ordersLoading;
        final previous = {for (final o in _orders) o.id: o.status};
        final saved = {for (final o in orders) o.id};
        _unsavedOrders.removeWhere((id, _) => saved.contains(id));
        _orders
          ..clear()
          ..addAll(orders)
          ..addAll(_unsavedOrders.values)
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
        if (!firstLoad && !isAdmin) _noticeStatusChanges(orders, previous);
        ordersLoading = false;
        if (_unsavedOrders.isEmpty) orderError = null;
        notifyListeners();
      },
      onError: (Object error) {
        if (_disposed) return;
        ordersLoading = false;
        orderError = orderErrorMessage(error);
        notifyListeners();
      },
    );
  }

  // Profile: Firestore `users/{uid}` when connected.
  ProfileRepository? profileRepository;
  StreamSubscription<UserProfile?>? _profileSubscription;

  void connectProfile(ProfileRepository repository) {
    profileRepository = repository;
    _profileSubscription?.cancel();
    _profileSubscription = repository.watch().listen((profile) {
      if (_disposed || profile == null) return;
      if (profile.name.isNotEmpty) displayName = profile.name;
      if (profile.contactEmail.isNotEmpty) email = profile.contactEmail;
      phone = profile.phone;
      address = profile.address;
      profileImage = profile.photoUrl;
      notifyListeners();
    }, onError: (Object _) {});
  }

  /// Saves the profile (and an optional new photo) to the account.
  Future<ProfileSaveResult> saveProfile({
    required String name,
    required String contactEmail,
    required String contactPhone,
    required String deliveryAddress,
    ProductPhoto? newPhoto,
    bool removePhoto = false,
  }) async {
    final repository = profileRepository;
    String? photo = removePhoto ? null : profileImage;
    if (repository != null) {
      if (newPhoto != null) photo = await repository.uploadPhoto(newPhoto);
      final result = await repository.save(
        UserProfile(
          name: name,
          contactEmail: contactEmail,
          phone: contactPhone,
          address: deliveryAddress,
          photoUrl: photo,
        ),
      );
      if (_disposed) return result;
      updateProfile(
        name: name,
        contactEmail: contactEmail,
        contactPhone: contactPhone,
        deliveryAddress: deliveryAddress,
      );
      setProfileImage(photo);
      return result;
    }
    updateProfile(
      name: name,
      contactEmail: contactEmail,
      contactPhone: contactPhone,
      deliveryAddress: deliveryAddress,
    );
    setProfileImage(photo);
    return const ProfileSaveResult();
  }

  // Settings: saved on the device with shared_preferences when connected.
  SettingsStorage? settingsStorage;
  String? settingsError;

  Future<void> connectSettings(SettingsStorage storage) async {
    settingsStorage = storage;
    try {
      final saved = await storage.load();
      if (_disposed) return;
      bool flag(String key, bool fallback) =>
          saved[key] is bool ? saved[key] as bool : fallback;
      notificationsEnabled = flag('notifications', notificationsEnabled);
      orderUpdatesEnabled = flag('orderUpdates', orderUpdatesEnabled);
      offersEnabled = flag('offers', offersEnabled);
      settingsError = null;
    } catch (_) {
      settingsError = 'Saved settings could not be loaded on this device.';
    }
    if (!_disposed) notifyListeners();
  }

  void _persistSetting(String key, Object value) {
    final storage = settingsStorage;
    if (storage == null) return;
    unawaited(
      storage.write(key, value).then((_) {
        if (_disposed || settingsError == null) return;
        settingsError = null;
        notifyListeners();
      }).catchError((Object _) {
        if (_disposed) return;
        settingsError = 'Settings could not be saved on this device.';
        notifyListeners();
      }),
    );
  }

  void _reportOrderError(Object error) {
    if (_disposed) return;
    orderError = orderErrorMessage(error);
    notifyListeners();
  }

  void _saveOrder(OrderRepository repository, DemoOrder order) {
    // Firestore keeps the write on the device and sends it when online.
    unawaited(
      repository.create(order).catchError((Object error) {
        if (_disposed) return;
        _unsavedOrders[order.id] = order;
        if (!_orders.any((o) => o.id == order.id)) _orders.add(order);
        _reportOrderError(error);
      }),
    );
  }

  /// Reconnects to orders and resends any order the database refused.
  void retryOrders() {
    final repository = orderRepository;
    if (repository == null || _disposed) return;
    orderError = null;
    connectOrders(repository);
    for (final order in _unsavedOrders.values.toList()) {
      _saveOrder(repository, order);
    }
    notifyListeners();
  }

  /// Called for each order-status notice (used for phone notifications).
  void Function(DemoNotice notice)? onOrderUpdate;

  /// Called when a notification switch in Settings changes.
  void Function()? onNotificationPreferencesChanged;

  /// Customers get an in-app notice when the store changes an order status.
  void _noticeStatusChanges(
    List<DemoOrder> orders,
    Map<String, DemoOrderStatus> previous,
  ) {
    if (!orderUpdatesEnabled) return;
    for (final order in orders) {
      final before = previous[order.id];
      if (before == null || before == order.status) continue;
      final notice = DemoNotice(
        id: 'status-${order.id}-${order.status.name}',
        title: 'Order ${order.status.label.toLowerCase()}',
        body: '${order.id} is now ${order.status.label.toLowerCase()}.',
        type: DemoNoticeType.order,
        entityId: order.id,
      );
      _notices.insert(0, notice);
      if (notificationsEnabled) onOrderUpdate?.call(notice);
    }
  }
  StreamSubscription<List<CatalogRecord>>? _catalogSubscription;
  bool catalogLoading = false;
  String? catalogError;
  int pendingImageCleanup = 0;
  String? imageCleanupIssue;
  bool imageCleanupBusy = false;
  Timer? _automaticCleanupTimer;
  bool _automaticCleanupRequired = false;
  Future<void> refreshImageCleanup() async {
    final repository = productRepository;
    if (repository is! ProductCleanupRepository || !isAdmin) return;
    try {
      final count = await (repository as ProductCleanupRepository)
          .pendingImageCleanup();
      if (!_disposed) {
        pendingImageCleanup = count == 0 && _automaticCleanupRequired
            ? 1
            : count;
        imageCleanupIssue =
            (repository as ProductCleanupRepository).imageCleanupIssue;
        notifyListeners();
      }
    } catch (_) {
      /* Keep the previous count if local storage is unavailable. */
    }
  }

  Future<void> retryImageCleanup() async {
    final repository = productRepository;
    if (repository is! ProductCleanupRepository ||
        !isAdmin ||
        imageCleanupBusy) {
      return;
    }
    imageCleanupBusy = true;
    notifyListeners();
    try {
      final count = await (repository as ProductCleanupRepository)
          .retryImageCleanup();
      if (!_disposed) {
        _automaticCleanupRequired = count > 0;
        pendingImageCleanup = count;
        imageCleanupIssue =
            (repository as ProductCleanupRepository).imageCleanupIssue;
      }
    } catch (_) {
      if (!_disposed) {
        _automaticCleanupRequired = true;
        if (pendingImageCleanup == 0) pendingImageCleanup = 1;
        imageCleanupIssue = 'Image update is pending. It will retry automatically when connected.';
      }
    } finally {
      if (!_disposed) {
        imageCleanupBusy = false;
        notifyListeners();
      }
    }
  }

  bool _disposed = false;
  void connectCatalog(ProductRepository repository) {
    productRepository = repository;
    reloadCatalog();
    unawaited(refreshImageCleanup());
    _automaticCleanupTimer?.cancel();
    if (isAdmin && repository is ProductCleanupRepository) {
      unawaited(retryImageCleanup());
      _automaticCleanupTimer = Timer.periodic(const Duration(seconds: 20), (_) {
        if (!_disposed &&
            isAdmin &&
            (pendingImageCleanup > 0 || _automaticCleanupRequired)) {
          unawaited(retryImageCleanup());
        }
      });
    }
  }

  void reloadCatalog() {
    final repository = productRepository;
    if (repository == null) return;
    _catalogSubscription?.cancel();
    catalogLoading = true;
    catalogError = null;
    _catalogSubscription = repository
        .watch(admin: isAdmin)
        .listen(
          (records) {
            if (_disposed) return;
            final next = {for (final r in records) r.product.id: r};
            _cart.removeWhere((item) {
              final r = next[item.product.id];
              return r == null ||
                  !r.active ||
                  r.product.amount != item.product.amount ||
                  r.product.stock != item.product.stock ||
                  !r.product.sizes.contains(item.size);
            });
            _favourites.removeWhere(
              (id) => !next.containsKey(id) || !next[id]!.active,
            );
            _catalog
              ..clear()
              ..addAll(records.map((r) => r.product));
            hiddenPreviewProducts
              ..clear()
              ..addAll(
                records.where((r) => !r.active).map((r) => r.product.id),
              );
            catalogLoading = false;
            catalogError = null;
            if (_shopping != null) _restoreShopping();
            notifyListeners();
          },
          onError: (Object error) {
            if (_disposed) return;
            catalogLoading = false;
            catalogError = productErrorMessage(error);
            notifyListeners();
          },
        );
  }

  String newProductId() =>
      productRepository?.newId() ??
      'product-${DateTime.now().microsecondsSinceEpoch}';
  Future<void> saveProduct(
    DemoProduct product, {
    required bool create,
    bool hidden = false,
  }) async {
    final repository = productRepository;
    if (repository == null) {
      savePreviewProduct(product, hidden: hidden);
    } else {
      if (!isAdmin) throw StateError('Admin access required');
      try {
        await repository.save(
          CatalogRecord(product, active: !hidden),
          create: create,
        );
      } on ImageCleanupPending {
        _automaticCleanupRequired = true;
        pendingImageCleanup++;
        if (!_disposed) notifyListeners();
        rethrow;
      } finally {
        unawaited(refreshImageCleanup());
      }
    }
  }

  Future<void> deleteProduct(String id) async {
    final repository = productRepository;
    if (repository == null) {
      deletePreviewProduct(id);
    } else {
      if (!isAdmin) throw StateError('Admin access required');
      try {
        await repository.delete(id);
      } on ImageCleanupPending {
        _automaticCleanupRequired = true;
        pendingImageCleanup++;
        if (!_disposed) notifyListeners();
        rethrow;
      } finally {
        unawaited(refreshImageCleanup());
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _automaticCleanupTimer?.cancel();
    _shopping?.removeListener(_restoreShopping);
    _shopping?.dispose();
    _catalogSubscription?.cancel();
    _orderSubscription?.cancel();
    _profileSubscription?.cancel();
    super.dispose();
  }

  // Local UI previews only. These are not backend authorization or sync services.
  bool offlinePreview = false;
  String? profileImage;
  bool offersEnabled = true;
  int pendingPreviewChanges = 0;
  final Set<String> hiddenPreviewProducts = {};
  List<DemoProduct> get adminPreviewProducts => List.unmodifiable(_catalog);
  void setOfflinePreview(bool value) {
    offlinePreview = value;
    notifyListeners();
  }

  void queuePreviewChange() {
    pendingPreviewChanges++;
    notifyListeners();
  }

  void clearPreviewQueue() {
    pendingPreviewChanges = 0;
    notifyListeners();
  }

  void setProfileImage(String? asset) {
    profileImage = asset;
    notifyListeners();
  }

  void setOffers(bool value) {
    offersEnabled = value;
    _persistSetting('offers', value);
    onNotificationPreferencesChanged?.call();
    notifyListeners();
  }

  void savePreviewProduct(DemoProduct product, {bool hidden = false}) {
    if (product.name.trim().isEmpty ||
        product.amount <= 0 ||
        product.stock < 0 ||
        product.sizes.isEmpty) {
      throw ArgumentError('Invalid product');
    }
    final i = _catalog.indexWhere((p) => p.id == product.id);
    if (i < 0) {
      _catalog.add(product);
    } else {
      _catalog[i] = product;
    }
    if (hidden) {
      hiddenPreviewProducts.add(product.id);
    } else {
      hiddenPreviewProducts.remove(product.id);
    }
    // Editing removes stale quotes; historical order snapshots remain untouched.
    _cart.removeWhere((item) => item.product.id == product.id);
    notifyListeners();
  }

  void deletePreviewProduct(String id) {
    _catalog.removeWhere((p) => p.id == id);
    hiddenPreviewProducts.remove(id);
    _cart.removeWhere((i) => i.product.id == id);
    _favourites.remove(id);
    notifyListeners();
  }

  void updatePreviewOrderStatus(
    String id,
    DemoOrderStatus status, {
    bool notifyCustomer = false,
  }) {
    final index = _orders.indexWhere((o) => o.id == id);
    if (index < 0) return;
    final o = _orders[index];
    _orders[index] = DemoOrder(
      id: o.id,
      createdAt: o.createdAt,
      items: o.items,
      delivery: o.delivery,
      shippingFee: o.shippingFee,
      status: status,
    );
    final repository = orderRepository;
    if (repository != null) {
      unawaited(
        repository.updateStatus(o, status).catchError(_reportOrderError),
      );
    }
    if (notifyCustomer && notificationsEnabled && orderUpdatesEnabled) {
      _notices.insert(
        0,
        DemoNotice(
          id: 'status-$id-${DateTime.now().microsecondsSinceEpoch}',
          title: 'Order ${status.label.toLowerCase()}',
          body: '$id status has been updated.',
          type: DemoNoticeType.order,
          entityId: id,
        ),
      );
    }
    notifyListeners();
  }

  final List<String> _recentSearches = [];
  List<String> get recentSearches => List.unmodifiable(_recentSearches);
  void rememberSearch(String value) {
    final term = value.trim();
    if (term.isEmpty || term.length > 80) return;
    _recentSearches.removeWhere(
      (entry) => entry.toLowerCase() == term.toLowerCase(),
    );
    _recentSearches.insert(0, term);
    if (_recentSearches.length > 8) _recentSearches.removeLast();
    notifyListeners();
  }

  void removeSearch(String term) {
    _recentSearches.remove(term);
    notifyListeners();
  }

  void clearVerificationHistory() {
    _verifications.clear();
    notifyListeners();
  }

  final List<SavedDemoAddress> _addresses = [];
  int _nextAddress = 1;
  String? _defaultAddressId;
  bool orderUpdatesEnabled = true;
  final List<DemoNotice> _notices;
  final List<DemoVerification> _verifications = [];
  List<SavedDemoAddress> get savedAddresses => List.unmodifiable(_addresses);
  List<DemoNotice> get notices => List.unmodifiable(_notices);
  List<DemoVerification> get verificationHistory =>
      List.unmodifiable(_verifications.reversed);
  String? get defaultAddressId => _defaultAddressId;
  DemoDeliveryAddress? get defaultDelivery {
    for (final entry in _addresses) {
      if (entry.id == _defaultAddressId) return entry.delivery;
    }
    return null;
  }

  int get unreadNotices => _notices.where((notice) => !notice.isRead).length;
  final List<DemoOrder> _orders = [];
  List<DemoOrder> get orders => List.unmodifiable(_orders.reversed);
  DemoDeliveryAddress? lastDelivery;
  final Set<String> _favourites = {};
  final List<DemoCartItem> _cart = [];
  String displayName = '', email = '', phone = '', address = '';
  bool notificationsEnabled = true;
  final List<DemoProduct> _catalog;
  List<DemoProduct> get products => List.unmodifiable(
    _catalog.where((p) => !hiddenPreviewProducts.contains(p.id)),
  );
  List<DemoProduct> get favourites =>
      products.where((p) => _favourites.contains(p.id)).toList();
  List<DemoCartItem> get cart => List.unmodifiable(_cart);
  bool isFavourite(String id) => _favourites.contains(id);
  int get itemCount => _cart.fold(0, (sum, item) => sum + item.quantity);
  int get subtotal => _cart.fold(0, (sum, item) => sum + item.total);
  int get shipping => _cart.isEmpty || subtotal >= 10000 ? 0 : 250;
  int get total => subtotal + shipping;
  void toggleFavourite(String id) {
    if (!shoppingReady) return;
    if (!_favourites.add(id)) {
      _favourites.remove(id);
    }
    _shopping?.setFavourite(id, _favourites.contains(id));
    notifyListeners();
  }

  bool addToCart(DemoProduct product, String size, int quantity) {
    if (!shoppingReady) return false;
    final current = products.where((p) => p.id == product.id).firstOrNull;
    if (current == null) return false;
    product = current;
    if (!product.sizes.contains(size) ||
        quantity < 1 ||
        quantity > product.stock) {
      return false;
    }
    final index = _cart.indexWhere(
      (item) => item.product.id == product.id && item.size == size,
    );
    final count = _cart
        .where((item) => item.product.id == product.id)
        .fold(0, (sum, item) => sum + item.quantity);
    if (count + quantity > product.stock ||
        quantity + (index < 0 ? 0 : _cart[index].quantity) > 99) {
      return false;
    }
    if (index == -1) {
      _cart.add(DemoCartItem(product, size, quantity: quantity));
    } else {
      _cart[index].quantity += quantity;
    }
    final added = _cart.firstWhere(
      (item) => item.product.id == product.id && item.size == size,
    );
    _shopping?.setCart(SavedCartLine(product.id, size, added.quantity));
    notifyListeners();
    return true;
  }

  void changeQuantity(String key, int quantity) {
    final index = _cart.indexWhere((item) => item.key == key);
    if (index < 0) return;
    final item = _cart[index];
    final others = _cart
        .where(
          (other) => other.product.id == item.product.id && other.key != key,
        )
        .fold(0, (sum, other) => sum + other.quantity);
    if (!shoppingReady ||
        quantity < 1 ||
        quantity > 99 ||
        quantity + others > item.product.stock) {
      return;
    }
    item.quantity = quantity;
    _shopping?.setCart(SavedCartLine(item.product.id, item.size, quantity));
    notifyListeners();
  }

  bool canIncrease(DemoCartItem item) =>
      item.quantity < 99 &&
      _cart
              .where((other) => other.product.id == item.product.id)
              .fold(0, (sum, other) => sum + other.quantity) <
          item.product.stock;
  void removeFromCart(String key) {
    if (!shoppingReady) return;
    _shopping?.removeCart(key);
    _cart.removeWhere((item) => item.key == key);
    notifyListeners();
  }

  void updateProfile({
    required String name,
    required String contactEmail,
    required String contactPhone,
    required String deliveryAddress,
  }) {
    displayName = name;
    email = contactEmail;
    phone = contactPhone;
    address = deliveryAddress;
    notifyListeners();
  }

  DemoOrder createDemoOrder(
    DemoDeliveryAddress delivery, {
    bool express = false,
  }) {
    if (_cart.isEmpty) {
      throw StateError('Your bag is empty.');
    }
    if (!delivery.isValid) {
      throw ArgumentError('Check your delivery details.');
    }
    final order = DemoOrder(
      id:
          orderRepository?.newId() ??
          'AND-${(_orders.length + 1).toString().padLeft(4, '0')}',
      createdAt: DateTime.now(),
      items: _cart.map(DemoOrderItem.fromCart).toList(),
      delivery: delivery,
      shippingFee: shipping + (express ? 250 : 0),
    );
    _orders.add(order);
    final repository = orderRepository;
    if (repository != null) _saveOrder(repository, order);
    if (orderUpdatesEnabled) {
      _notices.insert(
        0,
        DemoNotice(
          id: 'notice-${order.id}',
          title: 'Order Placed',
          body:
              '${order.id} has been placed successfully. You can view its status in My Orders.',
          type: DemoNoticeType.order,
          entityId: order.id,
        ),
      );
    }
    lastDelivery = delivery;
    _cart.clear();
    _shopping?.clearCart();
    notifyListeners();
    return order;
  }

  void saveAddress(
    DemoDeliveryAddress delivery, {
    String? id,
    required String label,
    bool makeDefault = false,
  }) {
    if (!delivery.isValid) {
      throw ArgumentError('Check the address details.');
    }
    final index = id == null
        ? -1
        : _addresses.indexWhere((entry) => entry.id == id);
    if (id != null && index < 0) {
      throw ArgumentError('Address no longer exists.');
    }
    final entry = SavedDemoAddress(
      id: id ?? 'address-${_nextAddress++}',
      label: label,
      delivery: delivery,
    );
    if (index < 0) {
      _addresses.add(entry);
    } else {
      _addresses[index] = entry;
    }
    if (makeDefault || _defaultAddressId == null) _defaultAddressId = entry.id;
    notifyListeners();
  }

  void setDefaultAddress(String id) {
    if (!_addresses.any((entry) => entry.id == id)) return;
    _defaultAddressId = id;
    notifyListeners();
  }

  void deleteAddress(String id) {
    _addresses.removeWhere((entry) => entry.id == id);
    if (_defaultAddressId == id) {
      _defaultAddressId = _addresses.isEmpty ? null : _addresses.first.id;
    }
    notifyListeners();
  }

  void markNoticeRead(String id) {
    for (final notice in _notices) {
      if (notice.id == id) notice.isRead = true;
    }
    notifyListeners();
  }

  void markAllNoticesRead() {
    for (final notice in _notices) {
      notice.isRead = true;
    }
    notifyListeners();
  }

  void setOrderUpdates(bool enabled) {
    orderUpdatesEnabled = enabled;
    _persistSetting('orderUpdates', enabled);
    notifyListeners();
  }

  DemoVerification previewVerification(String input) {
    final code = input.trim().toUpperCase();
    final result = !includeFixtures
        ? _verifyCatalogTag(input)
        : switch (code) {
            'ANDAZ-VERIFY-IVORY' => DemoVerification(
              code: code,
              status: DemoVerificationStatus.sampleMatch,
              productId: 'ivory',
            ),
            'ANDAZ-VERIFY-REVOKED' => DemoVerification(
              code: code,
              status: DemoVerificationStatus.revoked,
              productId: 'emerald',
            ),
            'ANDAZ-VERIFY-UNAVAILABLE' => DemoVerification(
              code: code,
              status: DemoVerificationStatus.unavailable,
            ),
            _ => DemoVerification(
              code: code.length > 90 ? '${code.substring(0, 90)}...' : code,
              status: DemoVerificationStatus.invalid,
            ),
          };
    _verifications.add(result);
    if (_verifications.length > 20) _verifications.removeAt(0);
    notifyListeners();
    return result;
  }

  /// Checks a scanned ANDAZ tag against the live product catalog.
  DemoVerification _verifyCatalogTag(String input) {
    final raw = input.trim();
    final shown = raw.length > 90 ? '${raw.substring(0, 90)}...' : raw;
    final productId = productIdFromQr(raw);
    if (productId == null) {
      return DemoVerification(
        code: shown,
        status: DemoVerificationStatus.invalid,
      );
    }
    if (productRepository == null || catalogLoading || catalogError != null) {
      return DemoVerification(
        code: shown,
        status: DemoVerificationStatus.unavailable,
      );
    }
    final listed = _catalog.any((p) => p.id == productId);
    return DemoVerification(
      code: shown,
      status: !listed
          ? DemoVerificationStatus.invalid
          : hiddenPreviewProducts.contains(productId)
          ? DemoVerificationStatus.revoked
          : DemoVerificationStatus.verified,
      productId: listed ? productId : null,
    );
  }

  void setNotifications(bool enabled) {
    notificationsEnabled = enabled;
    _persistSetting('notifications', enabled);
    onNotificationPreferencesChanged?.call();
    notifyListeners();
  }
}
