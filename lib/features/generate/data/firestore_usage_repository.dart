import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../domain/repositories/usage_repository.dart';

/// Firestore-backed daily usage counters at
/// `users/{uid}/usage/{yyyy-MM-dd}` (IST day keys). Cheap single-doc reads
/// and atomic increments.
class FirestoreUsageRepository implements UsageRepository {
  FirestoreUsageRepository({FirebaseFirestore? firestore})
      : _injected = firestore;

  final FirebaseFirestore? _injected;

  FirebaseFirestore get _firestore => _injected ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _dayDoc(String uid) => _firestore
      .collection(FirestoreCollections.users)
      .doc(uid)
      .collection(FirestoreCollections.usage)
      .doc(Formatters.istDayKey());

  @override
  Future<int> getTodayCount(String uid) async {
    try {
      final snap = await _dayDoc(uid).get();
      return (snap.data()?['count'] ?? 0) as int;
    } on FirebaseException {
      return 0; // Fail open on transient Firestore issues; the counter is a
      // guardrail, not a payment wall.
    }
  }

  @override
  Future<int> incrementTodayCount(String uid) async {
    final doc = _dayDoc(uid);
    await doc.set({
      'count': FieldValue.increment(1),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    final snap = await doc.get();
    return (snap.data()?['count'] ?? 1) as int;
  }
}
