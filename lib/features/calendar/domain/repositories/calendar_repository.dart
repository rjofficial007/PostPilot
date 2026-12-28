import '../entities/scheduled_post.dart';

abstract class CalendarRepository {
  Stream<List<ScheduledPost>> watchAll(String uid);

  Future<void> save(String uid, ScheduledPost post);

  Future<void> updateStatus(String uid, String id, String statusName);

  Future<void> delete(String uid, ScheduledPost post);
}
