import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:url_launcher/url_launcher.dart';

import 'ui/home_page.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:device_info_plus/device_info_plus.dart';
import 'dart:io';

/// Background Handler
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint("Background Msg: ${message.data}");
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

  Future<void> _sendTokenToBackend(String token) async {
    debugPrint("🔑 Inside _sendTokenToBackend. ");
    final deviceInfo = DeviceInfoPlugin();

    Map<String, dynamic> metadata = {};
    String platform = "";

    if (Platform.isAndroid) {
      platform = "Android";
      final android = await deviceInfo.androidInfo;

      metadata = {
        "brand": android.brand,
        "manufacturer": android.manufacturer,
        "model": android.model,
        "sdk": android.version.sdkInt,
        "device": android.device,
      };
    } else if (Platform.isIOS) {
      platform = "iOS";
      final ios = await deviceInfo.iosInfo;

      metadata = {
        "name": ios.name,
        "systemName": ios.systemName,
        "systemVersion": ios.systemVersion,
        "model": ios.model,
        "localizedModel": ios.localizedModel,
        "machine": ios.utsname.machine,
      };
    }

    final body = {
      "email": "sagardevadakar@gmail.com",
      "device_token": token,
      "platform": platform,
      "metadata": metadata, // <-- now it's an array/object, not a string
    };

    try {
      final res = await http.post(
        Uri.parse("https://972095e15811.ngrok-free.app/register"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(body),
      );

      debugPrint("📡 API Response: ${res.statusCode} - ${res.body}");
    } catch (e) {
      debugPrint("❌ Failed to send token: $e");
    }
  }


  /// ------------------------------------------------------------
  /// FCM TOKEN
  /// ------------------------------------------------------------
  Future<void> _getFCMToken() async {
    final token = await _messaging.getToken();
    debugPrint("🔑 FCM TOKEN = $token");
    if (token != null) {
      _sendTokenToBackend(token); // <-- SEND TO BACKEND
    }

    _messaging.onTokenRefresh.listen((newToken) {
      debugPrint("♻️ Token Refreshed: $newToken");
      _sendTokenToBackend(newToken); // <-- UPDATE BACKEND
    });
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
