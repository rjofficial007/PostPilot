import 'package:flutter_test/flutter_test.dart';
import 'package:postpilot/core/utils/formatters.dart';

void main() {
  group('Formatters (India UX)', () {
    test('formats INR with Indian digit grouping', () {
      expect(Formatters.inr(499), '₹499');
      expect(Formatters.inr(125000), '₹1,25,000');
      expect(Formatters.inr(4999999), '₹49,99,999');
    });

    test('IST day key rolls at midnight IST, not UTC', () {
      // 2026-11-29 19:30 UTC == 2026-11-30 01:00 IST → next day key.
      final utcEvening = DateTime.utc(2026, 11, 29, 19, 30);
      expect(Formatters.istDayKey(utcEvening), '2026-11-30');

      // 2026-11-29 18:00 UTC == 23:30 IST → same day.
      final utcBeforeMidnight =
          DateTime.utc(2026, 11, 29, 18, 0);
      expect(Formatters.istDayKey(utcBeforeMidnight), '2026-11-29');
    });

    test('nextIstMidnight is always in the future and lands at 18:30 UTC',
        () {
      final now = DateTime.utc(2026, 11, 29, 10, 0); // 15:30 IST
      final next = Formatters.nextIstMidnight(now);
      expect(next.isAfter(now), isTrue);
      expect(next.toUtc(), DateTime.utc(2026, 11, 29, 18, 30));
    });

    test('smartDate labels today and yesterday', () {
      final now = DateTime.now();
      final result =
          Formatters.smartDate(now.subtract(const Duration(days: 1)));
      expect(result, 'Yesterday');
    });

    test('timeAgo produces compact relative labels', () {
      final now = DateTime.now();
      expect(
        Formatters.timeAgo(now.subtract(const Duration(minutes: 5))),
        '5m ago',
      );
      expect(
        Formatters.timeAgo(now.subtract(const Duration(hours: 3))),
        '3h ago',
      );
    });
  });
}
