import 'generation.dart';

/// A 7-day repurpose plan: day themes with platform-native posts.
class ContentPlan {
  const ContentPlan({required this.days});

  final List<PlanDay> days;

  /// Flattened posts (for history persistence via [GenerationResult]).
  List<GeneratedPost> get flattenedPosts =>
      [for (final day in days) ...day.posts];
}

class PlanDay {
  const PlanDay({
    required this.day,
    required this.theme,
    required this.posts,
  });

  final int day;
  final String theme;
  final List<GeneratedPost> posts;
}
