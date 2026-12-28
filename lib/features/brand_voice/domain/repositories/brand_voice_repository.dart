import '../entities/brand_voice.dart';

abstract class BrandVoiceRepository {
  Stream<List<BrandVoice>> watchAll(String uid);

  Future<BrandVoice?> getActive(String uid);

  Future<void> save(String uid, BrandVoice voice);

  Future<void> setActive(String uid, String voiceId, bool active);

  Future<void> delete(String uid, String voiceId);
}
