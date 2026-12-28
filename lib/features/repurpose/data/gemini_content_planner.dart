import '../../../core/ai/gemini_client.dart';
import '../../../core/error/app_exceptions.dart';
import '../../generate/data/post_parser.dart';
import '../../generate/domain/entities/plan.dart';
import '../../generate/data/prompts/response_schema.dart';
import '../domain/repositories/content_planner.dart';
import 'prompts/plan_prompt.dart';

/// Gemini implementation of the 7-day plan generator — one structured call
/// returning all 7 days.
class GeminiContentPlanner implements ContentPlanner {
  GeminiContentPlanner(this._client);

  final GeminiClient _client;

  @override
  Future<ContentPlan> createPlan(PlanRequest request) async {
    final decoded = await _client.generateJson(
      systemPrompt: planSystemPrompt(
        tone: request.tone,
        language: request.language,
        brandVoiceSummary: request.brandVoiceSummary,
      ),
      userPrompt: planUserPrompt(
        sourceText: request.sourceText,
        platforms: request.platforms.join(', '),
        sourceTitle: request.sourceTitle,
      ),
      responseSchema: PostSchemas.planResponse,
      maxOutputTokens: 16384,
      temperature: 0.9,
    );
    final plan = PostParser.parsePlan(decoded);
    if (plan.days.isEmpty) {
      throw const AiServiceException('The planner returned an empty plan.');
    }
    return plan;
  }
}
