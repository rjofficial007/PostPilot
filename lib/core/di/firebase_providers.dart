import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../firebase_options.dart';
import '../config/remote_config_repository.dart';

/// Overridden in `main()` with the eagerly-loaded instance so settings are
/// synchronous on the first frame.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in main()',
  );
});

/// Result of the Firebase bootstrap.
class FirebaseRuntime {
  const FirebaseRuntime({required this.configured, this.error});

  final bool configured;
  final Object? error;
}

/// Initializes Firebase, App Check (protects the AI endpoint) and Remote
/// Config. Never throws — the app degrades gracefully to a "not configured"
/// mode when `flutterfire configure` has not been run yet.
final firebaseInitProvider = FutureProvider<FirebaseRuntime>((ref) async {
  ref.keepAlive();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // App Check — Play Integrity on Android, DeviceCheck on Apple, reCAPTCHA
    // Enterprise on web. Active in production; skipped in debug builds so
    // local development runs smoothly without needing debug token registration.
    try {
      if (!kDebugMode) {
        await FirebaseAppCheck.instance.activate();
        await FirebaseAppCheck.instance.setTokenAutoRefreshEnabled(true);
      }
    } catch (e) {
      // ignore: avoid_print
      print('AppCheck activation skipped: $e');
    }

    try {
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
      );
    } catch (_) {}

    await FirebaseRemoteConfigRepository().ensureLoaded();
    return const FirebaseRuntime(configured: true);
  } catch (e) {
    return FirebaseRuntime(configured: false, error: e);
  }
});

/// Remote Config values. Watches [firebaseInitProvider] so it flips from the
/// offline defaults to live Firebase values once bootstrap completes.
final remoteConfigRepositoryProvider = Provider<RemoteConfigRepository>((ref) {
  final runtime = ref.watch(firebaseInitProvider).valueOrNull;
  return (runtime?.configured ?? false)
      ? FirebaseRemoteConfigRepository()
      : OfflineRemoteConfigRepository();
});

/// True once Firebase finished initializing successfully.
final firebaseConfiguredProvider = Provider<bool>((ref) {
  return ref.watch(firebaseInitProvider).valueOrNull?.configured ?? false;
});
