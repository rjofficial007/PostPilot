import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../generate/domain/entities/generation.dart';
import '../domain/repositories/history_repository.dart';

class FirestoreHistoryRepository implements HistoryRepository {
  FirestoreHistoryRepository({FirebaseFirestore? firestore})
      : _injected = firestore;

  final FirebaseFirestore? _injected;

  FirebaseFirestore get _firestore => _injected ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _collection(String uid) =>
      _firestore
          .collection(FirestoreCollections.users)
          .doc(uid)
          .collection(FirestoreCollections.generations);

  CollectionReference<Map<String, dynamic>> _folders(String uid) => _firestore
      .collection(FirestoreCollections.users)
      .doc(uid)
      .collection(FirestoreCollections.folders);

  @override
  Stream<List<GenerationResult>> watchAll(String uid, {String? folderId}) {
    Query<Map<String, dynamic>> query = _collection(uid)
        .orderBy('createdAt', descending: true)
        .limit(200);
    if (folderId != null) {
      query = query.where('folderId', isEqualTo: folderId);
    }
    return query.snapshots().map(
          (snap) => snap.docs
              .map((doc) => GenerationResult.fromJson(_normalize(doc.id, doc.data())))
              .toList(),
        );
  }

  @override
  Future<GenerationResult?> getById(String uid, String id) async {
    final doc = await _collection(uid).doc(id).get();
    if (!doc.exists) return null;
    return GenerationResult.fromJson(_normalize(doc.id, doc.data()!));
  }

  @override
  Future<void> save(String uid, GenerationResult result) =>
      _collection(uid).doc(result.id).set({
        ...result.toJson(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  @override
  Future<void> update(String uid, GenerationResult result) =>
      _collection(uid).doc(result.id).set({
        ...result.toJson(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

  @override
  Future<void> delete(String uid, String id) =>
      _collection(uid).doc(id).delete();

  @override
  Stream<List<HistoryFolder>> watchFolders(String uid) {
    return _folders(uid).orderBy('createdAt', descending: true).snapshots().map(
          (snap) => snap.docs
              .map(
                (doc) => HistoryFolder(
                  id: doc.id,
                  name: (doc.data()['name'] ?? 'Folder') as String,
                  createdAt: _date(doc.data()['createdAt']),
                ),
              )
              .toList(),
        );
  }

  @override
  Future<void> createFolder(String uid, String name) async {
    final id = const Uuid().v4();
    await _folders(uid).doc(id).set({
      'name': name.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteFolder(String uid, String folderId) async {
    // Unassign generations in the folder, then delete the folder.
    final members =
        await _collection(uid).where('folderId', isEqualTo: folderId).get();
    final batch = _firestore.batch();
    for (final doc in members.docs) {
      batch.update(doc.reference, {'folderId': FieldValue.delete()});
    }
    batch.delete(_folders(uid).doc(folderId));
    await batch.commit();
  }

  /// Converts Firestore Timestamps to ISO strings the entity can parse and
  /// injects the doc id.
  static Map<String, dynamic> _normalize(String id, Map<String, dynamic> data) {
    final map = {'id': id, ...data};
    final createdAt = map['createdAt'];
    if (createdAt is Timestamp) {
      map['createdAt'] = createdAt.toDate().toIso8601String();
    }
    return map;
  }

  static DateTime _date(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value) ?? DateTime.now().toUtc();
    }
    return DateTime.now().toUtc();
  }
}
