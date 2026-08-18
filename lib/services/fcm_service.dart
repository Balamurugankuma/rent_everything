import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../widgets/booking_notification_dialog.dart';

/// FCM background message handler – must be a top-level function.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('════════════════════════════════════════════════════════════');
  debugPrint('[FCM BACKGROUND WORKFLOW] Message Received!');
  debugPrint('  Message ID: ${message.messageId}');
  debugPrint('  Title: ${message.notification?.title}');
  debugPrint('  Body: ${message.notification?.body}');
  debugPrint('  Data: ${message.data}');
  debugPrint('════════════════════════════════════════════════════════════');
}

class FcmService {
  FcmService._();
  static final FcmService instance = FcmService._();

  /// Global NavigatorKey to present in-app dialog popups anywhere in the app
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String? _fcmToken;
  String? get fcmToken => _fcmToken;

  static const String channelId = 'rent_everything_channel';
  static const String channelName = 'RentEverything Notifications';

  // ─── 1. INITIALIZATION WORKFLOW ─────────────────────────────────────────────

  Future<void> init() async {
    debugPrint('====================================================');
    debugPrint('[FCM WORKFLOW STEP 1] Initializing FCM Service...');

    // 1. Request notification permission
    final settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      announcement: false,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
    );
    debugPrint('[FCM WORKFLOW STEP 1.1] Authorization Status: ${settings.authorizationStatus}');

    // Enable foreground notification presentation options (banner, sound, badge)
    await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // 2. Android local notification channel setup & permissions
    if (!kIsWeb) {
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initializationSettings = InitializationSettings(android: androidSettings);

      await _localNotifications.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: (response) {
          debugPrint('[FCM WORKFLOW TAPPED] User clicked notification payload: ${response.payload}');
        },
      );

      const channel = AndroidNotificationChannel(
        channelId,
        channelName,
        description: 'Booking notifications for RentEverything',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      );

      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(channel);
      await androidPlugin?.requestNotificationsPermission();

