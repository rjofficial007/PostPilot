import 'package:flutter_test/flutter_test.dart';
import 'package:postpilot/core/constants/platform_meta.dart';
import 'package:postpilot/features/calendar/domain/services/best_times.dart';

void main() {
  group('BestTimes', () {
    test('has suggestions for every platform', () {
      for (final platform in PostPlatform.values) {
        expect(BestTimes.minutesFor(platform), hasLength(2),
            reason: '${platform.label} missing suggestions');
        expect(BestTimes.rationale[platform], isNotNull);
      }
    });

    test('nextOccurrences always land in the future', () {
      final from = DateTime(2026, 11, 29, 23, 0);
      for (final platform in PostPlatform.values) {
        for (final occurrence
            in BestTimes.nextOccurrences(platform, from: from)) {
          expect(occurrence.isAfter(from), isTrue,
              reason: '${platform.label} suggestion was in the past');
        }
      }
    });

    test('evening suggestions roll to tomorrow when already past', () {
      // 21:00 IST suggestion for Threads; from = 22:00 same day.
      final from = DateTime(2026, 11, 29, 22, 0);
      final occurrences = BestTimes.nextOccurrences(
        PostPlatform.threads,
        from: from,
      );
      // Both suggestions must roll over to the next day.
      expect(occurrences[0].day, 30);
      expect(occurrences[1].day, 30);
    });

    test('morning suggestions stay on the same day', () {
      final from = DateTime(2026, 11, 29, 6, 0);
      final occurrences = BestTimes.nextOccurrences(
        PostPlatform.linkedin,
        from: from,
      );
      expect(occurrences[0].day, 29); // 09:15
      expect(occurrences[0].hour, 9);
      expect(occurrences[0].minute, 15);
      expect(occurrences[1].day, 29); // 18:00
    });
  });
}
