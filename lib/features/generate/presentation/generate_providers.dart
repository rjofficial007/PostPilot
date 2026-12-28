import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ai/gemini_client.dart';
import '../../../core/di/firebase_providers.dart';
import '../../auth/domain/entities/session.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../brand_voice/presentation/brand_voice_providers.dart';
import '../../history/data/history_providers.dart';
import '../data/article_extractor.dart';
import '../data/firestore_usage_repository.dart';
import '../data/gemini_content_generator.dart';
import '../data/gemini_image_generator.dart';
import '../data/in_memory_generation_cache.dart';
import '../data/voice_input_service.dart';
import '../domain/repositories/content_generator.dart';
import '../domain/repositories/generation_cache.dart';
import '../domain/repositories/image_generator.dart';
import '../domain/repositories/usage_repository.dart';
import '../domain/usecases/generate_post_image_usecase.dart';
import '../domain/usecases/generate_posts_usecase.dart';
import '../domain/usecases/regenerate_post_usecase.dart';
import '../domain/usecases/save_generation_usecase.dart';
import '../domain/usecases/usage_limiter.dart';
import 'generate_controller.dart';

// ---------------------------------------------------------------------------
// AI plumbing — every seam here is swappable via Riverpod overrides.
// ---------------------------------------------------------------------------

final geminiClientProvider = Provider<GeminiClient>((ref) {
  return GeminiClient(ref.watch(remoteConfigRepositoryProvider));
});

final contentGeneratorProvider = Provider<ContentGenerator>((ref) {
  return GeminiContentGenerator(ref.watch(geminiClientProvider));
});

final usageRepositoryProvider = Provider<UsageRepository>((ref) {
  return FirestoreUsageRepository();
});

final usageLimiterProvider = Provider<UsageLimiter>((ref) {
  return UsageLimiter(
    ref.watch(usageRepositoryProvider),
    ref.watch(remoteConfigRepositoryProvider),
  );
});

final generationCacheProvider = Provider<GenerationCache>((ref) {
  return InMemoryGenerationCache(ref.watch(remoteConfigRepositoryProvider));
});

final articleExtractorProvider =
    Provider<ArticleExtractor>((ref) => ArticleExtractor());

final voiceInputServiceProvider =
    Provider<VoiceInputService>((ref) => VoiceInputService());

// ---------------------------------------------------------------------------
// Use cases
// ---------------------------------------------------------------------------

final generatePostsUseCaseProvider = Provider<GeneratePostsUseCase>((ref) {
  return GeneratePostsUseCase(
    generator: ref.watch(contentGeneratorProvider),
    cache: ref.watch(generationCacheProvider),
    limiter: ref.watch(usageLimiterProvider),
    brandVoice: ref.watch(activeBrandVoiceProvider),
  );
});

final regeneratePostUseCaseProvider = Provider<RegeneratePostUseCase>((ref) {
  return RegeneratePostUseCase(ref.watch(contentGeneratorProvider));
});

final imageGeneratorProvider = Provider<ImageGenerator>((ref) {
  return GeminiImageGenerator(ref.watch(remoteConfigRepositoryProvider));
});

final generatePostImageUseCaseProvider =
    Provider<GeneratePostImageUseCase>((ref) {
  return GeneratePostImageUseCase(
    ref.watch(imageGeneratorProvider),
    ref.watch(usageLimiterProvider),
    ref.watch(activeBrandVoiceProvider),
  );
});

final saveGenerationUseCaseProvider = Provider<SaveGenerationUseCase>((ref) {
  return SaveGenerationUseCase(ref.watch(historyRepositoryProvider));
});

// ---------------------------------------------------------------------------
// Controllers & derived state
// ---------------------------------------------------------------------------

final generateControllerProvider =
    StateNotifierProvider<GenerateController, GenerateState>(
  (ref) => GenerateController(
    generate: ref.watch(generatePostsUseCaseProvider),
    save: ref.watch(saveGenerationUseCaseProvider),
    extractor: ref.watch(articleExtractorProvider),
    ref: ref,
  ),
);

/// Today's usage snapshot for the generate screen badge. Null when signed
/// out (badge hidden).
final usageInfoProvider = FutureProvider<UsageSummary?>((ref) async {
  final session = ref.watch(currentSessionProvider);
  if (session == null) return null;
  final info = await ref.watch(usageLimiterProvider).usageFor(session);
  return UsageSummary(
    used: info.used,
    limit: info.limit,
    isPro: info.plan == UserPlan.pro,
  );
});

/// Small presentation-friendly projection.
class UsageSummary {
  const UsageSummary({
    required this.used,
    required this.limit,
    required this.isPro,
  });

  final int used;
  final int limit;
  final bool isPro;

  bool get exhausted => used >= limit;
}
