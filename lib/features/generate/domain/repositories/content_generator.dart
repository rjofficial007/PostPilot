import '../../../../core/constants/platform_meta.dart';
import '../entities/generation.dart';

/// Everything the AI provider needs to produce posts.
class GenerationJob {
  const GenerationJob({required this.request, this.brandVoiceSummary});

  final GenerateRequest request;

  /// Style summary distilled from the user's brand voice samples; injected
  /// into every prompt when present.
  final String? brandVoiceSummary;
}

/// Domain-level abstraction over the AI provider so Gemini can be swapped
/// for any backend (OpenAI, local model, …) without touching use cases or
/// UI. The only contract: output is always platform-native [GeneratedPost]s.
abstract class ContentGenerator {
  /// One call → one post per requested platform.
  Future<List<GeneratedPost>> generate(GenerationJob job);

  /// Fresh variant of a single post, given its previous version.
  Future<GeneratedPost> regenerate({
    required GenerationJob job,
    required PostPlatform platform,
    required GeneratedPost previous,
  });
}
