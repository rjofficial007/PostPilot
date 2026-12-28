import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/language.dart';
import '../../../core/constants/platform_meta.dart';
import '../../../core/constants/tone.dart';
import '../../../core/di/firebase_providers.dart';
import '../data/shared_prefs_settings_repository.dart';
import '../domain/entities/app_settings.dart';
import '../domain/repositories/settings_repository.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SharedPreferencesSettingsRepository(
    ref.watch(sharedPreferencesProvider),
  );
});

/// Synchronous settings — loaded once at startup in `main()`.
class SettingsController extends StateNotifier<AppSettings> {
  SettingsController(this._repo) : super(_repo.load());

  final SettingsRepository _repo;

  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
    _repo.saveThemeMode(mode);
  }

  void setTone(Tone tone) {
    state = state.copyWith(defaultTone: tone);
    _repo.saveDefaultTone(tone);
  }

  void setLanguage(AppLanguage language) {
    state = state.copyWith(defaultLanguage: language);
    _repo.saveDefaultLanguage(language);
  }

  void togglePlatform(PostPlatform platform) {
    final next = {...state.defaultPlatforms};
    if (!next.remove(platform)) next.add(platform);
    state = state.copyWith(defaultPlatforms: next);
    _repo.saveDefaultPlatforms(next);
  }

  /// Quick India UX shortcut: flip between English and Hinglish.
  void toggleHinglish() {
    final next = state.defaultLanguage == AppLanguage.hinglish
        ? AppLanguage.english
        : AppLanguage.hinglish;
    setLanguage(next);
  }
}

final settingsControllerProvider =
    StateNotifierProvider<SettingsController, AppSettings>(
  (ref) => SettingsController(ref.watch(settingsRepositoryProvider)),
);
