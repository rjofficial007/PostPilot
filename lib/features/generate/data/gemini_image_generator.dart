import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

import '../../../core/ai/backoff_executor.dart';
import '../../../core/config/remote_config_repository.dart';
import '../domain/entities/post_image.dart';
import '../domain/repositories/image_generator.dart';
import 'image_response_parser.dart';
import 'prompts/image_prompt.dart';

/// Gemini image-model implementation ([ImageGenerator]). Uses the
/// `generateContent` image modality of the Gemini Developer API backend —
/// no separate API key, protected by App Check like every other call.
///
/// Model name comes from Remote Config (`gemini_image_model_name`, default
/// `gemini-2.5-flash-image`). Swap to another image-capable model without an
/// app update; swap to a different provider by overriding one provider.
class GeminiImageGenerator implements ImageGenerator {
  GeminiImageGenerator(this._config);

  final RemoteConfigRepository _config;

  String get _modelName => _config.getString(
        RemoteConfigKeys.geminiImageModelName,
        fallback: RemoteConfigDefaults.geminiImageModelName,
      );

  int get _maxAttempts {
    final v = _config.getInt(
      RemoteConfigKeys.aiMaxRetries,
      fallback: RemoteConfigDefaults.aiMaxRetries,
    );
    return v.clamp(1, 6);
  }

  @override
  Future<GeneratedImage> generate(PostImageJob job) async {
    final prompt = buildImagePrompt(job);
    final executor = BackoffExecutor(maxAttempts: _maxAttempts);
    return executor.run(() async {
      final model = FirebaseAI.googleAI(useLimitedUseAppCheckTokens: !kDebugMode)
          .generativeModel(
        model: _modelName,
        generationConfig: GenerationConfig(
          responseModalities: const [
            ResponseModalities.text,
            ResponseModalities.image,
          ],
          imageConfig: ImageConfig(
            aspectRatio: _aspectRatio(job.aspect.key),
            imageSize: ImageSize.size1K,
          ),
        ),
      );

      final response = await model.generateContent([Content.text(prompt)]);
      return ImageResponseParser.parse(
        response.inlineDataParts,
        aspectKey: job.aspect.key,
        prompt: prompt,
      );
    });
  }

  /// Maps the domain aspect keys onto the SDK enum.
  static ImageAspectRatio _aspectRatio(String key) =>
      switch (PostImageAspect.fromKey(key)) {
        PostImageAspect.square1x1 => ImageAspectRatio.square1x1,
        PostImageAspect.portrait4x5 => ImageAspectRatio.portrait4x5,
        PostImageAspect.landscape16x9 => ImageAspectRatio.landscape16x9,
      };
}
