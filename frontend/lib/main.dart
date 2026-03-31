// lib/main.dart
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';
import 'screens/splash_screen.dart';
import 'screens/retrieve_alert_screen.dart';

// ── Globals accessible from anywhere in the app ──────────────
final FlutterLocalNotificationsPlugin localNotif =
    FlutterLocalNotificationsPlugin();

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// ── Notification channel config ───────────────────────────────
const String _channelId   = 'wotiko_retrieve_v3';
const String _channelName = 'Car Retrieve Alerts';
const String _soundFile   = 'retrival_ringtone_wotiko'; // in res/raw/

final AndroidNotificationChannel wotikoChannel = AndroidNotificationChannel(
  _channelId,
  _channelName,
  description:      'Guest car retrieve requests',
  importance:       Importance.max,
  playSound:        true,
  sound:            RawResourceAndroidNotificationSound(_soundFile),
  enableVibration:  true,
  enableLights:     true,
  ledColor:         const Color(0xFF10BE81),
  showBadge:        false,
);

// ─────────────────────────────────────────────────────────────
// Show a local notification — called from foreground AND background
// ─────────────────────────────────────────────────────────────
Future<void> showRetrieveNotification({
  required String vehicleNumber,
  required String carId,
  required int    id,
}) async {
  await localNotif.show(
    id,
    '🚗 Car Retrieve Request',
    'Vehicle $vehicleNumber — guest is waiting. Tap to respond.',
    NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        importance:       Importance.max,
        priority:         Priority.max,
        sound:            RawResourceAndroidNotificationSound(_soundFile),
        playSound:        true,
        enableVibration:  true,
        vibrationPattern: Int64List.fromList([0, 400, 200, 400, 200, 400]),
        fullScreenIntent: true,
        visibility:       NotificationVisibility.public,
        category:         AndroidNotificationCategory.call,
        autoCancel:       true,
        timeoutAfter:     20000,
        icon:             '@mipmap/ic_launcher',
        color:            const Color(0xFF10BE81),
        largeIcon:        const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
        styleInformation: BigTextStyleInformation(
          'Vehicle $vehicleNumber — tap to respond',
          contentTitle: '🚗 Car Retrieve Request',
          summaryText:  'Wotiko Valet',
        ),
        ticker: 'Car Retrieve Request',
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: false,
        presentSound: true,
        sound:             'retrival_ringtone_wotiko.mp3',
        interruptionLevel: InterruptionLevel.critical,
      ),
    ),
    payload: '$carId|$vehicleNumber',
  );
}

// ─────────────────────────────────────────────────────────────
// Save FCM token to Firestore — standalone so it can be called
// from multiple places (startup + token refresh)
// ─────────────────────────────────────────────────────────────
Future<void> saveFcmToken(String token) async {
  try {
    await FirebaseFirestore.instance
        .collection('fcm_tokens')
        .doc(token)
        .set({
          'token':     token,
          'updatedAt': FieldValue.serverTimestamp(),
          'platform':  Theme.of(navigatorKey.currentContext!).platform.name,
        });
    debugPrint('✅ FCM token saved: ${token.substring(0, 20)}...');
  } catch (e) {
    // Fallback without platform if context not ready
    try {
      await FirebaseFirestore.instance
          .collection('fcm_tokens')
          .doc(token)
          .set({
            'token':     token,
            'updatedAt': FieldValue.serverTimestamp(),
          });
      debugPrint('✅ FCM token saved (fallback)');
    } catch (e2) {
      debugPrint('❌ FCM token save failed: $e2');
    }
  }
}

// ─────────────────────────────────────────────────────────────
// Background FCM handler — runs in SEPARATE ISOLATE when app CLOSED
// Must be top-level function, must re-init Firebase + localNotif
// ─────────────────────────────────────────────────────────────
@pragma('vm:entry-point')
Future<void> _onBackgroundMessage(RemoteMessage msg) async {
  // Must re-initialize in background isolate
  await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform);

  await localNotif.initialize(
    const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS:     DarwinInitializationSettings(),
    ),
  );

  // Create channel in background too (needed on Android)
  await localNotif
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(wotikoChannel);

  final vehicle = msg.data['carNumber'] ?? '';
  final carId   = msg.data['carId']     ?? '';

  debugPrint('📲 BG FCM: carNumber=$vehicle carId=$carId');

  if (vehicle.isEmpty && carId.isEmpty) return;

  await showRetrieveNotification(
    vehicleNumber: vehicle,
    carId:         carId,
    id:            carId.hashCode, // stable id per car
  );
}

// Background notification tap — no-op, handled by onMessageOpenedApp
@pragma('vm:entry-point')
void _onNotificationTapBackground(NotificationResponse response) {}

// ─────────────────────────────────────────────────────────────
// MAIN
// ─────────────────────────────────────────────────────────────
void main() {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    // Orientation — fire and forget
    unawaited(SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]));

    // 1. Firebase init — MUST be first and MUST be awaited
    await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform);

    // 2. Register background handler — MUST be before any other FCM call
    FirebaseMessaging.onBackgroundMessage(_onBackgroundMessage);

    // 3. Show UI immediately — no more blocking
    runApp(const WotikoApp());

    // 4. Everything else runs after UI is shown
    unawaited(_initEverything());

  }, (error, stack) {
    debugPrint('🔴 Zone error: $error\n$stack');
  });
}

