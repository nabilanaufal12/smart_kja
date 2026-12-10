import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] configured from project SMART KJA credentials.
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
      default:
        return android;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBVEqRiQ80k65RpVrUjPsC0N7lzMYu7YHA',
    appId: '1:767683297919:web:705189ca41b120fda4f54a',
    messagingSenderId: '767683297919',
    projectId: 'smart-kja-nabil',
    databaseURL:
        'https://smart-kja-nabil-default-rtdb.asia-southeast1.firebasedatabase.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAv7auneCNCayahUe3feaPXOLOpXOqrcXo',
    appId: '1:767683297919:android:39fadddc48dac0d7a4f54a',
    messagingSenderId: '767683297919',
    projectId: 'smart-kja-nabil',
    databaseURL:
        'https://smart-kja-nabil-default-rtdb.asia-southeast1.firebasedatabase.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBVEqRiQ80k65RpVrUjPsC0N7lzMYu7YHA',
    appId: '1:767683297919:web:705189ca41b120fda4f54a',
    messagingSenderId: '767683297919',
    projectId: 'smart-kja-nabil',
    databaseURL:
        'https://smart-kja-nabil-default-rtdb.asia-southeast1.firebasedatabase.app',
  );
}
