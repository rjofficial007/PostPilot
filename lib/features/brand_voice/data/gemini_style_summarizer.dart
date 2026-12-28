import 'package:firebase_ai/firebase_ai.dart';

import '../../../core/ai/gemini_client.dart';
import '../../../core/error/app_exceptions.dart';
import '../domain/repositories/style_summarizer.dart';

/// Distills sample posts into a compact, directive-style summary via one
/// structured Gemini call.
class GeminiStyleSummarizer implements StyleSummarizer {
  GeminiStyleSummarizer(this._client);

  final GeminiClient _client;

  static const _system = '''
You are a brand-voice analyst. You receive several real posts by the same
creator and distill their writing style into a brief for a ghostwriter.
Analyze: personality and energy, sentence rhythm and length, vocabulary
quirks and pet phrases, emoji habits, punctuation style, formatting
patterns (line breaks, lists, caps), and hashtag style.
Output ONLY JSON: {"styleSummary": "<120–220 word brief, written as
directives, e.g. 'Uses short punchy sentences. Emojis sparingly, mostly
🚀 and 👇. Signs off with a question.'>"}
''';

  static final Schema _schema = Schema.object(
    properties: {'styleSummary': Schema.string()},
    optionalProperties: const [],
  );

  @override
  Future<String> summarize({required List<String> samplePosts}) async {
    final samples = samplePosts
        .asMap()
        .entries
        .map((e) => '--- SAMPLE ${e.key + 1} ---\n${e.value}')
        .join('\n\n');
    final decoded = await _client.generateJson(
      systemPrompt: _system,
      userPrompt: samples,
      responseSchema: _schema,
      temperature: 0.4,
      maxOutputTokens: 1024,
    );
    final summary = (decoded is Map ? decoded['styleSummary'] : null) as String?;
    if (summary == null || summary.trim().isEmpty) {
      throw const AiServiceException('Could not analyze the style.');
    }
    return summary.trim();
  }
}
