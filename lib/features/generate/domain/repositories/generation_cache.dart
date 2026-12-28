import '../entities/generation.dart';
import 'content_generator.dart';

/// Caches identical generation requests so users never pay quota (or wait)
/// twice for the same ask.
abstract class GenerationCache {
  /// Stable cache key for a job (request + brand voice + prompt version +
  /// model name).
  String keyFor(GenerationJob job);

  Future<GenerationResult?> get(String key);

  Future<void> put(String key, GenerationResult result);
}
