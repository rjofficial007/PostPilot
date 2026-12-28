import '../../../../core/constants/language.dart';
import '../../../../core/constants/tone.dart';
import '../entities/generation.dart';
import '../entities/post_image.dart';

/// Everything the AI provider needs to illustrate one post.
class PostImageJob {
  const PostImageJob({
    required this.post,
    required this.idea,
    required this.tone,
    required this.language,
    required this.aspect,
    this.brandVoiceSummary,
  });

  /// The post the image will accompany (its text drives the concept).
  final GeneratedPost post;

  /// The original idea / source text for extra context.
  final String idea;
  final Tone tone;
  final AppLanguage language;
  final PostImageAspect aspect;

  /// Style summary from the user's brand voice, for visual consistency.
  final String? brandVoiceSummary;
}

/// Domain-level abstraction over the image provider (Gemini image models
/// today, Imagen/others later). Same swap pattern as [ContentGenerator].
abstract class ImageGenerator {
  Future<GeneratedImage> generate(PostImageJob job);
}
