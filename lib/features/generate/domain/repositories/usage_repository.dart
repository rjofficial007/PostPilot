import '../../../../features/auth/domain/entities/session.dart';

/// Persists per-user daily AI usage counters.
abstract class UsageRepository {
  /// Number of successful generations recorded for the current IST day.
  Future<int> getTodayCount(String uid);

  /// Atomically increments the counter; returns the new value.
  Future<int> incrementTodayCount(String uid);
}

/// Snapshot of the user's daily AI allowance.
class UsageInfo {
  const UsageInfo({
    required this.used,
    required this.limit,
    required this.plan,
    required this.resetsAt,
  });

  final int used;
  final int limit;
  final UserPlan plan;
  final DateTime resetsAt;

  int get remaining => (limit - used).clamp(0, limit);

  bool get exhausted => used >= limit;
}
