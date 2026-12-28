/// Subscription plan. `pro` is granted from the Firebase console (or a
/// future payments integration) — clients never promote themselves.
enum UserPlan { free, pro }

extension UserPlanX on UserPlan {
  String get key => name;

  static UserPlan fromName(String? name) =>
      name == 'pro' ? UserPlan.pro : UserPlan.free;
}

/// Domain representation of the signed-in user. Pure value object — no
/// Firebase types leak past this boundary.
class Session {
  const Session({
    required this.uid,
    required this.displayName,
    required this.email,
    required this.photoUrl,
    required this.isAnonymous,
    required this.plan,
  });

  final String uid;
  final String displayName;
  final String email;
  final String? photoUrl;
  final bool isAnonymous;
  final UserPlan plan;

  bool get isGuest => isAnonymous;

  String get shortName {
    if (displayName.trim().isNotEmpty) return displayName.trim();
    return isGuest ? 'Guest creator' : 'Creator';
  }
}
