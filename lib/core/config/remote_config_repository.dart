import 'package:firebase_remote_config/firebase_remote_config.dart';

/// Keys read from Firebase Remote Config. Values can be tuned from the
/// console without shipping a new build.
abstract final class RemoteConfigKeys {
  /// Gemini model used for all AI calls (e.g. `gemini-2.5-flash`).
  /// NOT hardcoded anywhere else in the app.
  static const String geminiModelName = 'gemini_model_name';

  /// Gemini image model used to illustrate posts (e.g.
  /// `gemini-2.5-flash-image`). NOT hardcoded anywhere else in the app.
  static const String geminiImageModelName = 'gemini_image_model_name';

  /// Daily generation allowance for `free` plan users.
  static const String dailyFreeLimit = 'daily_free_limit';

  /// Daily generation allowance for `pro` plan users.
  static const String proLimit = 'pro_limit';

  /// Max retry attempts with exponential backoff for AI calls.
  static const String aiMaxRetries = 'ai_max_retries';

  /// Cache TTL for identical generation requests, in minutes.
  static const String aiCacheTtlMinutes = 'ai_cache_ttl_minutes';
}

/// Dev defaults. `9999` = effectively unlimited while developing; tighten
/// from the Remote Config console for production.
abstract final class RemoteConfigDefaults {
  static const String geminiModelName = 'gemini-3.8-flash';
  static const String geminiImageModelName = 'gemini-3.1-flash-image';
  static const int dailyFreeLimit = 9999;
  static const int proLimit = 9999;
  static const int aiMaxRetries = 3;
  static const int aiCacheTtlMinutes = 60;

  static Map<String, Object> get all => const {
        RemoteConfigKeys.geminiModelName: geminiModelName,
        RemoteConfigKeys.geminiImageModelName: geminiImageModelName,
        RemoteConfigKeys.dailyFreeLimit: dailyFreeLimit,
        RemoteConfigKeys.proLimit: proLimit,
        RemoteConfigKeys.aiMaxRetries: aiMaxRetries,
        RemoteConfigKeys.aiCacheTtlMinutes: aiCacheTtlMinutes,
      };
}

/// Domain-facing abstraction over Remote Config so tests and the
/// Firebase-less dev mode always have values.
abstract class RemoteConfigRepository {
  Future<void> ensureLoaded();

  String getString(String key, {String fallback = ''});
  int getInt(String key, {int fallback = 0});
  bool getBool(String key, {bool fallback = false});
  double getDouble(String key, {double fallback = 0.0});
}

/// Real implementation backed by Firebase Remote Config with 1-hour minimum
/// fetch interval and dev defaults registered at startup.
class FirebaseRemoteConfigRepository implements RemoteConfigRepository {
  FirebaseRemoteConfigRepository();

  FirebaseRemoteConfig get _rc => FirebaseRemoteConfig.instance;

  @override
  Future<void> ensureLoaded() async {
    await _rc.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 15),
        minimumFetchInterval: const Duration(hours: 1),
      ),
    );
    await _rc.setDefaults(RemoteConfigDefaults.all);
    try {
      await _rc.fetchAndActivate();
    } catch (_) {
      // Offline / first launch: defaults remain active. Never block the app
      // on Remote Config.
    }
  }

  @override
  String getString(String key, {String fallback = ''}) {
    final v = _rc.getString(key);
    if (v.isEmpty || v.contains('2.5') || v.contains('1.5')) {
      return fallback;
    }
    return v;
  }

  @override
  int getInt(String key, {int fallback = 0}) {
    final v = _rc.getInt(key);
    return v == 0 ? fallback : v;
  }

  @override
  bool getBool(String key, {bool fallback = false}) => _rc.getBool(key);

  @override
  double getDouble(String key, {double fallback = 0.0}) {
    final v = _rc.getDouble(key);
    return v == 0 ? fallback : v;
  }
}

/// Fallback used when Firebase is not configured (local dev / widget tests):
/// always returns the dev defaults.
class OfflineRemoteConfigRepository implements RemoteConfigRepository {
  @override
  Future<void> ensureLoaded() async {}

  @override
  String getString(String key, {String fallback = ''}) => switch (key) {
        RemoteConfigKeys.geminiModelName =>
          RemoteConfigDefaults.geminiModelName,
        RemoteConfigKeys.geminiImageModelName =>
          RemoteConfigDefaults.geminiImageModelName,
        _ => fallback,
      };

  @override
  int getInt(String key, {int fallback = 0}) => switch (key) {
        RemoteConfigKeys.dailyFreeLimit => RemoteConfigDefaults.dailyFreeLimit,
        RemoteConfigKeys.proLimit => RemoteConfigDefaults.proLimit,
        RemoteConfigKeys.aiMaxRetries => RemoteConfigDefaults.aiMaxRetries,
        RemoteConfigKeys.aiCacheTtlMinutes =>
          RemoteConfigDefaults.aiCacheTtlMinutes,
        _ => fallback,
      };

  @override
  bool getBool(String key, {bool fallback = false}) => fallback;

  @override
  double getDouble(String key, {double fallback = 0.0}) =>
      fallback.toDouble();
}