      debugPrint('[FCM WORKFLOW STEP 1.2] Local notification channel created with MAX importance: $channelId');
    }

    // 3. Retrieve FCM Token
    try {
      _fcmToken = await _fcm.getToken();
      debugPrint('----------------------------------------------------');
      debugPrint('[FCM WORKFLOW STEP 2] FCM Token retrieved: $_fcmToken');
      debugPrint('----------------------------------------------------');
    } catch (e) {
      debugPrint('[FCM WORKFLOW STEP 2 ERROR] Failed to get FCM token: $e');
    }

    // 4. Save token to Firestore users collection
    await saveTokenToFirestore();

    // 5. Listen for token refresh
    _fcm.onTokenRefresh.listen((newToken) async {
      _fcmToken = newToken;
      debugPrint('[FCM WORKFLOW TOKEN REFRESH] New token: $newToken');
      await saveTokenToFirestore();
    });

    // 6. Automatically save FCM token & listen to in-app notifications on auth state changes
    FirebaseAuth.instance.authStateChanges().listen((user) async {
      if (user != null) {
        debugPrint('[FCM WORKFLOW AUTH] Signed in user detected (${user.uid}). Saving FCM token...');
        await saveTokenToFirestore();
        _listenToInAppNotifications(user.uid);
      }
    });

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      _listenToInAppNotifications(currentUser.uid);
    }

    // 7. Foreground message listener
    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      debugPrint('════════════════════════════════════════════════════════════');
      debugPrint('[FCM FOREGROUND PUSH RECEIVED!]');
      debugPrint('  Message ID: ${message.messageId}');
      debugPrint('  Title: ${message.notification?.title}');
      debugPrint('  Body: ${message.notification?.body}');
      debugPrint('  Data Payload: ${message.data}');
      debugPrint('════════════════════════════════════════════════════════════');

      final notification = message.notification;
      final title = notification?.title ?? message.data['title'] ?? '📅 Notification';
      final body = notification?.body ?? message.data['body'] ?? '';

      // Post top heads-up system banner
      await showNotification(
        title: title,
        body: body,
        payload: message.data['bookingId'],
      );

      // Present in-app pop-up dialog if app context is mounted
      final context = navigatorKey.currentContext;
      if (context != null && context.mounted) {
        BookingNotificationDialog.show(
          context,
          title: title,
          message: body,
          type: message.data['type'] ?? 'confirmed',
        );
      }
    });

    // 8. Notification opened app listener
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('[FCM APP OPENED FROM NOTIFICATION] Data: ${message.data}');
      final context = navigatorKey.currentContext;
      if (context != null && context.mounted) {
        final title = message.notification?.title ?? 'Notification';
        final body = message.notification?.body ?? '';
        BookingNotificationDialog.show(
          context,
          title: title,
          message: body,
          type: message.data['type'] ?? 'confirmed',
        );
      }
    });

    // 9. Check initial message (app launched from terminated state via notification)
    final initialMessage = await _fcm.getInitialMessage();
    if (initialMessage != null) {
      debugPrint('[FCM INITIAL LAUNCH FROM NOTIFICATION] Data: ${initialMessage.data}');
    }

    debugPrint('[FCM WORKFLOW STEP 1] FCM Initialization complete successfully.');
    debugPrint('====================================================');
  }

  // ─── 2. REAL-TIME IN-APP NOTIFICATION LISTENER ────────────────────────────

  void _listenToInAppNotifications(String uid) {
    _firestore
        .collection('users')
        .doc(uid)
        .collection('notifications')
        .where('read', isEqualTo: false)
        .snapshots()
        .listen((snapshot) {
      for (final change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final data = change.doc.data();
          if (data != null) {
            final title = data['title'] as String? ?? '📅 Notification';
            final message = data['message'] as String? ?? '';
            final type = data['type'] as String? ?? 'confirmed';

            // Mark notification as read to prevent duplicate popups
            change.doc.reference.update({'read': true}).catchError((_) {});

            // Show local system banner (on mobile)
            showNotification(title: title, body: message);

            // Present in-app pop-up dialog
            final context = navigatorKey.currentContext;
            if (context != null && context.mounted) {
              BookingNotificationDialog.show(
                context,
                title: title,
                message: message,
                type: type,
              );
            }
          }
        }
      }
    });
  }

  // ─── 3. SAVE TOKEN TO FIRESTORE ─────────────────────────────────────────────

  Future<void> saveTokenToFirestore() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        debugPrint('[FCM WORKFLOW TOKEN SAVE] No user currently logged in. Skipping token save.');
        return;
      }

      if (_fcmToken == null || _fcmToken!.isEmpty) {
        try {
          _fcmToken = await _fcm.getToken();
        } catch (e) {
          debugPrint('[FCM WORKFLOW TOKEN SAVE ERROR] Unable to fetch FCM token: $e');
        }
      }

      if (_fcmToken == null || _fcmToken!.isEmpty) {
        debugPrint('[FCM WORKFLOW TOKEN SAVE ERROR] FCM token is null/empty. Cannot save.');
        return;
      }

      await _firestore.collection('users').doc(user.uid).set({
        'fcmToken': _fcmToken,
        'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      debugPrint('[FCM WORKFLOW TOKEN SAVE SUCCESS] FCM Token saved to users/${user.uid}');
    } catch (e) {
      debugPrint('[FCM WORKFLOW TOKEN SAVE ERROR] Failed to save token: $e');
    }
  }

  // ─── 4. SHOW LOCAL SYSTEM NOTIFICATION ─────────────────────────────────────

  Future<void> showNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    debugPrint('[FCM WORKFLOW SHOW NOTIFICATION] Triggering local notification: "$title" - "$body"');
    if (kIsWeb) {
      debugPrint('[FCM WEB NOTIFICATION] $title: $body');
      return;
    }

    try {
      const androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: 'Booking notifications for RentEverything',
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        enableVibration: true,
        showWhen: true,
        icon: '@mipmap/ic_launcher',
      );

      const notificationDetails = NotificationDetails(android: androidDetails);

      await _localNotifications.show(
        DateTime.now().millisecondsSinceEpoch ~/ 1000,
        title,
        body,
        notificationDetails,
        payload: payload,
      );

      debugPrint('[FCM WORKFLOW SHOW NOTIFICATION SUCCESS] System notification posted to device tray.');
    } catch (e) {
      debugPrint('[FCM WORKFLOW SHOW NOTIFICATION ERROR] Error showing notification: $e');
    }
  }

  // ─── 5. CREATE BOOKING NOTIFICATION FOR OWNER ──────────────────────────────

  Future<void> createBookingNotification({
    required String ownerId,
    required String renterName,
    required String itemName,
    required String bookingId,
  }) async {
    try {
      debugPrint('[FCM] Creating owner notification request for ownerId: $ownerId');

      // Create booking_notifications document for Firebase Cloud Function to dispatch push to owner
      await _firestore.collection('booking_notifications').add({
        'ownerId': ownerId,
        'renterName': renterName,
        'itemName': itemName,
        'bookingId': bookingId,
        'type': 'new_booking',
        'createdAt': FieldValue.serverTimestamp(),
      });

      debugPrint('[FCM] Owner notification trigger doc created successfully.');
    } catch (e) {
      debugPrint('[FCM] Notification error: $e');
    }
  }

  // ─── 6. SEND BOOKING STATUS NOTIFICATION (ACCEPT/REJECT) ───────────────────

  Future<void> sendBookingStatusNotification({
    required String renterId,
    required String targetFcmToken,
    required String itemName,
    required String status,
    required String bookingId,
  }) async {
    try {
      debugPrint('[FCM STATUS WORKFLOW] Creating status notification trigger doc ($status) for renterId: $renterId...');
      await _firestore.collection('status_notifications').add({
        'renterId': renterId,
        'targetFcmToken': targetFcmToken,
        'itemName': itemName,
        'status': status,
        'bookingId': bookingId,
        'createdAt': FieldValue.serverTimestamp(),
      });
      debugPrint('[FCM STATUS WORKFLOW] Status notification trigger doc created successfully.');
    } catch (e) {
      debugPrint('[FCM STATUS WORKFLOW ERROR] Error creating status notification trigger doc: $e');
    }
  }
}
