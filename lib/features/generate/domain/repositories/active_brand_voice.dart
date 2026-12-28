/// Provides the active brand-voice style summary for a user, injected into
/// every generation prompt. Implemented by the brand_voice feature.
abstract class ActiveBrandVoiceProvider {
  /// Null when the user has no active brand voice.
  Future<String?> summaryFor(String uid);
}
