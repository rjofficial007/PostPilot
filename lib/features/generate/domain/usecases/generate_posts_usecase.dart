import 'package:uuid/uuid.dart';

import '../../../../core/error/app_exceptions.dart';
import '../../../auth/domain/entities/session.dart';
import '../entities/generation.dart';
import '../repositories/active_brand_voice.dart';
import '../repositories/content_generator.dart';
import '../repositories/generation_cache.dart';
import 'usage_limiter.dart';

/// Orchestrates a full generation: validation → brand voice injection →
/// cache lookup → quota check → AI call → persist counters.
class GeneratePostsUseCase {
  GeneratePostsUseCase({
    required ContentGenerator generator,
    required GenerationCache cache,
    required UsageLimiter limiter,
    required ActiveBrandVoiceProvider brandVoice,
  })  : _generator = generator,
        _cache = cache,
        _limiter = limiter,
        _brandVoice = brandVoice;

  final ContentGenerator _generator;
  final GenerationCache _cache;
  final UsageLimiter _limiter;
  final ActiveBrandVoiceProvider _brandVoice;

  static const int maxIdeaLength = 12000;

  Future<GenerationResult> execute({
    required GenerateRequest request,
    required Session session,
  }) async {
    _validate(request);

    final summary = await _brandVoice.summaryFor(session.uid);
    final job = GenerationJob(request: request, brandVoiceSummary: summary);

    // Identical requests are free: cache hits bypass quota and latency.
    final key = _cache.keyFor(job);
    final cached = await _cache.get(key);
    if (cached != null) return cached;

    await _limiter.ensureWithinLimit(session);

    final posts = await _generator.generate(job);
    if (posts.isEmpty) {
      throw const AiServiceException('The AI returned no posts.');
    }

    final result = GenerationResult(
      id: const Uuid().v4(),
      request: request,
      posts: posts,
      createdAt: DateTime.now().toUtc(),
    );

    await _cache.put(key, result);
    await _limiter.recordSuccess(session);
    return result;
  }

  void _validate(GenerateRequest request) {
    if (request.idea.trim().length < 3) {
      throw const ValidationException(
        'Add a bit more detail to your idea first (at least a few words).',
      );
    }
    if (request.idea.length > maxIdeaLength) {
      throw const ValidationException(
        'Source text is too long — trim it below '
        '$maxIdeaLength characters.',
      );
    }
    if (request.platforms.isEmpty) {
      throw const ValidationException('Select at least one platform.');
    }
  }
}
