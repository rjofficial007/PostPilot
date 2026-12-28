import '../../../core/constants/platform_meta.dart';
import '../../../core/error/app_exceptions.dart';
import '../domain/entities/generation.dart';
import '../domain/entities/plan.dart';
import '../domain/services/tweet_splitter.dart';

/// Defensive parsing of decoded Gemini JSON into domain entities. Enforces
/// platform constraints (280-char tweets, hashtag counts) so invalid or
/// over-limit model output can never reach the UI or Firestore.
abstract final class PostParser {
  static final _splitter = const TweetSplitter();

  /// Parses `{"posts": [...]}`.
  static List<GeneratedPost> parsePosts(Object? decoded) {
    final root = _asMap(decoded, 'posts response');
    final raw = root['posts'];
    if (raw is! List || raw.isEmpty) {
      throw const ParseException('Response contained no posts.');
    }
    return raw
        .map((item) => _enforcePlatformLimits(
              GeneratedPost.fromJson(_asMap(item, 'post')),
            ))
        .toList();
  }

  /// Parses `{"days": [{day, theme, posts}]}` into a flattened plan,
  /// stamping each post with its day/theme metadata.
  static ContentPlan parsePlan(Object? decoded) {
    final root = _asMap(decoded, 'plan response');
    final rawDays = root['days'];
    if (rawDays is! List || rawDays.isEmpty) {
      throw const ParseException('Response contained no plan days.');
    }
    final days = <PlanDay>[];
    for (final dayJson in rawDays) {
      final dayMap = _asMap(dayJson, 'plan day');
      final dayNumber = (dayMap['day'] as num?)?.toInt() ?? days.length + 1;
      final theme = (dayMap['theme'] ?? '') as String;
      final posts = ((dayMap['posts'] as List?) ?? const [])
          .map((item) {
            final base = _enforcePlatformLimits(
              GeneratedPost.fromJson(_asMap(item, 'plan post')),
            );
            return GeneratedPost(
              platform: base.platform,
              singleText: base.singleText,
              threadTweets: base.threadTweets,
              hook: base.hook,
              body: base.body,
              takeaway: base.takeaway,
              caption: base.caption,
              carouselSlides: base.carouselSlides,
              message: base.message,
              hashtags: base.hashtags,
              planDay: dayNumber,
              planTheme: theme,
            );
          })
          .toList();
      days.add(
        PlanDay(
          day: dayNumber,
          theme: theme,
          posts: posts,
        ),
      );
    }
    return ContentPlan(days: days);
  }

  /// Hard-enforces per-platform limits.
  static GeneratedPost _enforcePlatformLimits(GeneratedPost post) {
    switch (post.platform) {
      case PostPlatform.x:
        var tweets = post.threadTweets ?? const <String>[];
        if (post.singleText != null) {
          final split = _splitter.split(post.singleText!);
          tweets = split.length > 1 ? split : [post.singleText!];
        }
        // Re-split any tweet that still exceeds 280.
        final enforced = <String>[];
        for (final tweet in tweets) {
          if (tweet.length <= TweetSplitter.defaultMaxLength) {
            enforced.add(tweet);
          } else {
            enforced.addAll(_splitter.split(tweet));
          }
        }
        if (enforced.isEmpty) enforced.add('');
        return GeneratedPost(
          platform: post.platform,
          singleText: enforced.length == 1 ? enforced.first : null,
          threadTweets: enforced.length > 1 ? enforced : null,
          hashtags: post.hashtags,
          planDay: post.planDay,
          planTheme: post.planTheme,
        );
      case PostPlatform.linkedin:
        return GeneratedPost(
          platform: post.platform,
          hook: post.hook,
          body: post.body,
          takeaway: post.takeaway,
          hashtags: post.hashtags.take(3).toList(),
          planDay: post.planDay,
          planTheme: post.planTheme,
        );
      case PostPlatform.instagram:
        return post; // caption limit is soft; hashtags kept as-is.
      case PostPlatform.threads:
      case PostPlatform.facebook:
        return post;
    }
  }

  static Map<String, dynamic> _asMap(Object? value, String what) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    throw ParseException('Expected $what to be a JSON object.');
  }
}
