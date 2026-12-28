import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/language.dart';
import '../../../core/constants/platform_meta.dart';
import '../../../core/constants/tone.dart';
import '../../../core/error/app_exceptions.dart';
import '../../../core/utils/friendly_errors.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../brand_voice/presentation/brand_voice_providers.dart';
import '../../generate/data/article_extractor.dart';
import '../../generate/domain/entities/generation.dart';
import '../../generate/domain/entities/plan.dart';
import '../../history/data/history_providers.dart';
import '../../generate/presentation/generate_providers.dart'
    show articleExtractorProvider, generatePostsUseCaseProvider;
import '../data/repurpose_providers.dart';
import '../domain/repositories/content_planner.dart';
import '../domain/repositories/transcript_fetcher.dart';

enum RepurposeSource { youtube, blogText }

class RepurposeState {
  const RepurposeState({
    required this.source,
    required this.input,
    required this.platforms,
    required this.tone,
    required this.language,
    required this.working,
    required this.statusLabel,
    this.plan,
    this.createWeek = true,
    this.result,
    this.errorMessage,
  });

  final RepurposeSource source;
  final String input;
  final Set<PostPlatform> platforms;
  final Tone tone;
  final AppLanguage language;
  final bool working;
  final String statusLabel;
  final ContentPlan? plan;
  final bool createWeek;
  final GenerationResult? result;
  final String? errorMessage;

  bool get canStart =>
      !working && platforms.isNotEmpty && input.trim().isNotEmpty;

  RepurposeState copyWith({
    RepurposeSource? source,
    String? input,
    Set<PostPlatform>? platforms,
    Tone? tone,
    AppLanguage? language,
    bool? working,
    String? statusLabel,
    ContentPlan? plan,
    String? errorMessage,
    bool clearError = false,
    bool clearPlan = false,
    bool? createWeek,
    GenerationResult? result,
    bool clearResult = false,
  }) =>
      RepurposeState(
        createWeek: createWeek ?? this.createWeek,
        result: clearResult ? null : (result ?? this.result),
        source: source ?? this.source,
        input: input ?? this.input,
        platforms: platforms ?? this.platforms,
        tone: tone ?? this.tone,
        language: language ?? this.language,
        working: working ?? this.working,
        statusLabel: statusLabel ?? this.statusLabel,
        plan: clearPlan ? null : (plan ?? this.plan),
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      );
}

/// YouTube link / blog text → 7-day content plan across selected platforms.
class RepurposeController extends StateNotifier<RepurposeState> {
  RepurposeController({
    required TranscriptFetcher fetcher,
    required ContentPlanner planner,
    required ArticleExtractor extractor,
    required Ref ref,
  })  : _fetcher = fetcher,
        _planner = planner,
        _extractor = extractor,
        _ref = ref,
        super(
          const RepurposeState(
            source: RepurposeSource.blogText,
            input: '',
            platforms: {PostPlatform.x, PostPlatform.linkedin},
            tone: Tone.casual,
            language: AppLanguage.english,
            working: false,
            statusLabel: '',
          ),
        );

  final TranscriptFetcher _fetcher;
  final ContentPlanner _planner;
  final ArticleExtractor _extractor;
  final Ref _ref;

  void setSource(RepurposeSource source) => state = state.copyWith(
      source: source, clearError: true, clearPlan: true, clearResult: true);

  void setInput(String value) => state = state.copyWith(
      input: value, clearError: true, clearPlan: true, clearResult: true);

  void togglePlatform(PostPlatform platform) {
    final next = {...state.platforms};
    if (!next.remove(platform)) next.add(platform);
    state = state.copyWith(platforms: next);
  }

  void setTone(Tone tone) => state = state.copyWith(tone: tone);

  void setLanguage(AppLanguage language) =>
      state = state.copyWith(language: language);

  void setCreateWeek(bool value) => state =
      state.copyWith(createWeek: value, clearPlan: true, clearResult: true);

