// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'firebase_options.dart';
import 'screens/splash_screen.dart';

// ── Local notifications plugin (global) ───────────────────────
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

// ── Android notification channel ──────────────────────────────
const AndroidNotificationChannel retrieveChannel = AndroidNotificationChannel(
  'wotiko_retrieve',
  'Car Retrieve Requests',
  description: 'Alerts when a guest requests their car',
  importance: Importance.max,
  playSound: true,
  sound: RawResourceAndroidNotificationSound('car_lock_sms'),
  enableVibration: true,
);

// ── Background FCM handler ─────────────────────────────────────
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform);
  _showLocalNotification(message);
}

// ── Show local notification ────────────────────────────────────
void _showLocalNotification(RemoteMessage message) {
  final title = message.notification?.title ?? 'Car Retrieve Request';
  final body  = message.notification?.body  ?? 'A guest is requesting their car';

  flutterLocalNotificationsPlugin.show(
    message.hashCode,
    title,
    body,
    NotificationDetails(
      android: AndroidNotificationDetails(
        retrieveChannel.id,
        retrieveChannel.name,
        channelDescription: retrieveChannel.description,
        importance: Importance.max,
        priority: Priority.high,
        sound: const RawResourceAndroidNotificationSound('car_lock_sms'),
        playSound: true,
        enableVibration: true,
        icon: '@mipmap/ic_launcher',
        largeIcon: const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
        styleInformation: BigTextStyleInformation(body),
        fullScreenIntent: true,   // shows even on lock screen
        visibility: NotificationVisibility.public,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        sound: 'car_lock_sms.mp3',
      ),
    ),
  );
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform);

  // ── FCM background handler ─────────────────────────────────
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // ── Local notifications setup ──────────────────────────────
  const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
  const iosInit     = DarwinInitializationSettings(
    requestAlertPermission: true,
    requestBadgePermission: true,
    requestSoundPermission: true,
  );
  await flutterLocalNotificationsPlugin.initialize(
    const InitializationSettings(android: androidInit, iOS: iosInit),
  );

  // Create Android channel with custom sound
  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(retrieveChannel);

  // ── Request permissions ────────────────────────────────────
  await FirebaseMessaging.instance.requestPermission(
    alert: true, badge: true, sound: true,
    criticalAlert: true,
  );

  // ── FCM foreground — show heads-up notification ───────────
  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    _showLocalNotification(message);
  });

  runApp(const WotikoApp());
}

class WotikoApp extends StatelessWidget {
  const WotikoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wotiko',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0A0A0A),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF10BE81),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}