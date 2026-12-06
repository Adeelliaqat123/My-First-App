import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../firebase_options.dart';

/// Runs in a separate isolate when a push arrives while the app is closed.
/// Messages with a `notification` block are shown by Android automatically.
@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

/// Push notifications (Firebase Cloud Messaging) and local notifications.
///
/// * Offers: the app subscribes to the FCM topic `offers`; send campaigns
///   from Firebase Console > Messaging with topic "offers".
/// * Order updates: when the store changes an order status, the customer's
///   app shows a local notification.
/// * Taps open the related order (payload = order ID).
class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  static const channelId = 'andaz_updates';
  static const offersTopic = 'offers';

  final _local = FlutterLocalNotificationsPlugin();
  final _taps = StreamController<String?>.broadcast();
  bool _ready = false;
  String? _pendingTap;

  /// Payloads of tapped notifications (an order ID, or null for offers).
  Stream<String?> get taps => _taps.stream;

  /// A tap that launched the app before anyone listened; read once.
  String? takePendingTap() {
    final tap = _pendingTap;
    _pendingTap = null;
    return tap;
  }

  bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> initialize() async {
    if (_ready || !_supported) return;
    try {
      FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);
      await _local.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (response) =>
            _taps.add(response.payload),
      );
      await _local
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(
            const AndroidNotificationChannel(
              channelId,
              'Orders and offers',
              description: 'Order status updates and ANDAZ offers',
              importance: Importance.high,
            ),
          );
      // App opened by tapping a local notification.
      final launch = await _local.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        _pendingTap = launch?.notificationResponse?.payload;
      }
      // Pushes received while the app is open are shown locally.
      FirebaseMessaging.onMessage.listen((message) {
        final note = message.notification;
        if (note == null) return;
        unawaited(
          show(
            title: note.title ?? 'ANDAZ',
            body: note.body ?? '',
            payload: message.data['orderId'] as String?,
          ),
        );
      });
      // Pushes tapped while the app was in the background or closed.
      FirebaseMessaging.onMessageOpenedApp.listen(
        (message) => _taps.add(message.data['orderId'] as String?),
      );
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) _pendingTap = initial.data['orderId'] as String?;
      _ready = true;
    } catch (error) {
      debugPrint('Notifications unavailable: $error');
    }
  }

  /// Applies the Settings switches: permission, offers topic and the device
  /// token (stored so a future server function can message this phone).
  Future<void> applyPreferences({
    required String uid,
    required bool pushEnabled,
    required bool offersEnabled,
  }) async {
    if (!_ready) return;
    final messaging = FirebaseMessaging.instance;
    try {
      if (pushEnabled) {
        final settings = await messaging.requestPermission();
        if (settings.authorizationStatus == AuthorizationStatus.denied) return;
        unawaited(_saveDevice(messaging, uid, offersEnabled));
      }
      if (pushEnabled && offersEnabled) {
        await messaging.subscribeToTopic(offersTopic);
      } else {
        await messaging.unsubscribeFromTopic(offersTopic);
      }
    } catch (error) {
      debugPrint('Notification preferences not applied: $error');
    }
  }

  /// Registers this phone with FCM and stores its installation ID, so a
  /// future server function can message it directly.
  Future<void> _saveDevice(
    FirebaseMessaging messaging,
    String uid,
    bool offersEnabled,
  ) async {
    try {
      final registered = messaging.onRegistered.first.timeout(
        const Duration(seconds: 20),
      );
      await messaging.register();
      final id = await registered;
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('devices')
          .doc(id)
          .set({
            'platform': defaultTargetPlatform.name,
            'offers': offersEnabled,
            'updatedAt': FieldValue.serverTimestamp(),
          });
    } catch (error) {
      debugPrint('Device not registered for messaging: $error');
    }
  }

  Future<void> show({
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!_ready) return;
    try {
      await _local.show(
        id: DateTime.now().millisecondsSinceEpoch.remainder(1 << 31),
        title: title,
        body: body,
        payload: payload,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            'Orders and offers',
            channelDescription: 'Order status updates and ANDAZ offers',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
      );
    } catch (error) {
      debugPrint('Notification not shown: $error');
    }
  }
}
