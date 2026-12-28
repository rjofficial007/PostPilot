/// Firestore collection paths. Everything lives under `users/{uid}` so
/// security rules can enforce ownership with a single matcher.
abstract final class FirestoreCollections {
  static const users = 'users';
  static const String brandVoice = 'brand_voice';
  static const String generations = 'generations';
  static const String folders = 'folders';
  static const String calendar = 'calendar';
  static const String usage = 'usage';
}

/// Storage keys used by the local settings repository.
abstract final class PrefKeys {
  static const themeMode = 'settings.themeMode';
  static const defaultTone = 'settings.defaultTone';
  static const defaultLanguage = 'settings.defaultLanguage';
  static const defaultPlatforms = 'settings.defaultPlatforms';
  static const hinglishPreferred = 'settings.hinglishPreferred';
}

/// Notification channel for content-calendar reminders.
abstract final class NotificationChannels {
  static const remindersId = 'postpilot_reminders';
  static const remindersName = 'Post reminders';
  static const remindersDescription =
      'Reminders to publish your scheduled posts.';
}

/// Bumped whenever prompt wording changes — used to invalidate the
/// generation cache.
const String kPromptVersion = 'v1';
