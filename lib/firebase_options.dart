import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

// ============================================================
// FIREBASE OPTIONS -- Provisioned Firebase project credentials
// Matches app/google-services.json and firebase_applet_config.xml
// ============================================================
class DefaultFirebaseOptions {
  static const String databaseId =
      'ai-studio-android-studypod-3418724b-f9c2-459b-afbf-38aef0ef69cd';

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'Web options are not configured yet. Run "flutterfire configure" in VS Code if you want to run on Web.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        throw UnsupportedError(
          'iOS options are not configured yet. Run "flutterfire configure" in VS Code for iOS.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not configured for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBS8JjdfUITM-B5tpIMLukKpgSpen_YjCE',
    appId: '1:621381714752:android:f83bfa3d79e5e7fea3f0a5',
    messagingSenderId: '621381714752',
    projectId: 'gen-lang-client-0317782223',
    storageBucket: 'gen-lang-client-0317782223.firebasestorage.app',
  );
}