  Future<void> extractSource() async {
    if (state.working || state.input.trim().isEmpty) return;
    state = state.copyWith(
        working: true, statusLabel: 'Reading source…', clearError: true);
    try {
      final input = state.input.trim();
      final text = state.source == RepurposeSource.youtube
          ? await _fetcher.fetch(input)
          : _extractor.isProbablyUrl(input)
              ? await _extractor.extractFromUrl(input)
              : input;
      state = state.copyWith(
          input: text,
          source: RepurposeSource.blogText,
          working: false,
          statusLabel: '');
    } catch (e) {
      state = state.copyWith(
          working: false, statusLabel: '', errorMessage: friendlyMessage(e));
    }
  }

  Future<void> createPlan() async {
    if (!state.canStart) return;
    state = state.copyWith(
        clearError: true, clearPlan: true, clearResult: true, working: true);

    try {
      // 1. Resolve source text.
      var sourceText = '';
      String? sourceTitle;
      if (state.source == RepurposeSource.youtube) {
        state = state.copyWith(statusLabel: 'Fetching video captions…');
        sourceText = await _fetcher.fetch(state.input.trim());
      } else {
        state = state.copyWith(statusLabel: 'Reading source…');
        final input = state.input.trim();
        sourceText = _extractor.isProbablyUrl(input)
            ? await _extractor.extractFromUrl(input)
            : input;
      }
      if (sourceText.trim().length < 200) {
        throw const SourceFetchException(
          'Not enough source text to build a plan — paste a fuller article '
          'or use a video with captions.',
        );
      }

      if (!state.createWeek) {
        final session = _ref.read(currentSessionProvider);
        if (session == null) throw const AuthException('Please sign in first.');
        state = state.copyWith(statusLabel: 'Repurposing your content…');
        final result = await _ref.read(generatePostsUseCaseProvider).execute(
              request: GenerateRequest(
                  idea: sourceText,
                  platforms: state.platforms.toList(),
                  tone: state.tone,
                  language: state.language),
              session: session,
            );
        try {
          await _ref.read(historyRepositoryProvider).save(session.uid, result);
        } catch (_) {/* The result remains available if history sync fails. */}
        state = state.copyWith(working: false, statusLabel: '', result: result);
        return;
      }

      // 2. Plan.
      state = state.copyWith(statusLabel: 'Drafting your 7-day plan…');
      final session = _ref.read(currentSessionProvider);
      if (session == null) throw const AuthException('Please sign in first.');
      final summary =
          await _ref.read(activeBrandVoiceProvider).summaryFor(session.uid);

      final plan = await _planner.createPlan(
        PlanRequest(
          sourceText: sourceText,
          platforms: state.platforms.map((p) => p.key).toList(),
          tone: state.tone,
          language: state.language,
          sourceTitle: sourceTitle,
          brandVoiceSummary: summary,
        ),
      );

      state = state.copyWith(
        working: false,
        statusLabel: '',
        plan: plan,
      );

      // 3. Persist as a plan-kind history entry (fire and forget).
      final result = GenerationResult(
        id: const Uuid().v4(),
        request: GenerateRequest(
          idea: _summarizeSource(sourceText),
          platforms: state.platforms.toList(),
          tone: state.tone,
          language: state.language,
          kind: GenerationKind.plan,
          sourceTitle: sourceTitle,
        ),
        posts: plan.flattenedPosts,
        createdAt: DateTime.now().toUtc(),
      );
      try {
        await _ref.read(historyRepositoryProvider).save(session.uid, result);
      } catch (_) {
        // History save is best-effort; the plan is already on screen.
      }
    } on AppException catch (e) {
      state = state.copyWith(
        working: false,
        statusLabel: '',
        errorMessage: friendlyMessage(e),
      );
    } catch (e) {
      state = state.copyWith(
        working: false,
        statusLabel: '',
        errorMessage: friendlyMessage(e),
      );
    }
  }

  String _summarizeSource(String text) {
    final prefix = state.source == RepurposeSource.youtube
        ? 'Repurposed from YouTube'
        : 'Repurposed from blog/article';
    final snippet = text.length > 120 ? '${text.substring(0, 120)}…' : text;
    return '$prefix: $snippet';
  }
}

final repurposeControllerProvider =
    StateNotifierProvider<RepurposeController, RepurposeState>((ref) {
  return RepurposeController(
    fetcher: ref.watch(transcriptFetcherProvider),
    planner: ref.watch(contentPlannerProvider),
    extractor: ref.watch(articleExtractorProvider),
    ref: ref,
  );
});
