import 'package:material_ui/material_ui.dart' show ThemeMode;

import '../../../../core/constants/language.dart';
import '../../../../core/constants/platform_meta.dart';
import '../../../../core/constants/tone.dart';

/// Device-local preferences (SharedPreferences). Defaults feed the
/// generate screen; theme is global.
class AppSettings {
  const AppSettings({
    required this.themeMode,
    required this.defaultTone,
    required this.defaultLanguage,
    required this.defaultPlatforms,
  });

  final ThemeMode themeMode;
  final Tone defaultTone;
  final AppLanguage defaultLanguage;
  final Set<PostPlatform> defaultPlatforms;

  static const AppSettings initial = AppSettings(
    themeMode: ThemeMode.system,
    defaultTone: Tone.casual,
    defaultLanguage: AppLanguage.english,
    defaultPlatforms: {PostPlatform.x, PostPlatform.linkedin},
  );

  AppSettings copyWith({
    ThemeMode? themeMode,
    Tone? defaultTone,
    AppLanguage? defaultLanguage,
    Set<PostPlatform>? defaultPlatforms,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      defaultTone: defaultTone ?? this.defaultTone,
      defaultLanguage: defaultLanguage ?? this.defaultLanguage,
      defaultPlatforms: defaultPlatforms ?? this.defaultPlatforms,
    );
  }
}
