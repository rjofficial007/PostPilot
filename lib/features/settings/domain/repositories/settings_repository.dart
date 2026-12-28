import 'package:material_ui/material_ui.dart' show ThemeMode;

import '../../../../core/constants/language.dart';
import '../../../../core/constants/platform_meta.dart';
import '../../../../core/constants/tone.dart';
import '../entities/app_settings.dart';

/// Persists user preferences. Device-local by design — settings are not
/// worth a Firestore round-trip on every launch.
abstract class SettingsRepository {
  AppSettings load();

  Future<void> saveThemeMode(ThemeMode mode);
  Future<void> saveDefaultTone(Tone tone);
  Future<void> saveDefaultLanguage(AppLanguage language);
  Future<void> saveDefaultPlatforms(Set<PostPlatform> platforms);
}
