import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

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
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for macos - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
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

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCy6nmetQBM0sFWHiB24d5e2OgIeW_KCcI',
    appId: '1:776534794868:web:458d25ee9db727217a2721',
    messagingSenderId: '776534794868',
    projectId: 'tma3084-lab07',
    authDomain: 'tma3084-lab07.firebaseapp.com',
    databaseURL: 'https://tma3084-lab07-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'tma3084-lab07.firebasestorage.app',
    measurementId: 'G-ST58VRK726',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBkugV994NIaE-MtgR47K67bujsX01Taig',
    appId: '1:776534794868:android:e2d47918cbb5eb547a2721',
    messagingSenderId: '776534794868',
    projectId: 'tma3084-lab07',
    databaseURL: 'https://tma3084-lab07-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'tma3084-lab07.firebasestorage.app',
  );
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDr3eVUQ5AYvxVjqi-XRx39QqzqQZ9VmVQ',
    appId: '1:776534794868:ios:ddb393a3de10da237a2721',
    messagingSenderId: '776534794868',
    projectId: 'tma3084-lab07',
    databaseURL: 'https://tma3084-lab07-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'tma3084-lab07.firebasestorage.app',
    iosBundleId: 'com.example.hotelReservationApp',
  );
}
