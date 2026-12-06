import 'dart:async';

import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../data/demo_store.dart';
import 'admin_dashboard_screen.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'notifications_screen.dart';
import 'order_tracking_screen.dart';

/// A routing boundary, not an additional designed screen.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  AuthService? _service;
  Stream<AuthIdentity?>? _changes;
  bool _hadUser = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final service = AuthScope.of(context);
    if (service != _service) {
      _service = service;
      _changes = service.changes;
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<AuthIdentity?>(
    stream: _changes,
    initialData: _service!.currentUser,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Unable to check your sign-in status.'),
                  TextButton(
                    onPressed: () =>
                        setState(() => _changes = _service!.changes),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      final user = snapshot.data;
      if (user == null) {
        if (_hadUser) {
          _hadUser = false;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              Navigator.popUntil(
                context,
                (r) => r.settings.name == '/home' || r.isFirst,
              );
            }
          });
        }
        return const LoginScreen();
      }
      _hadUser = true;
      return _AccountAccess(
        key: ValueKey(user.uid),
        user: user,
        service: _service!,
      );
    },
  );
}

void openAuthenticatedApp(BuildContext context) => Navigator.pushAndRemoveUntil(
  context,
  MaterialPageRoute<void>(
    settings: const RouteSettings(name: '/home'),
    builder: (_) => const AuthGate(),
  ),
  (r) => false,
);

/// Owns the admin session and watches server-controlled access changes.
class _AccountAccess extends StatefulWidget {
  const _AccountAccess({super.key, required this.user, required this.service});
  final AuthIdentity user;
  final AuthService service;
  @override
  State<_AccountAccess> createState() => _AccountAccessState();
}

class _AccountAccessState extends State<_AccountAccess> {
  late Stream<bool> _access = widget.service.adminAccess(widget.user.uid);
  late final DemoStore _store = DemoStore()
    ..displayName = widget.user.name
    ..email = widget.user.email;
  bool _wasAdmin = false;
  bool? _catalogAdmin;
  StreamSubscription<String?>? _notificationTaps;
  @override
  void dispose() {
    _notificationTaps?.cancel();
    _store.dispose();
    super.dispose();
  }

  void _applyNotificationPreferences() => unawaited(
    NotificationService.instance.applyPreferences(
      uid: widget.user.uid,
      pushEnabled: _store.notificationsEnabled,
      offersEnabled: _store.offersEnabled,
    ),
  );

  /// Phone notifications: order updates, preferences and tap handling.
  void _connectNotifications() {
    _store.onOrderUpdate = (notice) => unawaited(
      NotificationService.instance.show(
        title: notice.title,
        body: notice.body,
        payload: notice.entityId,
      ),
    );
    _store.onNotificationPreferencesChanged = _applyNotificationPreferences;
    _notificationTaps ??= NotificationService.instance.taps.listen(
      _openNotification,
    );
    final pending = NotificationService.instance.takePendingTap();
    if (pending != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _openNotification(pending),
      );
    }
  }

  /// A tapped notification opens its order, or the inbox otherwise.
  void _openNotification(String? orderId) {
    if (!mounted) return;
    final order = _store.orders.where((o) => o.id == orderId).firstOrNull;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => order == null
            ? NotificationsScreen(store: _store)
            : OrderTrackingScreen(order: order, store: _store),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<bool>(
    stream: _access,
    builder: (context, snapshot) {
      final allowed = snapshot.data == true && !snapshot.hasError;
      if (_wasAdmin && !allowed) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            Navigator.of(context)
                .popUntil((r) => r.settings.name == '/home' || r.isFirst);
          }
        });
      }
      _wasAdmin = allowed;
      _store.isAdmin = allowed;
      if (snapshot.hasError) {
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Unable to check account access.'),
                  TextButton(
                    onPressed: () => setState(() {
                      _access = widget.service.adminAccess(widget.user.uid);
                    }),
                    child: const Text('Retry'),
                  ),
                  TextButton(
                    onPressed: () async {
                      try {
                        await widget.service.signOut();
                      } catch (_) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Unable to log out. Please try again.',
                              ),
                            ),
                          );
                        }
                      }
                    },
                    child: const Text('Logout'),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      if (!snapshot.hasData) {
        return const Scaffold(
          body: SafeArea(child: Center(child: CircularProgressIndicator())),
        );
      }
      if (_catalogAdmin != allowed) {
        _catalogAdmin = allowed;
        final repository = widget.service.productRepository;
        if (repository != null) _store.connectCatalog(repository);
        final shopping = widget.service.shoppingRepository(widget.user.uid);
        if (shopping != null) unawaited(_store.connectShopping(shopping));
        final orders = widget.service.orderRepository(
          widget.user.uid,
          admin: allowed,
        );
        if (orders != null) _store.connectOrders(orders);
        final profile = widget.service.profileRepository(widget.user.uid);
        if (profile != null) _store.connectProfile(profile);
        final settings = widget.service.settingsStorage;
        if (settings != null) {
          _connectNotifications();
          unawaited(
            _store
                .connectSettings(settings)
                .then((_) => _applyNotificationPreferences()),
          );
        }
      }
      if (allowed) return AdminDashboardScreen(store: _store);
      return HomeScreen(
        store: widget.service.productRepository == null ? null : _store,
        displayName: widget.user.name.isEmpty
            ? widget.user.email.split('@').first
            : widget.user.name,
        email: widget.user.email,
      );
    },
  );
}
