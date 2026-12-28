/// Base class for all domain-level exceptions thrown by PostPilot.
/// Presentation layers map these to friendly messages via `friendlyMessage()`.
sealed class AppException implements Exception {
  const AppException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => '$runtimeType: $message';
}

/// Sign-in failures (bad config, network, provider errors).
class AuthException extends AppException {
  const AuthException(super.message, [super.cause]);
}

/// User closed the Google account chooser.
class AuthCancelledException extends AppException {
  const AuthCancelledException() : super('Sign-in cancelled');
}

/// No connectivity or the upstream call could not be reached.
class NetworkException extends AppException {
  const NetworkException([super.message = 'Network unavailable', super.cause]);
}

/// The user has consumed their daily AI allowance.
class QuotaExceededException extends AppException {
  QuotaExceededException({required this.resetsAt, required this.limit})
      : super("You've used your daily limit of $limit generations.");

  final DateTime resetsAt;
  final int limit;
}

/// Gemini/HTTP 429-ish upstream throttling that persisted after retries.
class RateLimitException extends AppException {
  const RateLimitException(
      [super.message = 'AI service is busy right now']);
}

/// Any other AI backend failure.
class AiServiceException extends AppException {
  const AiServiceException([super.message = 'AI service error', super.cause]);
}

/// The model refused or safety-blocked the request.
class AiContentBlockedException extends AppException {
  const AiContentBlockedException([
    super.message = 'The AI declined this request. Try rephrasing your idea.',
  ]);
}

/// Gemini returned something we could not parse into the schema.
class ParseException extends AppException {
  const ParseException([super.message = 'Unexpected AI response format',
      super.cause]);
}

/// Failures while extracting text from a YouTube link / article URL.
class SourceFetchException extends AppException {
  const SourceFetchException(super.message, [super.cause]);
}

/// Input failed validation (empty idea, no platforms selected, ...).
class ValidationException extends AppException {
  const ValidationException(super.message);
}

/// Local notification scheduling failed.
class NotificationException extends AppException {
  const NotificationException(super.message, [super.cause]);
}
