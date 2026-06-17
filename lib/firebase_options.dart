import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    throw UnsupportedError('Este projeto foi preparado para Flutter Web.');
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: "AIzaSyAjBuZ1Wf6ouV01uvceYu_wGt-amZFwcBk",
  authDomain: "estudamais-d15e7.firebaseapp.com",
  projectId: "estudamais-d15e7",
  storageBucket: "estudamais-d15e7.firebasestorage.app",
  messagingSenderId: "66132499287",
  appId: "1:66132499287:web:0df55f4a43b11b73333c12",
  );

  static bool get isPlaceholder => web.apiKey.startsWith('COLE_AQUI');
}
