import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/language.dart';
import '../../../core/constants/platform_meta.dart';
import '../../../core/constants/tone.dart';
import '../domain/entities/app_settings.dart';
import '../domain/repositories/settings_repository.dart';

class SharedPreferencesSettingsRepository implements SettingsRepository {
  SharedPreferencesSettingsRepository(this._prefs);

  final SharedPreferences _prefs;

  @override
  AppSettings load() {
    final platformNames =
        _prefs.getStringList(PrefKeys.defaultPlatforms) ?? const [];
    return AppSettings(
      themeMode: ThemeMode.values.asMap()[_prefs.getInt(PrefKeys.themeMode)] ??
          AppSettings.initial.themeMode,
      defaultTone: ToneX.fromName(_prefs.getString(PrefKeys.defaultTone)),
      defaultLanguage: AppLanguageX.fromName(
        _prefs.getString(PrefKeys.defaultLanguage),
      ),
      defaultPlatforms: platformNames.isEmpty
          ? AppSettings.initial.defaultPlatforms
          : platformNames
              .map(PostPlatformX.tryFromKey)
              .whereType<PostPlatform>()
              .toSet(),
    );
  }

  @override
  Future<void> saveThemeMode(ThemeMode mode) =>
      _prefs.setInt(PrefKeys.themeMode, mode.index);

  @override
  Future<void> saveDefaultTone(Tone tone) =>
      _prefs.setString(PrefKeys.defaultTone, tone.name);

  @override
  Future<void> saveDefaultLanguage(AppLanguage language) =>
      _prefs.setString(PrefKeys.defaultLanguage, language.name);

  @override
  Future<void> saveDefaultPlatforms(Set<PostPlatform> platforms) =>
      _prefs.setStringList(
        PrefKeys.defaultPlatforms,
        platforms.map((p) => p.key).toList(),
      );
}
