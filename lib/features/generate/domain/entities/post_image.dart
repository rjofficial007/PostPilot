import 'dart:typed_data';

import '../../../../core/constants/platform_meta.dart';

/// Standard aspect ratios supported by the image model.
enum PostImageAspect {
  square1x1('1:1'),
  portrait4x5('4:5'),
  landscape16x9('16:9');

  const PostImageAspect(this.key);

  /// Key used in prompts, UI labels and the Gemini ImageConfig mapping.
  final String key;

  static PostImageAspect fromKey(String key) => PostImageAspect.values
      .firstWhere((a) => a.key == key, orElse: () => PostImageAspect.square1x1);

  /// Platform-native feed aspect: Instagram/Facebook favour 4:5 portrait,
  /// X and LinkedIn favour 16:9 landscape, Threads is square.
  static PostImageAspect forPlatform(PostPlatform platform) => switch (
        platform) {
        PostPlatform.x => PostImageAspect.landscape16x9,
        PostPlatform.linkedin => PostImageAspect.landscape16x9,
        PostPlatform.instagram => PostImageAspect.portrait4x5,
        PostPlatform.facebook => PostImageAspect.portrait4x5,
        PostPlatform.threads => PostImageAspect.square1x1,
      };

  String get label => switch (this) {
        PostImageAspect.square1x1 => '1:1',
        PostImageAspect.portrait4x5 => '4:5',
        PostImageAspect.landscape16x9 => '16:9',
      };
}

/// A generated post image. Bytes live only for the app session — they are
/// shared/saved via the OS share sheet, never stored in Firestore (size).
class GeneratedImage {
  const GeneratedImage({
    required this.bytes,
    required this.mimeType,
    required this.aspect,
    required this.prompt,
    required this.createdAt,
  });

  final Uint8List bytes;
  final String mimeType;

  /// Aspect ratio key the image was generated with (e.g. `4:5`).
  final String aspect;
  final String prompt;
  final DateTime createdAt;

  /// Stable key for per-platform image caches in the UI.
  static String cacheKey(String platformKey, {int? planDay}) =>
      planDay == null ? platformKey : '$platformKey-d$planDay';
}
