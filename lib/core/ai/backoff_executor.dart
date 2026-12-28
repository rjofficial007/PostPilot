import 'dart:async';
import 'dart:io';
import 'dart:math';

import '../error/app_exceptions.dart';

/// Classifies whether an AI call failure is transient (retry with backoff)
/// or permanent (fail immediately).
class AiErrorClassifier {
  /// Upstream throttling / transient server errors worth retrying.
  static final RegExp _retryablePattern = RegExp(
    r'429|RESOURCE_EXHAUSTED|rate.?limit|quota|UNAVAILABLE|overloaded|busy|'
    r'503|500|502|timeout|timed? ?out|deadline|connection|Empty AI response',
    caseSensitive: false,
  );

  /// Safety blocks and bad requests must not be retried.
  static final RegExp _permanentPattern = RegExp(
    r'SAFETY|blocked|PROHIBITED|INVALID_ARGUMENT|400|API key|permission',
    caseSensitive: false,
  );

  static bool isRetryable(Object error) {
    if (error is SocketException ||
        error is HttpException ||
        error is TimeoutException) {
      return true;
    }
    final text = error.toString();
    if (_permanentPattern.hasMatch(text)) return false;
    return _retryablePattern.hasMatch(text);
  }

  /// Maps a terminal failure to the right domain exception.
  static AppException toAppException(Object error) {
    final text = error.toString();
    if (_retryablePattern.hasMatch(text) &&
        !_permanentPattern.hasMatch(text)) {
      return const RateLimitException();
    }
    if (_permanentPattern.hasMatch(text)) {
      return const AiContentBlockedException();
    }
    return AiServiceException('AI service error', error);
  }
}

/// Runs [action] with exponential backoff + jitter for transient failures:
/// delays of baseDelay, 2×baseDelay, 4×baseDelay … capped at maxDelay.
class BackoffExecutor {
  BackoffExecutor({
    this.maxAttempts = 4,
    this.baseDelay = const Duration(milliseconds: 1000),
    this.maxDelay = const Duration(seconds: 10),
    this.jitter = true,
  });

  final int maxAttempts;
  final Duration baseDelay;
  final Duration maxDelay;
  final bool jitter;

  final _random = Random();

  Duration delayFor(int attempt) {
    // attempt is 1-based; first retry waits baseDelay, then 2×, 4× …
    var delay = baseDelay;
    for (var i = 1; i < attempt; i++) {
      delay = delay * 2;
    }
    if (delay > maxDelay) delay = maxDelay;
    if (jitter) {
      delay += Duration(milliseconds: _random.nextInt(250));
    }
    return delay;
  }

  Future<T> run<T>(Future<T> Function() action) async {
    Object? lastError;
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        return await action();
      } catch (error) {
        lastError = error;
        if (error is AppException) rethrow;
        if (attempt == maxAttempts || !AiErrorClassifier.isRetryable(error)) {
          throw AiErrorClassifier.toAppException(error);
        }
        await Future<void>.delayed(delayFor(attempt));
      }
    }
    // Unreachable, but keeps the analyzer happy.
    throw AiServiceException('AI service error', lastError);
  }
}
