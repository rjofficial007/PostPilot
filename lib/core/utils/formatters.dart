import 'package:intl/intl.dart';

/// Formatting helpers, including the India UX set (INR, IST).
abstract final class Formatters {
  static final NumberFormat _inr =
      NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

  /// `₹4,999` style Indian grouping.
  static String inr(num amount) => _inr.format(amount);

  /// IST is UTC+5:30 — the app treats the "day" boundary for usage limits
  /// and best-time suggestions in IST regardless of device timezone.
  static DateTime istNow([DateTime? now]) =>
      (now ?? DateTime.now()).toUtc().add(const Duration(hours: 5, minutes: 30));

  /// Firestore document id for a user's daily usage counter: `2026-11-29`.
  static String istDayKey([DateTime? now]) =>
      DateFormat('yyyy-MM-dd').format(istNow(now).toUtc());

  /// Next midnight IST after [now], expressed as a UTC instant.
  static DateTime nextIstMidnight([DateTime? now]) {
    final ist = istNow(now);
    final nextIstMidnightIst =
        DateTime.utc(ist.year, ist.month, ist.day).add(const Duration(days: 1));
    return nextIstMidnightIst.subtract(const Duration(hours: 5, minutes: 30));
  }

  /// `29 Nov 2026`
  static String shortDate(DateTime dt) => DateFormat('d MMM yyyy').format(dt);

  /// `29 Nov, 7:30 PM`
  static String shortDateTime(DateTime dt) =>
      DateFormat('d MMM, h:mm a').format(dt);

  /// `Today`, `Yesterday`, `5 Dec` or `5 Dec 2025`.
  static String smartDate(DateTime dt) {
    final local = dt.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(local.year, local.month, local.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (local.year == now.year) return DateFormat('d MMM').format(local);
    return DateFormat('d MMM yyyy').format(local);
  }

  /// `2h ago`, `3d ago`, `29 Nov`.
  static String timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return shortDate(dt);
  }
}
