import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/entities/scheduled_post.dart';
import '../domain/repositories/calendar_repository.dart';

class FirestoreCalendarRepository implements CalendarRepository {
  FirestoreCalendarRepository({FirebaseFirestore? firestore})
      : _injected = firestore;

  final FirebaseFirestore? _injected;

  FirebaseFirestore get _firestore => _injected ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _collection(String uid) =>
      _firestore
          .collection(FirestoreCollections.users)
          .doc(uid)
          .collection(FirestoreCollections.calendar);

  @override
  Stream<List<ScheduledPost>> watchAll(String uid) {
    return _collection(uid)
        .orderBy('scheduledAt', descending: false)
        .limit(300)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) =>
                ScheduledPost.fromJson(_normalize(doc.id, doc.data())))
            .toList());
  }

  @override
  Future<void> save(String uid, ScheduledPost post) =>
      _collection(uid).doc(post.id).set({
        ...post.toJson(),
        'createdAt': FieldValue.serverTimestamp(),
      });

  @override
  Future<void> updateStatus(String uid, String id, String statusName) =>
      _collection(uid).doc(id).update({'status': statusName});

  @override
  Future<void> delete(String uid, ScheduledPost post) =>
      _collection(uid).doc(post.id).delete();

  static Map<String, dynamic> _normalize(
    String id,
    Map<String, dynamic> data,
  ) =>
      {'id': id, ...data};
}
