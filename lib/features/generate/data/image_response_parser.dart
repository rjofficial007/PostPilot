import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';

import '../../../core/ai/gemini_client.dart';
import '../domain/entities/post_image.dart';

/// Extracts the generated image from the model's inline data parts.
/// The first part with non-empty bytes wins; text parts are ignored.
abstract final class ImageResponseParser {
  static GeneratedImage parse(
    Iterable<InlineDataPart> parts, {
    required String aspectKey,
    required String prompt,
  }) {
    for (final part in parts) {
      final Uint8List bytes = part.bytes;
      if (bytes.isNotEmpty) {
        return GeneratedImage(
          bytes: bytes,
          mimeType: part.mimeType.isEmpty ? 'image/png' : part.mimeType,
          aspect: aspectKey,
          prompt: prompt,
          createdAt: DateTime.now().toUtc(),
        );
      }
    }
    // Empty responses are usually transient — retried by the backoff
    // executor (see AiEmptyResponse).
    throw const AiEmptyResponse();
  }
}
