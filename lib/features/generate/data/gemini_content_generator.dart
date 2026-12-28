import '../../../core/ai/gemini_client.dart';
import '../../../core/constants/platform_meta.dart';
import '../domain/entities/generation.dart';
import '../domain/repositories/content_generator.dart';
import 'post_parser.dart';
import 'prompts/prompt_builder.dart';
import 'prompts/response_schema.dart';

/// Gemini (Gemini Developer API backend) implementation of the domain
/// [ContentGenerator] contract. Swap-friendly: use cases never see Gemini.
class GeminiContentGenerator implements ContentGenerator {
  GeminiContentGenerator(this._client);

  final GeminiClient _client;

  @override
  Future<List<GeneratedPost>> generate(GenerationJob job) async {
    final decoded = await _client.generateJson(
      systemPrompt: PromptBuilder.system(job: job),
      userPrompt: PromptBuilder.user(job),
      responseSchema: PostSchemas.postsResponse,
      maxOutputTokens: 8192,
    );
    return PostParser.parsePosts(decoded);
  }

  @override
  Future<GeneratedPost> regenerate({
    required GenerationJob job,
    required PostPlatform platform,
    required GeneratedPost previous,
  }) async {
    final decoded = await _client.generateJson(
      systemPrompt: PromptBuilder.system(job: job),
      userPrompt: PromptBuilder.regenerateUser(
        job: job,
        platform: platform,
        previous: previous,
      ),
      responseSchema: PostSchemas.postsResponse,
      maxOutputTokens: 4096,
      temperature: 1.0, // more variance for fresh variants
    );
    final posts = PostParser.parsePosts(decoded);
    if (posts.isEmpty) {
      throw const AiEmptyGenerationException();
    }
    return posts.first;
  }
}

class AiEmptyGenerationException implements Exception {
  const AiEmptyGenerationException();

  @override
  String toString() => 'AI returned an empty post';
}
