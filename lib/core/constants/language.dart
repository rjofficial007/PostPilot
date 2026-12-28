/// Output languages. Hinglish is Hindi-English code-mixed text written in
/// Latin script — extremely common for Indian creators.
enum AppLanguage { english, hindi, gujarati, hinglish }

extension AppLanguageX on AppLanguage {
  String get label => switch (this) {
        AppLanguage.english => 'English',
        AppLanguage.hindi => 'हिन्दी (Hindi)',
        AppLanguage.gujarati => 'ગુજરાતી (Gujarati)',
        AppLanguage.hinglish => 'Hinglish',
      };

  /// Locale used for speech-to-text input.
  String get speechLocale => switch (this) {
        AppLanguage.english => 'en_IN',
        AppLanguage.hindi => 'hi_IN',
        AppLanguage.gujarati => 'gu_IN',
        AppLanguage.hinglish => 'en_IN',
      };

  String get promptDirective => switch (this) {
        AppLanguage.english =>
          'Write in clear international English.',
        AppLanguage.hindi =>
          'Write entirely in Hindi using Devanagari script. Keep common '
              'tech/startup terms in Latin script where natural.',
        AppLanguage.gujarati =>
          'Write entirely in Gujarati using Gujarati script. Keep common '
              'tech/startup terms in Latin script where natural.',
        AppLanguage.hinglish =>
          'Write in natural Hinglish: Hindi and English code-mixed, ALWAYS in '
              'Latin (Roman) script, never Devanagari. Mirror how Indian '
              'creators caption reels — e.g. "Yeh trick aajkal sab use kar '
              'rahe hain". Keep hashtags in Latin script.',
      };

  static AppLanguage fromName(String? name) => AppLanguage.values.firstWhere(
        (l) => l.name == name,
        orElse: () => AppLanguage.english,
      );
}