// ─────────────────────────────────────────────────────────────
// Full init — runs AFTER runApp so splash renders instantly
// ─────────────────────────────────────────────────────────────
Future<void> _initEverything() async {
  try {
    // ── Step 1: Init local notifications ──────────────────────
    await localNotif.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: false,
          requestSoundPermission: true,
        ),
      ),
      onDidReceiveNotificationResponse: _onNotificationTap,
      onDidReceiveBackgroundNotificationResponse: _onNotificationTapBackground,
    );
    debugPrint('✅ localNotif initialized');

    // ── Step 2: Create Android channel ────────────────────────
    await localNotif
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(wotikoChannel);
    debugPrint('✅ Notification channel created: $_channelId');

    // ── Step 3: Request FCM permissions ───────────────────────
    final settings = await FirebaseMessaging.instance.requestPermission(
      alert:         true,
      badge:         false,
      sound:         true,
      criticalAlert: true,
    );
    debugPrint('✅ FCM permission: ${settings.authorizationStatus}');

    // ── Step 4: Get + save FCM token ──────────────────────────
    // This is the critical step — must work for notifications to arrive
    await _getAndSaveToken();

    // ── Step 5: Listen for token refresh ──────────────────────
    // Token can change — always keep Firestore up to date
    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
      debugPrint('🔄 FCM token refreshed');
      saveFcmToken(newToken);
    });

    // ── Step 6: Foreground FCM listener ───────────────────────
    // App is OPEN — FCM arrives → show local notification
    FirebaseMessaging.onMessage.listen((RemoteMessage msg) {
      debugPrint('📨 Foreground FCM: ${msg.data}');
      final vehicle = msg.data['carNumber'] ?? '';
      final carId   = msg.data['carId']     ?? '';
      if (vehicle.isEmpty && carId.isEmpty) return;
      showRetrieveNotification(
        vehicleNumber: vehicle,
        carId:         carId,
        id:            carId.hashCode,
      );
    });

    // ── Step 7: App was in BACKGROUND, user taps notification ──
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage msg) {
      debugPrint('📨 onMessageOpenedApp: ${msg.data}');
      _navigateToAlert(msg.data);
    });

    // ── Step 8: App was CLOSED, user taps notification ─────────
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) {
      debugPrint('📨 getInitialMessage: ${initial.data}');
      // Wait for navigator to mount
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _navigateToAlert(initial.data);
      });
    }

    debugPrint('✅ _initEverything complete');
  } catch (e, stack) {
    debugPrint('❌ _initEverything error: $e\n$stack');
  }
}

// ─────────────────────────────────────────────────────────────
// Get FCM token with retries — handles slow network on startup
// ─────────────────────────────────────────────────────────────
Future<void> _getAndSaveToken() async {
  for (int attempt = 1; attempt <= 3; attempt++) {
    try {
      final token = await FirebaseMessaging.instance
          .getToken()
          .timeout(const Duration(seconds: 10));

      if (token != null && token.isNotEmpty) {
        debugPrint('📲 FCM token obtained (attempt $attempt)');
        await saveFcmToken(token);
        return;
      } else {
        debugPrint('⚠️ FCM token is null (attempt $attempt)');
      }
    } catch (e) {
      debugPrint('⚠️ FCM getToken attempt $attempt failed: $e');
    }

    if (attempt < 3) {
      // Wait before retrying
      await Future.delayed(Duration(seconds: attempt * 2));
    }
  }
  debugPrint('❌ FCM token could not be obtained after 3 attempts');
}

// ─────────────────────────────────────────────────────────────
// Navigate to RetrieveAlertScreen from notification tap
// ─────────────────────────────────────────────────────────────
void _navigateToAlert(Map<String, dynamic> data) {
  final vehicle = data['carNumber'] ?? '';
  final carId   = data['carId']     ?? '';
  if (carId.isEmpty) return;
  navigatorKey.currentState?.push(MaterialPageRoute(
    builder: (_) => RetrieveAlertScreen(
      carId:         carId,
      vehicleNumber: vehicle,
    ),
  ));
}

// ─────────────────────────────────────────────────────────────
// Local notification tap handler (app open or background)
// ─────────────────────────────────────────────────────────────
void _onNotificationTap(NotificationResponse response) {
  final payload = response.payload ?? '';
  debugPrint('🔔 Notification tapped: $payload');
  if (!payload.contains('|')) return;
  final parts     = payload.split('|');
  final carId     = parts[0];
  final vehicleNo = parts.length > 1 ? parts[1] : '';
  if (carId.isEmpty) return;
  navigatorKey.currentState?.push(MaterialPageRoute(
    builder: (_) => RetrieveAlertScreen(
      carId:         carId,
      vehicleNumber: vehicleNo,
    ),
  ));
}

// ─────────────────────────────────────────────────────────────
// APP
// ─────────────────────────────────────────────────────────────
class WotikoApp extends StatelessWidget {
  const WotikoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title:                    'Wotiko',
      navigatorKey:             navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness:             Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0A0A0A),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF10BE81),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}