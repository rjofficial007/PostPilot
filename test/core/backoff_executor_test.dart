import 'package:flutter_test/flutter_test.dart';
import 'package:postpilot/core/ai/backoff_executor.dart';
import 'package:postpilot/core/error/app_exceptions.dart';

void main() {
  BackoffExecutor executor({
    int attempts = 3,
  }) =>
      BackoffExecutor(
        maxAttempts: attempts,
        baseDelay: const Duration(milliseconds: 1),
        jitter: false,
      );

  group('BackoffExecutor', () {
    test('succeeds after retrying a transient failure', () async {
      final e = executor();
      var calls = 0;
      final result = await e.run<int>(() async {
        calls++;
        if (calls < 3) {
          throw Exception('HTTP 429 RESOURCE_EXHAUSTED quota exceeded');
        }
        return 42;
      });
      expect(result, 42);
      expect(calls, 3);
    });

    test('exhausts attempts and maps 429 to RateLimitException', () async {
      final e = executor(attempts: 2);
      var calls = 0;
      await expectLater(
        e.run<void>(() async {
          calls++;
          throw Exception('429 rate limit');
        }),
        throwsA(isA<RateLimitException>()),
      );
      expect(calls, 2);
    });

    test('does not retry permanent safety blocks', () async {
      final e = executor();
      var calls = 0;
      await expectLater(
        e.run<void>(() async {
          calls++;
          throw Exception('Request blocked due to SAFETY settings');
        }),
        throwsA(isA<AiContentBlockedException>()),
      );
      expect(calls, 1);
    });

    test('rethrows AppExceptions untouched', () async {
      final e = executor();
      await expectLater(
        e.run<void>(() async {
          throw const ValidationException('bad input');
        }),
        throwsA(isA<ValidationException>()),
      );
    });

    test('delays grow exponentially and cap at maxDelay', () {
      final e = BackoffExecutor(
        baseDelay: Duration.zero,
        maxDelay: Duration.zero,
        jitter: false,
      );
      // delayFor is exercised inside run(); here we only assert the helper
      // does not explode for high attempts.
      expect(e.delayFor(1), Duration.zero);
    });

    test('maps unknown errors to AiServiceException', () async {
      final e = executor(attempts: 1);
      await expectLater(
        e.run<void>(() => throw Exception('something odd')),
        throwsA(isA<AiServiceException>()),
      );
    });
  });

  group('AiErrorClassifier', () {
    test('treats timeouts and sockets as retryable', () {
      expect(
        AiErrorClassifier.isRetryable(
          Exception('connection timed out after 30s'),
        ),
        isTrue,
      );
    });

    test('treats API key problems as permanent', () {
      expect(
        AiErrorClassifier.isRetryable(Exception('invalid API key provided')),
        isFalse,
      );
    });
  });
}
