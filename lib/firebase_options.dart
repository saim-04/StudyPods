import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

// ============================================================
// FIREBASE OPTIONS -- Provisioned Firebase project credentials
// Supports both Android and Flutter Web (Chrome in VS Code)
// ============================================================
class DefaultFirebaseOptions {
  static const String databaseId =
      'ai-studio-android-studypod-3418724b-f9c2-459b-afbf-38aef0ef69cd';

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        return web;
      default:
        return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBS8JjdfUITM-B5tpIMLukKpgSpen_YjCE',
    appId: '1:621381714752:android:f83bfa3d79e5e7fea3f0a5',
    messagingSenderId: '621381714752',
    projectId: 'gen-lang-client-0317782223',
    authDomain: 'gen-lang-client-0317782223.firebaseapp.com',
    storageBucket: 'gen-lang-client-0317782223.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBS8JjdfUITM-B5tpIMLukKpgSpen_YjCE',
    appId: '1:621381714752:android:f83bfa3d79e5e7fea3f0a5',
    messagingSenderId: '621381714752',
    projectId: 'gen-lang-client-0317782223',
    storageBucket: 'gen-lang-client-0317782223.firebasestorage.app',
  );
}
