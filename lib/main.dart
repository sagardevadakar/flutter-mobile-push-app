import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'; // For kIsWeb
import 'dart:io'; // For Platform
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:url_launcher/url_launcher.dart';

import 'firebase_options.dart';
import 'components/in_app_notification.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(MyApp());
}

class MyApp extends StatefulWidget {
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  RemoteMessage? _notification;
  String? _fcmToken;

  @override
  void initState() {
    super.initState();
    _setupFCM();
  }

  Future<void> _setupFCM() async {
    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      await FirebaseMessaging.instance.requestPermission();

      try {
        final token = await FirebaseMessaging.instance.getToken();
        print("📱 FCM Token: $token");
        setState(() {
          _fcmToken = token;
        });
      } catch (e) {
        print("FCM token not available: $e");
      }
    }

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      setState(() => _notification = message);
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      final url = message.data['url'];
      if (url != null && url is String) launchUrl(Uri.parse(url));
    });
  }

  // ⭐ NEW — simulate notification object
  void simulateNotification() {
    setState(() {
      _notification = RemoteMessage(
        notification: RemoteNotification(
          title: "Simulator Test",
          body: "This is a test notification",
        ),
        data: {"url": "https://epcvip.com"},
      );
    });
  }
  // ⭐ END NEW

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: SafeArea(
        child: Stack(
          children: [
            HomeScreen(
              onTestPressed: simulateNotification, // ⭐ NEW
            ),
            if (_notification != null)
              Positioned(
                top: 15,
                left: 0,
                right: 0,
                child: InAppNotification(
                  title: _notification!.notification?.title ?? '',
                  body: _notification!.notification?.body ?? '',
                  image: _notification!.notification?.android?.imageUrl ??
                      _notification!.notification?.apple?.imageUrl,
                  onPress: () {
                    final url = _notification!.data['url'];
                    if (url != null && url is String) launchUrl(Uri.parse(url));
                  },
                  onHide: () => setState(() => _notification = null),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class HomeScreen extends StatelessWidget {
  final VoidCallback onTestPressed; // ⭐ NEW
  HomeScreen({required this.onTestPressed}); // ⭐ NEW

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              'WELCOME TO EPCVIP',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 16),
            Image.network(
              "https://www.shutterstock.com/shutterstock/photos/1896951838/display_1500/stock-vector--coins-banknotes-financial-documents-lying-near-government-finance-department-or-tax-office-1896951838.jpg",
              width: double.infinity,
              height: 180,
              fit: BoxFit.contain,
            ),
            SizedBox(height: 16),
            Text(
              'Get Loans Up to ₹5,00,000 Instantly',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87),
              textAlign: TextAlign.center,
            ),
            Text(
              '100% Online • No Branch Visit Needed',
              style: TextStyle(fontSize: 18, color: Colors.black54),
              textAlign: TextAlign.center,
            ),

            SizedBox(height: 30),
            // ⭐ NEW — Test Notification Button
            ElevatedButton(
              onPressed: onTestPressed,
              child: Text("Simulate Notification (iOS Simulator)"),
            ),
          ],
        ),
      ),
    );
  }
}
