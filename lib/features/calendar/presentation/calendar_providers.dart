import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/platform_meta.dart';
import '../../../core/error/app_exceptions.dart';
import '../../../core/utils/friendly_errors.dart';
import '../../auth/domain/entities/session.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/calendar_providers.dart';
import '../data/notification_service.dart';
import '../domain/entities/scheduled_post.dart';
import '../domain/repositories/calendar_repository.dart';

enum CalendarTab { upcoming, all }

class CalendarState {
  const CalendarState({
    required this.items,
    required this.tab,
    required this.loading,
    this.error,
  });

  final List<ScheduledPost> items;
  final CalendarTab tab;
  final bool loading;
  final String? error;

  List<ScheduledPost> get upcoming => items
      .where((p) => p.isUpcoming)
      .toList()
    ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

  List<ScheduledPost> get past => items
      .where((p) => !p.isUpcoming)
      .toList()
    ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));

  CalendarState copyWith({
    List<ScheduledPost>? items,
    CalendarTab? tab,
    bool? loading,
    String? error,
    bool clearError = false,
  }) =>
      CalendarState(
        items: items ?? this.items,
        tab: tab ?? this.tab,
        loading: loading ?? this.loading,
        error: clearError ? null : (error ?? this.error),
      );
}

/// Schedules drafts + reminders. The controller owns both Firestore
/// persistence and the local-notification integration so the UI stays dumb.
class CalendarController extends StateNotifier<CalendarState> {
  CalendarController(
    this._repository,
    this._notifications, {
    required Session? Function() sessionLookup,
  })  : _sessionLookup = sessionLookup,
        super(
          const CalendarState(
            items: [],
            tab: CalendarTab.upcoming,
            loading: false,
          ),
        );

  final CalendarRepository _repository;
  final NotificationService _notifications;
  final Session? Function() _sessionLookup;
  StreamSubscription<List<ScheduledPost>>? _subscription;

  @visibleForTesting
  Session? get debugSession => _sessionLookup();

  void setTab(CalendarTab tab) => state = state.copyWith(tab: tab);

  void watch() {
    final session = _sessionLookup();
    if (session == null) return;
    _subscription?.cancel();
    state = state.copyWith(loading: true, clearError: true);
    _subscription = _repository.watchAll(session.uid).listen(
      (items) {
        state = state.copyWith(items: items, loading: false);
      },
      onError: (Object e) {
        state = state.copyWith(loading: false, error: friendlyMessage(e));
      },
    );
  }

  /// Creates the event and (optionally) its reminder notification.
  Future<bool> schedule({
    required PostPlatform platform,
    required String title,
    required String body,
    required DateTime scheduledAt,
    required bool notify,
    String? generationId,
  }) async {
    final session = _sessionLookup();
    if (session == null) {
      state = state.copyWith(error: 'Sign in first.');
      return false;
    }
    final post = ScheduledPost(
      id: const Uuid().v4(),
      platform: platform,
      title: title.trim().isEmpty ? 'Post to ${platform.label}' : title.trim(),
      body: body,
      scheduledAt: scheduledAt,
      notify: notify,
      generationId: generationId,
      createdAt: DateTime.now().toUtc(),
    );
    try {
      await _repository.save(session.uid, post);
      if (notify) {
        await _notifications.requestPermission();
        await _notifications.schedule(
          id: NotificationService.idFor(post.id),
          title: 'Post to ${platform.label}',
          body: title.length > 90 ? '${title.substring(0, 90)}…' : title,
          when: scheduledAt,
        );
      }
      return true;
    } on AppException catch (e) {
      state = state.copyWith(error: friendlyMessage(e));
      return false;
    } catch (e) {
      state = state.copyWith(error: friendlyMessage(e));
      return false;
    }
  }

  Future<void> markPublished(ScheduledPost post) async {
    final session = _sessionLookup();
    if (session == null) return;
    await _repository.updateStatus(session.uid, post.id, 'published');
    await _notifications.cancel(NotificationService.idFor(post.id));
  }

  Future<void> cancelEvent(ScheduledPost post) async {
    final session = _sessionLookup();
    if (session == null) return;
    await _repository.updateStatus(session.uid, post.id, 'cancelled');
    await _notifications.cancel(NotificationService.idFor(post.id));
  }

  Future<void> deleteEvent(ScheduledPost post) async {
    final session = _sessionLookup();
    if (session == null) return;
    await _repository.delete(session.uid, post);
    await _notifications.cancel(NotificationService.idFor(post.id));
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

final calendarControllerProvider =
    StateNotifierProvider<CalendarController, CalendarState>((ref) {
  return CalendarController(
    ref.watch(calendarRepositoryProvider),
    NotificationService.instance,
    sessionLookup: () => ref.read(currentSessionProvider),
  )..watch();
});
