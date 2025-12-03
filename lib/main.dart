import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:url_launcher/url_launcher.dart';

import 'ui/home_page.dart';

/// Background Handler
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint("📩 Background Msg: ${message.data}");
}

/// Navigation Key
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

/// ------------------------------------------------------------
/// MAIN
/// ------------------------------------------------------------
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // Tap when app was fully closed
  RemoteMessage? initialMessage =
      await FirebaseMessaging.instance.getInitialMessage();

  runApp(MyApp(initialMessage: initialMessage));
}

/// ------------------------------------------------------------
/// ROOT APP
/// ------------------------------------------------------------
class MyApp extends StatefulWidget {
  final RemoteMessage? initialMessage;

  const MyApp({super.key, this.initialMessage});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  static const String fallbackUrl = "https://www.redarrowloans.net/";

  @override
  void initState() {
    super.initState();
    _requestPermissions();
    _getFCMToken();
    _listenToMessages();

    // Handle TAP when app was terminated
    if (widget.initialMessage != null) {
      debugPrint("🚀 App launched by tapping notification");
      _openURLFromMessage(widget.initialMessage!);
    }
  }

  /// ------------------------------------------------------------
  /// PERMISSIONS
  /// ------------------------------------------------------------
  Future<void> _requestPermissions() async {
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  /// ------------------------------------------------------------
  /// FCM TOKEN
  /// ------------------------------------------------------------
  Future<void> _getFCMToken() async {
    final token = await _messaging.getToken();
    debugPrint("🔑 FCM TOKEN = $token");

    _messaging.onTokenRefresh.listen(
      (newToken) => debugPrint("♻️ Token Refreshed: $newToken"),
    );
  }

  /// ------------------------------------------------------------
  /// LISTEN TO NOTIFICATION EVENTS
  /// ------------------------------------------------------------
  void _listenToMessages() {
    // Foreground
    FirebaseMessaging.onMessage.listen((message) {
      debugPrint("📩 Foreground: ${message.data}");

      final context = navigatorKey.currentContext;
      if (context != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "${message.notification?.title ?? ''}\n${message.notification?.body ?? ''}",
            ),
            action: SnackBarAction(
              label: "OPEN",
              onPressed: () => _openURLFromMessage(message),
            ),
          ),
        );
      }
    });

    // Background → user taps notification
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      debugPrint("📲 Notification Tap (background)");
      _openURLFromMessage(message);
    });
  }

  /// ------------------------------------------------------------
  /// OPEN URL FROM MESSAGE
  /// ------------------------------------------------------------
  Future<void> _openURLFromMessage(RemoteMessage message) async {
    String url = (message.data['url'] ?? fallbackUrl).toString().trim();

    if (url.isEmpty) {
      debugPrint("❌ No URL provided in notification");
      return;
    }

    debugPrint("🌐 Opening URL: $url");

    final Uri uri = Uri.parse(url);

    // Always open in browser — Android & iOS
    await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
  }

  /// ------------------------------------------------------------
  /// UI ROOT
  /// ------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Red Arrow Loans",
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      home: const HomePage(),
    );
  }
}
