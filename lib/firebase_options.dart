// ============================================================================
// PLACEHOLDER Firebase options — DO NOT SHIP AS-IS.
//
// Run `flutterfire configure` (see README → Firebase setup) to generate the
// real `lib/firebase_options.dart` for your Firebase project. That command
// overwrites this file. No Gemini/AI API key belongs here — Firebase AI Logic
// provisions Gemini Developer API access through your Firebase project.
// ============================================================================
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Placeholder values so the app compiles and runs before `flutterfire
/// configure` is executed. With these values `Firebase.initializeApp` may
/// succeed but every Firebase call fails gracefully (the app surfaces a
/// "Firebase not configured" state — see `FirebaseRuntime`).
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => android,
      TargetPlatform.iOS => ios,
      TargetPlatform.macOS => macos,
      TargetPlatform.windows => windows,
      TargetPlatform.linux => const FirebaseOptions(
          apiKey: 'PLACEHOLDER',
          appId: 'PLACEHOLDER',
          messagingSenderId: 'PLACEHOLDER',
          projectId: 'PLACEHOLDER',
        ),
      _ => throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        ),
    };
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBkp46vdOWUGZElOYSEYNxmopFMuy2G-xI',
    appId: '1:674552118543:android:2092438a2a7a226a79527a',
    messagingSenderId: '674552118543',
    projectId: 'postpilot-app-731',
    storageBucket: 'postpilot-app-731.firebasestorage.app',
  );
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyA1idQ4ultJdPb_UDj9BivNQvhEq8k6buI',
    appId: '1:674552118543:ios:55d3fc7662d3487879527a',
    messagingSenderId: '674552118543',
    projectId: 'postpilot-app-731',
    storageBucket: 'postpilot-app-731.firebasestorage.app',
    iosClientId: '674552118543-0vv9sadt3kv4l3n7vfolpr3eqh2cffj2.apps.googleusercontent.com',
    iosBundleId: 'com.postpilot.postpilot',
  );
  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'PLACEHOLDER',
    appId: 'PLACEHOLDER',
    messagingSenderId: 'PLACEHOLDER',
    projectId: 'PLACEHOLDER',
    storageBucket: 'PLACEHOLDER',
    iosBundleId: 'com.postpilot.postpilot',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDhkA9DIO-9UgnRoSgJsGE6PWK_Ymaucmg',
    appId: '1:674552118543:web:a8759c2cd6bd667379527a',
    messagingSenderId: '674552118543',
    projectId: 'postpilot-app-731',
    authDomain: 'postpilot-app-731.firebaseapp.com',
    storageBucket: 'postpilot-app-731.firebasestorage.app',
  );
  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'PLACEHOLDER',
    appId: 'PLACEHOLDER',
    messagingSenderId: 'PLACEHOLDER',
    projectId: 'PLACEHOLDER',
    storageBucket: 'PLACEHOLDER',
  );
}
