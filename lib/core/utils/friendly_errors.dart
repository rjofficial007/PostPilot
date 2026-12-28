import 'package:flutter/foundation.dart';

import '../error/app_exceptions.dart';

/// Maps domain exceptions to short, human-friendly UI strings. Stack traces
/// and provider internals never leak to users.
String friendlyMessage(Object error) {
  if (error is QuotaExceededException) {
    return '${error.message} Resets at midnight IST.';
  }
  if (error is RateLimitException) {
    return 'The AI service is busy right now — try again in a moment.';
  }
  if (error is AiContentBlockedException) {
    return error.message;
  }
  if (error is AiServiceException) {
    if (kDebugMode && error.cause != null) {
      return 'AI Error: ${error.cause}';
    }
    return 'Something went wrong generating content. Please try again.';
  }
  if (error is AuthCancelledException) {
    return 'Sign-in cancelled.';
  }
  if (error is AuthException) {
    return error.message;
  }
  if (error is NetworkException) {
    return 'You seem offline. Check your connection and retry.';
  }
  if (error is ParseException) {
    return 'The AI returned an unexpected format. Try regenerating.';
  }
  if (error is ValidationException) {
    return error.message;
  }
  if (error is SourceFetchException) {
    return error.message;
  }
  return 'Something went wrong. Please try again.';
}
