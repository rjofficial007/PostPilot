import 'package:uuid/uuid.dart';

import '../../../../core/error/app_exceptions.dart';
import '../entities/brand_voice.dart';
import '../repositories/brand_voice_repository.dart';
import '../repositories/style_summarizer.dart';

/// Creates/updates brand voices: validates 5–10 sample posts, calls the
/// [StyleSummarizer], persists the result.
class ManageBrandVoiceUseCase {
  ManageBrandVoiceUseCase(this._repository, this._summarizer);

  final BrandVoiceRepository _repository;
  final StyleSummarizer _summarizer;

  static const int minSamples = 5;
  static const int maxSamples = 10;

  Future<BrandVoice> createOrUpdate({
    required String uid,
    required String name,
    required List<String> samples,
    BrandVoice? existing,
  }) async {
    final cleaned =
        samples.map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
    if (cleaned.length < minSamples) {
      throw ValidationException(
        'Add at least $minSamples sample posts so the AI can learn your '
        'voice (you added ${cleaned.length}).',
      );
    }
    if (cleaned.length > maxSamples) {
      throw const ValidationException(
        'Keep it to $maxSamples samples — quality over quantity.',
      );
    }
    final tooShort = cleaned.where((s) => s.length < 20).length;
    if (tooShort > 0) {
      throw ValidationException(
        '$tooShort sample(s) look too short — paste real posts, not titles.',
      );
    }

    final summary = await _summarizer.summarize(samplePosts: cleaned);
    final now = DateTime.now().toUtc();
    final voice = BrandVoice(
      id: existing?.id ?? const Uuid().v4(),
      name: name.trim().isEmpty ? 'My voice' : name.trim(),
      styleSummary: summary,
      samplePosts: cleaned,
      isActive: existing?.isActive ?? true,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    await _repository.save(uid, voice);
    return voice;
  }

  Future<void> setActive(String uid, String voiceId, bool active) =>
      _repository.setActive(uid, voiceId, active);

  Future<void> delete(String uid, String voiceId) =>
      _repository.delete(uid, voiceId);
}
