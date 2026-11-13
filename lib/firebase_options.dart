// PLACEHOLDER — replace by running `flutterfire configure` in the project
// root. That command regenerates this file with your Firebase project keys.
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError('Web is not configured for Gymanagy.');
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
        return ios;
      default:
        return android;
    }
  }

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAkIny8rCbSHzerLvCNAm8XDkO2AlmgHlw',
    appId: '1:693636938723:ios:60443c04d87bb133d53ed6',
    messagingSenderId: '693636938723',
    projectId: 'gymanagy-app',
    storageBucket: 'gymanagy-app.firebasestorage.app',
    iosBundleId: 'com.starly.starlyfit',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDkMFo2_R16UPCY5wfnM5hD9v8wxvNgQJU',
    appId: '1:693636938723:android:ee73ecf9be6f781ed53ed6',
    messagingSenderId: '693636938723',
    projectId: 'gymanagy-app',
    storageBucket: 'gymanagy-app.firebasestorage.app',
  );
}
