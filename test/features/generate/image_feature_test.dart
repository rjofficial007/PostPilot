import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:postpilot/core/ai/gemini_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postpilot/core/constants/language.dart';
import 'package:postpilot/core/constants/platform_meta.dart';
import 'package:postpilot/core/constants/tone.dart';
import 'package:postpilot/features/generate/data/image_response_parser.dart';
import 'package:postpilot/features/generate/data/prompts/image_prompt.dart';
import 'package:postpilot/features/generate/domain/entities/generation.dart';
import 'package:postpilot/features/generate/domain/entities/post_image.dart';
import 'package:postpilot/features/generate/domain/repositories/image_generator.dart';

GeneratedPost _post(PostPlatform platform) {
  const text = 'We shipped UPI autoretries.';
  return GeneratedPost(
    platform: platform,
    message:
        platform == PostPlatform.linkedin || platform == PostPlatform.instagram
            ? null
            : text,
    singleText: platform == PostPlatform.x ? text : null,
    hook: platform == PostPlatform.linkedin ? text : null,
    caption: platform == PostPlatform.instagram ? text : null,
  );
}

PostImageJob _job(PostPlatform platform, {String? brandVoice}) =>
    PostImageJob(
      post: _post(platform),
      idea: 'Launch announcement for UPI payment autoretries',
      tone: Tone.casual,
      language: AppLanguage.hinglish,
      aspect: PostImageAspect.forPlatform(platform),
      brandVoiceSummary: brandVoice,
    );

void main() {
  group('PostImageAspect', () {
    test('maps platform-native feed aspects', () {
      expect(
        PostImageAspect.forPlatform(PostPlatform.instagram),
        PostImageAspect.portrait4x5,
      );
      expect(
        PostImageAspect.forPlatform(PostPlatform.facebook),
        PostImageAspect.portrait4x5,
      );
      expect(
        PostImageAspect.forPlatform(PostPlatform.x),
        PostImageAspect.landscape16x9,
      );
      expect(
        PostImageAspect.forPlatform(PostPlatform.linkedin),
        PostImageAspect.landscape16x9,
      );
      expect(
        PostImageAspect.forPlatform(PostPlatform.threads),
        PostImageAspect.square1x1,
      );
    });

    test('round-trips through keys', () {
      for (final aspect in PostImageAspect.values) {
        expect(PostImageAspect.fromKey(aspect.key), aspect);
      }
    });
  });

  group('ImageResponseParser', () {
    test('extracts the first non-empty inline part', () {
      final image = ImageResponseParser.parse(
        [
          InlineDataPart.forTest(
            'image/png',
            Uint8List.fromList([1, 2, 3]),
          ),
        ],
        aspectKey: '4:5',
        prompt: 'p',
      );
      expect(image.bytes, Uint8List.fromList([1, 2, 3]));
      expect(image.mimeType, 'image/png');
      expect(image.aspect, '4:5');
    });

    test('skips empty parts and keeps the mime when present', () {
      final image = ImageResponseParser.parse(
        [
          InlineDataPart.forTest('image/png', Uint8List(0)),
          InlineDataPart.forTest(
            'image/jpeg',
            Uint8List.fromList([9]),
          ),
        ],
        aspectKey: '1:1',
        prompt: 'p',
      );
      expect(image.bytes, Uint8List.fromList([9]));
      expect(image.mimeType, 'image/jpeg');
    });

    test('defaults the mime type when the model omits it', () {
      final image = ImageResponseParser.parse(
        [InlineDataPart.forTest('', Uint8List.fromList([7]))],
        aspectKey: '16:9',
        prompt: 'p',
      );
      expect(image.mimeType, 'image/png');
    });

    test('throws a retryable empty-response error when nothing is returned',
        () {
      expect(
        () => ImageResponseParser.parse(
          const <InlineDataPart>[],
          aspectKey: '1:1',
          prompt: 'p',
        ),
        throwsA(isA<AiEmptyResponse>()),
      );
    });
  });

  group('buildImagePrompt', () {
    test('includes platform style, aspect and the post text', () {
      for (final entry in <PostPlatform, List<String>>{
        PostPlatform.x: ['X (Twitter) style', '16:9'],
        PostPlatform.linkedin: ['LinkedIn style', '16:9'],
        PostPlatform.instagram: ['Instagram style', '4:5'],
        PostPlatform.threads: ['Threads style', '1:1'],
        PostPlatform.facebook: ['Facebook style', '4:5'],
      }.entries) {
        final prompt = buildImagePrompt(_job(entry.key));

        expect(prompt, contains(entry.value[0]),
            reason: '${entry.key.label} style block missing');
        expect(prompt, contains('${entry.value[1]} aspect ratio'));
        expect(prompt, contains('UPI autoretries'),
            reason: '${entry.key.label} post text missing');
      }
      final prompt = buildImagePrompt(_job(PostPlatform.instagram));
      expect(prompt, contains('Launch announcement'));
      expect(prompt, contains('NO TEXT'));
    });

    test('adds Indian-context direction for regional languages', () {
      final prompt = buildImagePrompt(_job(PostPlatform.threads));
      expect(prompt, contains('Indian'));
    });

    test('injects the brand voice as visual mood when present', () {
      final prompt = buildImagePrompt(
        _job(PostPlatform.linkedin, brandVoice: 'Bold claims, numbers first.'),
      );
      expect(prompt, contains('Bold claims, numbers first.'));
      expect(prompt, contains('BRAND MOOD'));
    });

    test('omits the brand-voice block when absent', () {
      expect(buildImagePrompt(_job(PostPlatform.x)), isNot(contains('BRAND MOOD')));
    });

    test('caps the source context to keep prompts bounded', () {
      final job = PostImageJob(
        post: _post(PostPlatform.x),
        idea: 'x' * 5000,
        tone: Tone.witty,
        language: AppLanguage.english,
        aspect: PostImageAspect.landscape16x9,
      );
      final prompt = buildImagePrompt(job);
      expect(prompt.length, lessThan(8000));
      expect(prompt, contains('…'));
    });
  });

  group('GeneratedImage cache keys', () {
    test('plan days get distinct keys per platform', () {
      expect(GeneratedImage.cacheKey('x'), 'x');
      expect(GeneratedImage.cacheKey('x', planDay: 3), 'x-d3');
      expect(
        GeneratedImage.cacheKey('instagram', planDay: 3),
        'instagram-d3',
      );
    });
  });
}
