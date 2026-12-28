import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:postpilot/core/constants/platform_meta.dart';
import 'package:postpilot/core/error/app_exceptions.dart';
import 'package:postpilot/features/generate/data/post_parser.dart';
import 'package:postpilot/features/generate/domain/entities/generation.dart';

import '../../fixtures/generation_fixture.dart';

void main() {
  group('PostParser.parsePosts', () {
    test('parses one post per platform from valid JSON', () {
      final posts = PostParser.parsePosts(jsonDecode(fullPostsJson));

      expect(posts, hasLength(5));
      expect(
        posts.map((p) => p.platform).toSet(),
        PostPlatform.values.toSet(),
      );

      final x = posts.firstWhere((p) => p.platform == PostPlatform.x);
      expect(x.threadTweets, hasLength(3));
      for (final tweet in x.threadTweets!) {
        expect(tweet.length, lessThanOrEqualTo(280));
      }

      final linkedin = posts.firstWhere((p) => p.platform == PostPlatform.linkedin);
      expect(linkedin.hook, isNotEmpty);
      expect(linkedin.body, isNotEmpty);
      expect(linkedin.takeaway, isNotEmpty);
      expect(linkedin.hashtags, hasLength(3));

      final instagram =
          posts.firstWhere((p) => p.platform == PostPlatform.instagram);
      expect(instagram.caption, isNotEmpty);
      expect(instagram.hashtags, hasLength(15));
      expect(instagram.carouselSlides, hasLength(5));

      final threads = posts.firstWhere((p) => p.platform == PostPlatform.threads);
      expect(threads.message, isNotEmpty);

      final facebook = posts.firstWhere((p) => p.platform == PostPlatform.facebook);
      expect(facebook.message, isNotEmpty);
    });

    test('converts an oversized single X post into a 280-safe thread', () {
      final posts = PostParser.parsePosts(jsonDecode(oversizedSingleTweetJson));
      final x = posts.single;

      expect(x.singleText, isNull);
      expect(x.threadTweets, isNotNull);
      expect(x.threadTweets!.length, greaterThan(1));
      for (final tweet in x.threadTweets!) {
        expect(tweet.length, lessThanOrEqualTo(280));
      }
    });

    test('truncates LinkedIn hashtags to exactly 3', () {
      final json = jsonDecode(jsonEncode({
        'posts': [
          {
            'platform': 'linkedin',
            'hook': 'h',
            'body': 'b',
            'takeaway': 't',
            'hashtags': ['#a', '#b', '#c', '#d', '#e'],
          }
        ],
      }));
      final post = PostParser.parsePosts(json).single;
      expect(post.hashtags, hasLength(3));
      expect(post.hashtags, ['#a', '#b', '#c']);
    });

    test('throws ParseException on missing posts array', () {
      expect(
        () => PostParser.parsePosts({'nope': []}),
        throwsA(isA<ParseException>()),
      );
      expect(
        () => PostParser.parsePosts({'posts': []}),
        throwsA(isA<ParseException>()),
      );
    });

    test('throws ParseException on non-object input', () {
      expect(
        () => PostParser.parsePosts('not-a-map'),
        throwsA(isA<ParseException>()),
      );
    });

    test('tolerates missing optional fields', () {
      final post = PostParser.parsePosts({
        'posts': [
          {'platform': 'threads'},
        ],
      }).single;
      expect(post.platform, PostPlatform.threads);
      expect(post.message, isNull);
      expect(post.hashtags, isEmpty);
    });

    test('round-trips through toJson/fromJson', () {
      final posts = PostParser.parsePosts(jsonDecode(fullPostsJson));
      for (final post in posts) {
        final restored = GeneratedPost.fromJson(post.toJson());
        expect(restored.platform, post.platform);
        expect(restored.primaryText, post.primaryText);
        expect(restored.hashtags, post.hashtags);
      }
    });
  });

  group('PostParser.parsePlan', () {
    test('parses a 7-day plan with posts per day', () {
      final plan = PostParser.parsePlan({
        'days': [
          for (var day = 1; day <= 7; day++)
            {
              'day': day,
              'theme': 'Theme $day',
              'posts': [
                {
                  'platform': 'threads',
                  'message': 'Day $day short post',
                },
              ],
            },
        ],
      });

      expect(plan.days, hasLength(7));
      expect(plan.days.first.theme, 'Theme 1');
      expect(plan.flattenedPosts, hasLength(7));
      expect(plan.flattenedPosts.first.planDay, 1);
      expect(plan.flattenedPosts.last.planDay, 7);
    });

    test('throws ParseException when days are missing', () {
      expect(
        () => PostParser.parsePlan({'days': []}),
        throwsA(isA<ParseException>()),
      );
    });
  });
}
