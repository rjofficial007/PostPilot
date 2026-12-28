import '../../../../core/constants/platform_meta.dart';

/// Best-time-to-post suggestions, tuned for Indian audiences (IST usage
/// peaks). Values are minutes from midnight.
abstract final class BestTimes {
  static const Map<PostPlatform, List<int>> _minutesByPlatform = {
    PostPlatform.x: [10 * 60, 19 * 60 + 30], // 10:00, 19:30
    PostPlatform.linkedin: [9 * 60 + 15, 18 * 60], // 09:15, 18:00
    PostPlatform.instagram: [12 * 60, 20 * 60], // 12:00, 20:00
    PostPlatform.threads: [11 * 60, 21 * 60], // 11:00, 21:00
    PostPlatform.facebook: [8 * 60 + 30, 20 * 60 + 30], // 08:30, 20:30
  };

  static const Map<PostPlatform, String> rationale = {
    PostPlatform.x: 'Morning scroll + evening commute peaks (IST)',
    PostPlatform.linkedin: 'Pre-work coffee and end-of-day check-ins (IST)',
    PostPlatform.instagram: 'Lunch break and prime-time leisure (IST)',
    PostPlatform.threads: 'Mid-morning chatter and late-night scroll (IST)',
    PostPlatform.facebook: 'Breakfast and family-time evenings (IST)',
  };

  static List<int> minutesFor(PostPlatform platform) =>
      _minutesByPlatform[platform] ?? const [10 * 60, 20 * 60];

  /// Next concrete occurrence for each suggestion after [from].
  static List<DateTime> nextOccurrences(
    PostPlatform platform, {
    DateTime? from,
  }) {
    final start = from ?? DateTime.now();
    return [
      for (final minutes in minutesFor(platform)) _nextAt(start, minutes),
    ];
  }

  static DateTime _nextAt(DateTime from, int minutesFromMidnight) {
    var candidate = DateTime(
      from.year,
      from.month,
      from.day,
      minutesFromMidnight ~/ 60,
      minutesFromMidnight % 60,
    );
    if (!candidate.isAfter(from)) {
      candidate = candidate.add(const Duration(days: 1));
    }
    return candidate;
  }
}
