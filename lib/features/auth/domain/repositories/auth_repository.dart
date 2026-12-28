import '../entities/session.dart';

/// Contract for authentication + account lifecycle. The Gemini-era
/// implementation uses Firebase Auth with Google + anonymous providers and
/// supports linking a guest account to a Google identity.
abstract class AuthRepository {
  /// Emits the current [Session], or null when signed out. Re-emits on
  /// profile changes (plan updates, display name edits).
  Stream<Session?> get sessionStream;

  Session? get currentSession;

  /// Interactive Google sign-in. Throws [AuthCancelledException] when the
  /// user closes the account chooser.
  Future<Session> signInWithGoogle();

  /// Anonymous sign-in — lets creators try PostPilot with zero friction.
  Future<Session> signInAsGuest();

  /// Upgrades the current guest session to a Google account via
  /// [FirebaseAuth.currentUser.linkWithCredential]. Data created as a guest
  /// keeps the same uid after linking.
  Future<Session> linkGuestWithGoogle();

  Future<void> signOut();
}
