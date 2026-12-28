import '../../../../core/constants/language.dart';
import '../../../../core/constants/platform_meta.dart';
import '../../../../core/constants/tone.dart';
import '../../domain/repositories/image_generator.dart';

/// Prompt builder for post images. Kept separate from the text prompts —
/// image models need visual art direction, not copywriting rules.
String buildImagePrompt(PostImageJob job) {
  final post = job.post;
  final platform = post.platform;

  final buffer = StringBuffer()
    ..writeln(_visualBrief(job))
    ..writeln()
    ..writeln('POST TEXT TO ILLUSTRATE:')
    ..writeln(post.primaryText.trim())
    ..writeln()
    ..writeln('ORIGINAL IDEA / SOURCE:')
    ..writeln(job.idea.trim().length > 1500
        ? '${job.idea.trim().substring(0, 1500)}…'
        : job.idea.trim())
    ..writeln()
    ..writeln(_platformStyle(platform))
    ..writeln('FORMAT: single image, ${job.aspect.key} aspect ratio, '
        'native ${platform.label} feed quality.')
    ..writeln('NO TEXT in the image: no words, letters, numbers, captions, '
        'watermarks or logos. Convey the message visually.');

  if (job.brandVoiceSummary != null &&
      job.brandVoiceSummary!.trim().isNotEmpty) {
    buffer
      ..writeln()
      ..writeln('BRAND MOOD — match this personality visually:')
      ..writeln(job.brandVoiceSummary!.trim());
  }
  return buffer.toString();
}

String _visualBrief(PostImageJob job) {
  final energy = switch (job.tone) {
    Tone.professional => 'clean, editorial, premium; restrained palette',
    Tone.witty => 'playful, bright, slightly surreal visual pun energy',
    Tone.storytelling => 'cinematic, warm light, narrative scene',
    Tone.casual => 'friendly, lifestyle, natural light, relatable',
  };
  final audience = switch (job.language) {
    AppLanguage.hindi ||
    AppLanguage.gujarati ||
    AppLanguage.hinglish =>
      'Relatable modern Indian context where people/settings appear — Indian '
          'streets, offices, homes, fashion — authentic, never stereotyped.',
    AppLanguage.english => 'Internationally relatable context.',
  };
  return '''
Create one scroll-stopping social media illustration.

VISUAL ENERGY: $energy.
CONTEXT: $audience
Style: high-quality editorial photography or premium flat-illustration hybrid,
soft depth, uncluttered focal subject, room for feed cropping.''';
}

String _platformStyle(PostPlatform platform) => switch (platform) {
      PostPlatform.x =>
        'X (Twitter) style: bold single focal subject, reads instantly in a '
            'fast timeline, high contrast, minimal background detail.',
      PostPlatform.linkedin =>
        'LinkedIn style: professional and aspirational — workplace, product '
            'UI, charts-as-metaphor or founder moment; muted premium palette.',
      PostPlatform.instagram =>
        'Instagram style: vibrant, aesthetic, texture-rich; carousel-cover '
            'energy that makes users stop and save.',
      PostPlatform.threads =>
        'Threads style: casual, intimate, meme-adjacent simplicity — one '
            'clever visual idea, uncluttered.',
      PostPlatform.facebook =>
        'Facebook style: warm community feel — people, sharing, everyday '
            'Indian life moments; inviting and friendly.',
    };
