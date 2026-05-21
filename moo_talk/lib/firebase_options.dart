import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions have not been configured for web - '
        'you can reconfigure this by running the FlutterFire CLI again.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for windows - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyC7a8EgEV4iqiPbrfbn2QQorPijA6j_UJY',
    appId: '1:656162457610:android:fe943ffb52b0ed46e437f3',
    messagingSenderId: '656162457610',
    projectId: 'moo-talk-ae1e6',
    storageBucket: 'moo-talk-ae1e6.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBGt0s4cDiuByvvVdx9n_2N1rpc19lrOC8',
    appId: '1:656162457610:ios:1ae344c83d884cbfe437f3',
    messagingSenderId: '656162457610',
    projectId: 'moo-talk-ae1e6',
    storageBucket: 'moo-talk-ae1e6.firebasestorage.app',
    iosBundleId: 'com.example.mooTalk',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyBGt0s4cDiuByvvVdx9n_2N1rpc19lrOC8',
    appId: '1:656162457610:ios:1ae344c83d884cbfe437f3',
    messagingSenderId: '656162457610',
    projectId: 'moo-talk-ae1e6',
    storageBucket: 'moo-talk-ae1e6.firebasestorage.app',
    iosBundleId: 'com.example.mooTalk',
  );
}
