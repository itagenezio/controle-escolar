import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    throw UnsupportedError(
      'DefaultFirebaseOptions have not been configured for platforms other than Web.',
    );
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: "AIzaSyCV7DxCUnUeY6N_qWazwigK9NJOHy4EdWI",
    authDomain: "controle-escola-d4b66.firebaseapp.com",
    projectId: "controle-escola-d4b66",
    storageBucket: "controle-escola-d4b66.firebasestorage.app",
    messagingSenderId: "629608871222",
    appId: "1:629608871222:web:12738bdeb16cf53f0f6f97"
  );
}