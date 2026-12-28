import '../../../../core/error/app_exceptions.dart';
import '../../../auth/domain/entities/session.dart';
import '../entities/generation.dart';
import '../entities/post_image.dart';
import '../repositories/active_brand_voice.dart';
import '../repositories/image_generator.dart';
import 'usage_limiter.dart';

/// Generates a platform-native image for one post and counts it against
/// the daily allowance (same Remote-Config-driven limits as text posts).
class GeneratePostImageUseCase {
  GeneratePostImageUseCase(
    this._generator,
    this._limiter,
    this._brandVoice,
  );

  final ImageGenerator _generator;
  final UsageLimiter _limiter;
  final ActiveBrandVoiceProvider _brandVoice;

  Future<GeneratedImage> execute({
    required GeneratedPost post,
    required GenerateRequest request,
    required Session session,
    PostImageAspect? aspectOverride,
  }) async {
    final summary = await _brandVoice.summaryFor(session.uid);
    try {
      final image = await _generator.generate(
        PostImageJob(
          post: post,
          idea: request.idea,
          tone: request.tone,
          language: request.language,
          aspect: aspectOverride ??
              PostImageAspect.forPlatform(post.platform),
          brandVoiceSummary: summary,
        ),
      );
      // Successful image generations consume the daily allowance too.
      await _limiter.recordSuccess(session);
      return image;
    } on AppException {
      rethrow;
    }
  }
}
