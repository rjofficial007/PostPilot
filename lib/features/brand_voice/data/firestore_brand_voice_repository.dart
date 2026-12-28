import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/entities/brand_voice.dart';
import '../domain/repositories/brand_voice_repository.dart';

class FirestoreBrandVoiceRepository implements BrandVoiceRepository {
  FirestoreBrandVoiceRepository({FirebaseFirestore? firestore})
      : _injected = firestore;

  final FirebaseFirestore? _injected;

  FirebaseFirestore get _firestore => _injected ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _collection(String uid) =>
      _firestore
          .collection(FirestoreCollections.users)
          .doc(uid)
          .collection(FirestoreCollections.brandVoice);

  @override
  Stream<List<BrandVoice>> watchAll(String uid) {
    return _collection(uid)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => BrandVoice.fromJson(_withId(doc)))
            .toList());
  }

  @override
  Future<BrandVoice?> getActive(String uid) async {
    final snap = await _collection(uid)
        .where('isActive', isEqualTo: true)
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return null;
    return BrandVoice.fromJson(_withId(snap.docs.first));
  }

  @override
  Future<void> save(String uid, BrandVoice voice) async {
    await _collection(uid)
        .doc(voice.id)
        .set(voice.toJson(), SetOptions(merge: true));
  }

  @override
  Future<void> setActive(String uid, String voiceId, bool active) async {
    await _collection(uid).doc(voiceId).update({'isActive': active});
  }

  @override
  Future<void> delete(String uid, String voiceId) async {
    await _collection(uid).doc(voiceId).delete();
  }

  static Map<String, dynamic> _withId(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) =>
      {'id': doc.id, ...doc.data()};
}
