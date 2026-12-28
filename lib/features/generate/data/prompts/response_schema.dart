import 'package:firebase_ai/firebase_ai.dart';

/// Structured-output schemas. With `responseMimeType: application/json` +
/// `responseSchema`, Gemini is forced to return parseable JSON every time.
abstract final class PostSchemas {
  /// One platform post. Only "platform" is required; the model fills the
  /// fields its platform rules specify.
  static Schema get post => Schema.object(
        properties: {
          'platform': Schema.enumString(
            enumValues: ['x', 'linkedin', 'instagram', 'threads', 'facebook'],
          ),
          'singleText': Schema.string(),
          'threadTweets': Schema.array(items: Schema.string()),
          'hook': Schema.string(),
          'body': Schema.string(),
          'takeaway': Schema.string(),
          'caption': Schema.string(),
          'carouselSlides': Schema.array(items: Schema.string()),
          'message': Schema.string(),
          'hashtags': Schema.array(items: Schema.string()),
        },
        optionalProperties: [
          'singleText',
          'threadTweets',
          'hook',
          'body',
          'takeaway',
          'caption',
          'carouselSlides',
          'message',
          'hashtags',
        ],
      );

  /// `{"posts": [...]}` — the response for generate + regenerate.
  static Schema get postsResponse => Schema.object(
        properties: {'posts': Schema.array(items: post)},
        optionalProperties: const [],
      );

  /// `{"days": [{day, theme, posts}]}` — 7-day repurpose plans.
  static Schema get planResponse => Schema.object(
        properties: {
          'days': Schema.array(
            items: Schema.object(
              properties: {
                'day': Schema.integer(),
                'theme': Schema.string(),
                'posts': Schema.array(items: post),
              },
              optionalProperties: const [],
            ),
          ),
        },
        optionalProperties: const [],
      );
}
