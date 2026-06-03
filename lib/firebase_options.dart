// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'add Firebase options before enabling this platform.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: String.fromEnvironment('FIREBASE_WEB_API_KEY'),
    appId: '1:513236189073:web:b125a309dfcca09ec12430',
    messagingSenderId: '513236189073',
    projectId: 'unisara-ai',
    authDomain: 'unisara-ai.firebaseapp.com',
    databaseURL:
        'https://unisara-ai-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'unisara-ai.appspot.com',
    measurementId: 'G-J2G3J4RJRS',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: String.fromEnvironment('FIREBASE_IOS_API_KEY'),
    appId: '1:513236189073:ios:a6f8d04fce3e6877c12430',
    messagingSenderId: '513236189073',
    projectId: 'unisara-ai',
    databaseURL:
        'https://unisara-ai-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'unisara-ai.appspot.com',
    androidClientId:
        '513236189073-mfcko5ff9e8iqnt9kh6j97uthiajsqf1.apps.googleusercontent.com',
    iosClientId:
        '513236189073-o7gmlrp1vkg7ja0qrbu3fjhq6unqp3k4.apps.googleusercontent.com',
    iosBundleId: 'com.unisara.pakaiCuba',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: String.fromEnvironment('FIREBASE_WEB_API_KEY'),
    appId: '1:513236189073:web:811ef5de82516cc0c12430',
    messagingSenderId: '513236189073',
    projectId: 'unisara-ai',
    authDomain: 'unisara-ai.firebaseapp.com',
    databaseURL:
        'https://unisara-ai-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'unisara-ai.appspot.com',
    measurementId: 'G-YRR95RQH9N',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: String.fromEnvironment('FIREBASE_IOS_API_KEY'),
    appId: '1:513236189073:ios:a6f8d04fce3e6877c12430',
    messagingSenderId: '513236189073',
    projectId: 'unisara-ai',
    databaseURL:
        'https://unisara-ai-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'unisara-ai.appspot.com',
    androidClientId:
        '513236189073-mfcko5ff9e8iqnt9kh6j97uthiajsqf1.apps.googleusercontent.com',
    iosClientId:
        '513236189073-o7gmlrp1vkg7ja0qrbu3fjhq6unqp3k4.apps.googleusercontent.com',
    iosBundleId: 'com.unisara.pakaiCuba',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: String.fromEnvironment('FIREBASE_ANDROID_API_KEY'),
    appId: '1:513236189073:android:53c12b7a9edf459ec12430',
    messagingSenderId: '513236189073',
    projectId: 'unisara-ai',
    databaseURL:
        'https://unisara-ai-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'unisara-ai.appspot.com',
  );
}
