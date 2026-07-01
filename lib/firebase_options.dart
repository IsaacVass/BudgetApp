import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not beeyn configured for android - '
          'you can reconfigure this by running the FlutterFire CLI.',
        );
      case TargetPlatform.iOS:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for ios - '
          'you can reconfigure this by running the FlutterFire CLI.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDP90msiTzY5327oFzUZZ2pMXKxIciJMTs',
    appId: '1:92381230198:web:d1ad9e7f7bd1f7a33a5b57',
    messagingSenderId: '92381230198',
    projectId: 'budget-app-24f25',
    authDomain: 'budget-app-24f25.firebaseapp.com',
    storageBucket: 'budget-app-24f25.firebasestorage.app',
  );
}