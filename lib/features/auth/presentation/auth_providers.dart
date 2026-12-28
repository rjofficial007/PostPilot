import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/firebase_providers.dart';
import '../../../core/error/app_exceptions.dart';
import '../data/auth_repository_impl.dart';
import '../domain/entities/session.dart';
import '../domain/repositories/auth_repository.dart';

/// The active auth implementation (Firebase, or the offline fallback when
/// the project has not been configured yet).
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return ref.watch(firebaseConfiguredProvider)
      ? FirebaseAuthRepository()
      : OfflineAuthRepository();
});

/// Streamed session (null when signed out). Drives routing guards and every
/// feature's user scoping.
final sessionProvider = StreamProvider<Session?>(
  (ref) => ref.watch(authRepositoryProvider).sessionStream,
);

/// `AsyncValue<bool>` projection consumed by the router's auth guard.
final sessionSignedInProvider = Provider<AsyncValue<bool>>((ref) {
  return ref.watch(sessionProvider).whenData((session) => session != null);
});

/// Current session value (null while loading / signed out).
final currentSessionProvider = Provider<Session?>((ref) {
  return ref.watch(sessionProvider).asData?.value;
});

/// Loading state for auth actions; errors surface via [AsyncError] and are
/// shown as snackbars by the listening screens.
class AuthController extends StateNotifier<AsyncValue<void>> {
  AuthController(this._repo) : super(const AsyncData(null));

  final AuthRepository _repo;

  Future<void> signInWithGoogle() async {
    state = const AsyncLoading();
    try {
      await _repo.signInWithGoogle();
      state = const AsyncData(null);
    } on AppException catch (e, st) {
      state = AsyncError(e, st);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> signInAsGuest() async {
    state = const AsyncLoading();
    try {
      await _repo.signInAsGuest();
      state = const AsyncData(null);
    } on AppException catch (e, st) {
      state = AsyncError(e, st);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> linkGuestWithGoogle() async {
    state = const AsyncLoading();
    try {
      await _repo.linkGuestWithGoogle();
      state = const AsyncData(null);
    } on AppException catch (e, st) {
      state = AsyncError(e, st);
    } catch (e, st) {
      state = AsyncError(e, st);
    }
  }

  Future<void> signOut() async {
    await _repo.signOut();
  }
}

final authControllerProvider =
    StateNotifierProvider<AuthController, AsyncValue<void>>(
  (ref) => AuthController(ref.watch(authRepositoryProvider)),
);
