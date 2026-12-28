import '../../../../core/constants/platform_meta.dart';
import '../../domain/entities/generation.dart';
import '../../domain/repositories/content_generator.dart';
import 'facebook_prompt.dart';
import 'instagram_prompt.dart';
import 'linkedin_prompt.dart';
import 'system_prompt.dart';
import 'threads_prompt.dart';
import 'x_prompt.dart';

/// Composes the final system + user prompts from the per-platform files.
abstract final class PromptBuilder {
  static String system({
    required GenerationJob job,
  }) {
    return systemPrompt(
      language: job.request.language,
      tone: job.request.tone,
      brandVoiceSummary: job.brandVoiceSummary,
    );
  }

  static String user(GenerationJob job) {
    final request = job.request;
    final buffer = StringBuffer()
      ..writeln('IDEA / SOURCE:')
      ..writeln(request.idea.trim())
      ..writeln();

    if (request.sourceTitle != null) {
      buffer
        ..writeln('SOURCE TITLE: ${request.sourceTitle}')
        ..writeln();
    }

    buffer
      ..writeln(
        'Write exactly ONE post for EACH of these platforms: '
        '${request.platforms.map((p) => p.label).join(', ')}.',
      )
      ..writeln();

    for (final platform in request.platforms) {
      buffer.writeln(_platformRules(platform));
    }

    buffer
      ..writeln('## Output')
      ..writeln(
        'Return {"posts": [...]} with exactly ${request.platforms.length} '
        'items, one per platform listed above, each using only the fields '
        'its rules specify. Use the exact platform keys: '
        '${request.platforms.map((p) => '"${p.key}"').join(', ')}.',
      );
    return buffer.toString();
  }

  static String regenerateUser({
    required GenerationJob job,
    required PostPlatform platform,
    required GeneratedPost previous,
  }) {
    return '''
IDEA / SOURCE:
${job.request.idea.trim()}

## Task
Rewrite ONLY the ${platform.label} post. Produce a noticeably DIFFERENT
angle: new hook, new structure — same idea, same tone, same language.

Previous version to improve on (do not repeat its opening line):
${previous.primaryText}

## Output
Return {"posts": [ <exactly one post for ${platform.key}> ]}.
${_platformRules(platform)}''';
  }

  static String _platformRules(PostPlatform platform) => switch (platform) {
        PostPlatform.x => xPrompt(),
        PostPlatform.linkedin => linkedinPrompt(),
        PostPlatform.instagram => instagramPrompt(),
        PostPlatform.threads => threadsPrompt(),
        PostPlatform.facebook => facebookPrompt(),
      };
}
