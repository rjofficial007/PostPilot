import '../../../../core/constants/platform_meta.dart';
import '../entities/generation.dart';
import '../repositories/content_generator.dart';

/// Produces a fresh variant of one platform post.
class RegeneratePostUseCase {
  RegeneratePostUseCase(this._generator);

  final ContentGenerator _generator;

  Future<GeneratedPost> execute({
    required GenerationJob job,
    required PostPlatform platform,
    required GeneratedPost previous,
  }) {
    return _generator.regenerate(
      job: job,
      platform: platform,
      previous: previous,
    );
  }
}
