import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:rxdart/rxdart.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/error/app_exceptions.dart';
import '../domain/entities/session.dart';
import '../domain/repositories/auth_repository.dart';

/// Web OAuth client id. Defaults to the configured Firebase Web Client ID if
/// not overridden via --dart-define=GOOGLE_SERVER_CLIENT_ID=...
const String _kGoogleServerClientId = String.fromEnvironment(
  'GOOGLE_SERVER_CLIENT_ID',
  defaultValue: '674552118543-ubcb49f9hjohmsdnqect6klg318fkdh9.apps.googleusercontent.com',
);

/// Firebase-backed implementation: Google sign-in + anonymous, with account
/// linking and a merged profile stream (auth state + Firestore user doc).
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  bool _googleInitialized = false;

  @override
  Session? get currentSession => _sessionFor(_auth.currentUser);

  @override
  Stream<Session?> get sessionStream {
    return _auth.authStateChanges().switchMap((user) {
      if (user == null) return Stream<Session?>.value(null);
      final base = _sessionFor(user);
      return _firestore
          .collection(FirestoreCollections.users)
          .doc(user.uid)
          .snapshots()
          .map<Session?>(
            (doc) => doc.exists
                ? _sessionFor(user, planOverride: _planOf(doc))
                : base,
          )
          .startWith(base);
    });
  }

  @override
  Future<Session> signInWithGoogle() async {
    await _initGoogle();
    final GoogleSignInAccount account;
    try {
      account = await _googleSignIn.authenticate(scopeHint: const ['email']);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted ||
          e.code == GoogleSignInExceptionCode.uiUnavailable) {
        throw const AuthCancelledException();
      }
      throw AuthException('Google sign-in failed. ${e.description ?? ''}', e);
    }
    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw const AuthException(
        'Google returned no ID token. Pass the web OAuth client id via '
        '--dart-define=GOOGLE_SERVER_CLIENT_ID=… (see README).',
      );
    }
    final credential = GoogleAuthProvider.credential(idToken: idToken);
    return _signInWithCredential(credential);
  }

  @override
  Future<Session> signInAsGuest() async {
    try {
      final cred = await _auth.signInAnonymously();
      final user = cred.user;
      if (user == null) throw const AuthException('Guest sign-in failed.');
      await _ensureUserDoc(user);
      return _sessionFor(user);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapAuthError(e), e);
    }
  }

  @override
  Future<Session> linkGuestWithGoogle() async {
    final user = _auth.currentUser;
    if (user == null || !user.isAnonymous) {
      throw const AuthException('Sign in as a guest first to link an account.');
    }
    await _initGoogle();
    final GoogleSignInAccount account;
    try {
      account = await _googleSignIn.authenticate(scopeHint: const ['email']);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted ||
          e.code == GoogleSignInExceptionCode.uiUnavailable) {
        throw const AuthCancelledException();
      }
      throw AuthException('Google sign-in failed. ${e.description ?? ''}', e);
    }
    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw const AuthException('Google returned no ID token (see README).');
    }
    final credential = GoogleAuthProvider.credential(idToken: idToken);
    try {
      final result = await user.linkWithCredential(credential);
      final linked = result.user ?? user;
      await _ensureUserDoc(linked);
      return _sessionFor(linked);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'credential-already-in-use' && e.credential != null) {
        // The Google account already exists — sign into it instead.
        final cred = await _auth.signInWithCredential(e.credential!);
        final existing = cred.user;
        if (existing == null) throw const AuthException('Sign-in failed.');
        await _ensureUserDoc(existing);
        return _sessionFor(existing);
      }
      if (e.code == 'provider-already-linked') {
        return _sessionFor(user);
      }
      throw AuthException(_mapAuthError(e), e);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {
      // Not signed in with Google — fine.
    }
    await _auth.signOut();
  }

  // ---------------------------------------------------------------- helpers

  Future<void> _initGoogle() async {
    if (_googleInitialized) return;
    await _googleSignIn.initialize(
      serverClientId: _kGoogleServerClientId.isEmpty
          ? null
          : _kGoogleServerClientId,
    );
    _googleInitialized = true;
  }

  Future<Session> _signInWithCredential(AuthCredential credential) async {
    try {
      final cred = await _auth.signInWithCredential(credential);
      final user = cred.user;
      if (user == null) throw const AuthException('Google sign-in failed.');
      await _ensureUserDoc(user);
      return _sessionFor(user);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapAuthError(e), e);
    }
  }

  /// Creates-or-updates `users/{uid}`. `plan` is only set on first create —
  /// security rules block clients from changing it afterwards.
  Future<void> _ensureUserDoc(User user) async {
    final ref = _firestore.collection(FirestoreCollections.users).doc(user.uid);
    final profile = <String, dynamic>{
      'displayName': user.displayName ?? '',
      'email': user.email ?? '',
      'photoUrl': user.photoURL,
      'isAnonymous': user.isAnonymous,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    try {
      final snap = await ref.get();
      if (snap.exists) {
        await ref.update(profile);
      } else {
        await ref.set({
          ...profile,
          'plan': 'free',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    } on FirebaseException catch (e) {
      throw AuthException('Could not save your profile: ${e.message}', e);
    }
  }

  Session _sessionFor(User? user, {UserPlan? planOverride}) {
    if (user == null) {
      throw StateError('sessionFor called with null user');
    }
    return Session(
      uid: user.uid,
      displayName: user.displayName ?? '',
      email: user.email ?? '',
      photoUrl: user.photoURL,
      isAnonymous: user.isAnonymous,
      plan: planOverride ?? UserPlan.free,
    );
  }

  UserPlan _planOf(DocumentSnapshot<Map<String, dynamic>> doc) =>
      UserPlanX.fromName(doc.data()?['plan'] as String?);
}

/// Used when Firebase is not configured (dev before `flutterfire
/// configure`). Keeps the app launchable with a signed-out session and
/// clear errors on any auth action.
class OfflineAuthRepository implements AuthRepository {
  static const _message =
      'Firebase is not configured yet. Run `flutterfire configure` '
      '(see README) and restart the app.';

  @override
  Stream<Session?> get sessionStream => Stream<Session?>.value(null);

  @override
  Session? get currentSession => null;

  @override
  Future<Session> signInWithGoogle() async => throw const AuthException(_message);

  @override
  Future<Session> signInAsGuest() async => throw const AuthException(_message);

  @override
  Future<Session> linkGuestWithGoogle() async => throw const AuthException(_message);

  @override
  Future<void> signOut() async {}
}

String _mapAuthError(FirebaseAuthException e) {
  return switch (e.code) {
    'network-request-failed' => 'You seem offline. Check your connection.',
    'too-many-requests' => 'Too many attempts — try again in a moment.',
    'user-disabled' => 'This account has been disabled.',
    'operation-not-allowed' =>
      'Enable this sign-in method in the Firebase console first.',
    _ => 'Sign-in failed (${e.code}).',
  };
}
