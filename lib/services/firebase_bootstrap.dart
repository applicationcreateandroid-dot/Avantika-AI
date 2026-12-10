import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class FirebaseBootstrap {
  FirebaseBootstrap._();
  static bool isReady = false;
  static String? startupError;

  static Future<void> initialize() async {
    try {
      await Firebase.initializeApp();
      await FirebaseAppCheck.instance.activate(
        providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
      );
      isReady = true;
    } catch (error) {
      startupError = error.toString();
      debugPrint('Avantika Firebase setup is not ready: $error');
    }
  }
}
