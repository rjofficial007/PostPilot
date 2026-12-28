import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../generate/presentation/generate_providers.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../generate/domain/repositories/active_brand_voice.dart';
import '../data/firestore_brand_voice_repository.dart';
import '../data/gemini_style_summarizer.dart';
import '../domain/entities/brand_voice.dart';
import '../domain/repositories/brand_voice_repository.dart';
import '../domain/repositories/style_summarizer.dart';
import '../domain/usecases/manage_brand_voice_usecase.dart';

final brandVoiceRepositoryProvider = Provider<BrandVoiceRepository>((ref) {
  return FirestoreBrandVoiceRepository();
});

final styleSummarizerProvider = Provider<StyleSummarizer>((ref) {
  return GeminiStyleSummarizer(ref.watch(geminiClientProvider));
});

final manageBrandVoiceUseCaseProvider = Provider<ManageBrandVoiceUseCase>(
  (ref) => ManageBrandVoiceUseCase(
    ref.watch(brandVoiceRepositoryProvider),
    ref.watch(styleSummarizerProvider),
  ),
);

/// Exposes the active style summary to the generate feature through the
/// domain interface — no cross-feature coupling beyond the contract.
class _ActiveBrandVoiceAdapter implements ActiveBrandVoiceProvider {
  _ActiveBrandVoiceAdapter(this._repository);

  final BrandVoiceRepository _repository;

  @override
  Future<String?> summaryFor(String uid) async {
    final voice = await _repository.getActive(uid);
    final summary = voice?.styleSummary;
    return (summary == null || summary.isEmpty) ? null : summary;
  }
}

final activeBrandVoiceProvider = Provider<ActiveBrandVoiceProvider>(
  (ref) => _ActiveBrandVoiceAdapter(ref.watch(brandVoiceRepositoryProvider)),
);

/// Live list of the user's brand voices.
final brandVoiceListProvider = StreamProvider<List<BrandVoice>>((ref) {
  final session = ref.watch(currentSessionProvider);
  if (session == null) return Stream.value(const <BrandVoice>[]);
  return ref.watch(brandVoiceRepositoryProvider).watchAll(session.uid);
});

/// Convenience stream for the generate screen's status chip.
final activeBrandVoiceSummaryProvider = FutureProvider<String?>((ref) async {
  final session = ref.watch(currentSessionProvider);
  if (session == null) return null;
  return ref.watch(activeBrandVoiceProvider).summaryFor(session.uid);
});

/// UI state for brand-voice mutations.
class BrandVoiceState {
  const BrandVoiceState({
    this.busy = false,
    this.error,
    this.lastSaved,
  });

  final bool busy;
  final String? error;
  final BrandVoice? lastSaved;

  BrandVoiceState copyWith({
    bool? busy,
    String? error,
    BrandVoice? lastSaved,
  }) =>
      BrandVoiceState(
        busy: busy ?? this.busy,
        error: error,
        lastSaved: lastSaved ?? this.lastSaved,
      );
}

class BrandVoiceController extends StateNotifier<BrandVoiceState> {
  BrandVoiceController(this._useCase) : super(const BrandVoiceState());

  final ManageBrandVoiceUseCase _useCase;

  Future<bool> createOrUpdate({
    required String uid,
    required String name,
    required List<String> samples,
    BrandVoice? existing,
  }) async {
    state = state.copyWith(busy: true, error: null);
    try {
      final voice = await _useCase.createOrUpdate(
        uid: uid,
        name: name,
        samples: samples,
        existing: existing,
      );
      state = state.copyWith(busy: false, lastSaved: voice);
      return true;
    } catch (e) {
      state = state.copyWith(busy: false, error: e.toString());
      return false;
    }
  }

  Future<void> setActive(String uid, String voiceId, bool active) async {
    await _useCase.setActive(uid, voiceId, active);
  }

  Future<void> delete(String uid, String voiceId) async {
    await _useCase.delete(uid, voiceId);
  }
}

final brandVoiceControllerProvider =
    StateNotifierProvider<BrandVoiceController, BrandVoiceState>(
  (ref) => BrandVoiceController(ref.watch(manageBrandVoiceUseCaseProvider)),
);
