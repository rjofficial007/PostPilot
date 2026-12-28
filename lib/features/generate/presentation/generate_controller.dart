import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/language.dart';
import '../../../core/constants/platform_meta.dart';
import '../../../core/constants/tone.dart';
import '../../../core/error/app_exceptions.dart';
import '../../../core/utils/friendly_errors.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../settings/presentation/settings_providers.dart';
import '../data/article_extractor.dart';
import '../domain/entities/generation.dart';
import '../domain/usecases/generate_posts_usecase.dart';
import '../domain/usecases/save_generation_usecase.dart';

enum InputMode { idea, link }

/// UI state for the generate screen.
class GenerateState {
  const GenerateState({
    required this.mode,
    required this.idea,
    required this.platforms,
    required this.tone,
    required this.language,
    required this.generating,
    this.extracting = false,
    this.result,
    this.errorMessage,
    this.listening = false,
  });

  final InputMode mode;
  final String idea;
  final Set<PostPlatform> platforms;
  final Tone tone;
  final AppLanguage language;

  final bool generating;

  /// Brief flag while a pasted URL's article text is being fetched.
  final bool extracting;

  /// Set on success — the screen listens and navigates to the result.
  final GenerationResult? result;

  final String? errorMessage;

  /// Voice dictation in progress.
  final bool listening;

  bool get canGenerate =>
      !generating &&
      !extracting &&
      platforms.isNotEmpty &&
      idea.trim().length >= 3;

  GenerateState copyWith({
    InputMode? mode,
    String? idea,
    Set<PostPlatform>? platforms,
    Tone? tone,
    AppLanguage? language,
    bool? generating,
    bool? extracting,
    GenerationResult? result,
    String? errorMessage,
    bool? listening,
    bool clearResult = false,
    bool clearError = false,
  }) {
    return GenerateState(
      mode: mode ?? this.mode,
      idea: idea ?? this.idea,
      platforms: platforms ?? this.platforms,
      tone: tone ?? this.tone,
      language: language ?? this.language,
      generating: generating ?? this.generating,
      extracting: extracting ?? this.extracting,
      result: clearResult ? null : (result ?? this.result),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      listening: listening ?? this.listening,
    );
  }
}

class GenerateController extends StateNotifier<GenerateState> {
  GenerateController({
    required GeneratePostsUseCase generate,
    required SaveGenerationUseCase save,
    required ArticleExtractor extractor,
    required Ref ref,
  })  : _generate = generate,
        _save = save,
        _extractor = extractor,
        _ref = ref,
        super(_initialState(ref));

  final GeneratePostsUseCase _generate;
  final SaveGenerationUseCase _save;
  final Ref _ref;
  final ArticleExtractor _extractor;

  static GenerateState _initialState(Ref ref) {
    final settings = ref.read(settingsControllerProvider);
    return GenerateState(
      mode: InputMode.idea,
      idea: '',
      platforms: settings.defaultPlatforms,
      tone: settings.defaultTone,
      language: settings.defaultLanguage,
      generating: false,
      extracting: false,
      listening: false,
    );
  }

  // ----------------------------------------------------------------- inputs

  void setMode(InputMode mode) => state = state.copyWith(mode: mode, clearError: true);

  void setIdea(String value) =>
      state = state.copyWith(idea: value, clearError: true);

  void appendIdea(String text) {
    if (text.isEmpty) return;
    final existing = state.idea;
    state = state.copyWith(idea: existing.isEmpty ? text : '$existing $text');
  }

  void togglePlatform(PostPlatform platform) {
    final next = {...state.platforms};
    if (!next.remove(platform)) next.add(platform);
    state = state.copyWith(platforms: next);
  }

  void setTone(Tone tone) => state = state.copyWith(tone: tone);

  void setLanguage(AppLanguage language) =>
      state = state.copyWith(language: language);

  void setListening(bool value) => state = state.copyWith(listening: value);

  void dismissError() => state = state.copyWith(clearError: true);

  // -------------------------------------------------------------- generation

  Future<void> generate() async {
    if (!state.canGenerate) return;
    state = state.copyWith(clearError: true);

    var idea = state.idea.trim();
    try {
      if (state.mode == InputMode.link) {
        state = state.copyWith(extracting: true);
        idea = await _extractor.extractFromUrl(idea);
        state = state.copyWith(extracting: false, idea: idea);
      }

      state = state.copyWith(generating: true);
      final session = _ref.read(currentSessionProvider);
      if (session == null) {
        throw const AuthException('Please sign in first.');
      }
      // (session is guaranteed by the router guard; kept for safety)

      final result = await _generate.execute(
        request: GenerateRequest(
          idea: idea,
          platforms: state.platforms.toList(),
          tone: state.tone,
          language: state.language,
        ),
        session: session,
      );

      state = state.copyWith(generating: false, result: result);

      // Persist into history without blocking navigation.
      unawaited(_saveSafely(session.uid, result));
    } on AppException catch (e) {
      // ignore: avoid_print
      print('Generate AppException: $e | Cause: ${e.cause}');
      state = state.copyWith(
        generating: false,
        extracting: false,
        errorMessage: friendlyMessage(e),
      );
    } catch (e, st) {
      // ignore: avoid_print
      print('Generate raw error: $e\n$st');
      state = state.copyWith(
        generating: false,
        extracting: false,
        errorMessage: friendlyMessage(e),
      );
    }
  }

  Future<void> _saveSafely(String uid, GenerationResult result) async {
    try {
      await _save.execute(uid, result);
    } catch (e) {
      state = state.copyWith(
        errorMessage:
            'Generated, but saving to history failed: ${friendlyMessage(e)}',
      );
    }
  }

  /// Same inputs as the last attempt — wired to the error banner's Retry.
  Future<void> retry() => generate();
}
