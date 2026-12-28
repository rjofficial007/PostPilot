import '../../../../core/config/remote_config_repository.dart';
import '../../../../core/error/app_exceptions.dart';
import '../../../../core/utils/formatters.dart';
import '../../../auth/domain/entities/session.dart';
import '../repositories/usage_repository.dart';

/// Remote-Config-driven usage limiting:
///   `daily_free_limit` — allowance for `free` plan users (dev default 9999)
///   `pro_limit`        — allowance for `pro` plan users (dev default 9999)
///
/// Counters live in Firestore (`users/{uid}/usage/{yyyy-MM-dd}`) keyed to the
/// IST day, matching Indian creators' mental model of a "day".
class UsageLimiter {
  UsageLimiter(this._repository, this._config);

  final UsageRepository _repository;
  final RemoteConfigRepository _config;

  int limitFor(UserPlan plan) {
    return plan == UserPlan.pro
        ? _config.getInt(
            RemoteConfigKeys.proLimit,
            fallback: RemoteConfigDefaults.proLimit,
          )
        : _config.getInt(
            RemoteConfigKeys.dailyFreeLimit,
            fallback: RemoteConfigDefaults.dailyFreeLimit,
          );
  }

  /// Throws [QuotaExceededException] when today's allowance is spent.
  Future<void> ensureWithinLimit(Session session) async {
    final limit = limitFor(session.plan);
    final used = await _repository.getTodayCount(session.uid);
    if (used >= limit) {
      throw QuotaExceededException(
        resetsAt: Formatters.nextIstMidnight(),
        limit: limit,
      );
    }
  }

  /// Called only after a generation succeeds, so failed calls never burn
  /// the user's allowance.
  Future<void> recordSuccess(Session session) =>
      _repository.incrementTodayCount(session.uid);

  Future<UsageInfo> usageFor(Session session) async {
    final used = await _repository.getTodayCount(session.uid);
    return UsageInfo(
      used: used,
      limit: limitFor(session.plan),
      plan: session.plan,
      resetsAt: Formatters.nextIstMidnight(),
    );
  }
}
