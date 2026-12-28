import '../../../../core/constants/language.dart';
import '../../../../core/constants/tone.dart';

/// System prompt for the 7-day repurpose planner.
String planSystemPrompt({
  required Tone tone,
  required AppLanguage language,
  String? brandVoiceSummary,
}) {
  final buffer = StringBuffer()
    ..writeln('''
You are PostPilot's repurposing engine. You turn one long-form source
(video transcript, blog, article) into a 7-day content plan.

Rules:
- Day themes must progress: hook/announcement → deep dive → myth-bust →
  story → tips list → behind-the-scenes → recap + CTA.
- Each day gets exactly ONE post for EACH requested platform, written
  platform-natively (never copy-paste across platforms).
- Reuse the source's specifics — numbers, quotes, examples. Never invent
  statistics.
- Output ONLY valid JSON matching the provided schema.
''')
    ..writeln('TONE: ${tone.promptDirective}')
    ..writeln('LANGUAGE: ${language.promptDirective}');

  if (brandVoiceSummary != null && brandVoiceSummary.trim().isNotEmpty) {
    buffer
      ..writeln()
      ..writeln('BRAND VOICE — mirror this style in every post:')
      ..writeln(brandVoiceSummary.trim());
  }
  return buffer.toString();
}

/// User prompt with the source text and per-day structure.
String planUserPrompt({
  required String sourceText,
  required String platforms,
  required String? sourceTitle,
}) {
  return '''
SOURCE:
${sourceText.trim()}
${sourceTitle == null ? '' : '\nSOURCE TITLE: $sourceTitle'}

REQUESTED PLATFORMS: $platforms

For each day (1–7) set "day" (number), "theme" (≤ 8 words), and "posts"
using these exact platform keys: ${platforms.isEmpty ? '' : ''}
one post per requested platform per day. Follow each platform's native
format:
- "x": singleText (≤ 280 chars) or threadTweets (3–5 tweets, each ≤ 280).
- "linkedin": hook, body (120–200 words), takeaway, exactly 3 hashtags.
- "instagram": caption (≤ 200 words), exactly 15 hashtags,
  carouselSlides (4–6 slides).
- "threads": message (< 300 chars, conversational).
- "facebook": message (90–150 words, community style).
''';
}
