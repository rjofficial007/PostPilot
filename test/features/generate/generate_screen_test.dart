import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:postpilot/core/constants/platform_meta.dart';
import 'package:postpilot/core/di/firebase_providers.dart';
import 'package:postpilot/core/error/app_exceptions.dart';
import 'package:postpilot/features/auth/domain/entities/session.dart';
import 'package:postpilot/features/auth/presentation/auth_providers.dart';
import 'package:postpilot/features/brand_voice/presentation/brand_voice_providers.dart';
import 'package:postpilot/features/generate/domain/entities/generation.dart';
import 'package:postpilot/features/generate/domain/repositories/active_brand_voice.dart';
import 'package:postpilot/features/generate/domain/repositories/content_generator.dart';
import 'package:postpilot/features/generate/domain/repositories/generation_cache.dart';
import 'package:postpilot/features/generate/domain/usecases/generate_posts_usecase.dart';
import 'package:postpilot/features/generate/domain/usecases/usage_limiter.dart';
import 'package:postpilot/features/generate/presentation/generate_screen.dart';
import 'package:postpilot/features/generate/presentation/generate_providers.dart';
import 'package:postpilot/features/generate/presentation/result_screen.dart';
import 'package:postpilot/features/generate/presentation/widgets/result_card.dart';
import 'package:postpilot/features/generate/domain/repositories/usage_repository.dart';
import 'package:postpilot/features/history/data/history_providers.dart';
import 'package:postpilot/features/history/domain/repositories/history_repository.dart';
import 'package:postpilot/core/config/remote_config_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../fixtures/generation_fixture.dart';

// ------------------------------------------------------------------ stubs

class StubContentGenerator implements ContentGenerator {
  StubContentGenerator(this.posts, {this.error});

  final List<GeneratedPost> posts;
  final Object? error;

  @override
  Future<List<GeneratedPost>> generate(GenerationJob job) async {
    if (error != null) throw error!;
    final wanted =
        job.request.platforms.map((p) => p.key).toSet();
    return posts
        .where((post) => wanted.contains(post.platform.key))
        .toList();
  }

  @override
  Future<GeneratedPost> regenerate({
    required GenerationJob job,
    required PostPlatform platform,
    required GeneratedPost previous,
  }) async =>
      posts.first;
}

class StubCache implements GenerationCache {
  @override
  String keyFor(GenerationJob job) => 'key';
  @override
  Future<GenerationResult?> get(String key) async => null;
  @override
  Future<void> put(String key, GenerationResult result) async {}
}

class StubUsageRepository implements UsageRepository {
  @override
  Future<int> getTodayCount(String uid) async => 2;
  @override
  Future<int> incrementTodayCount(String uid) async => 3;
}

class StubBrandVoice implements ActiveBrandVoiceProvider {
  @override
  Future<String?> summaryFor(String uid) async => null;
}

class StubHistoryRepository implements HistoryRepository {
  final List<GenerationResult> saved = [];
  @override
  Future<void> save(String uid, GenerationResult result) async =>
      saved.add(result);
  @override
  Future<void> update(String uid, GenerationResult result) async {}
  @override
  Future<GenerationResult?> getById(String uid, String id) async => null;
  @override
  Future<void> delete(String uid, String id) async {}
  @override
  Stream<List<GenerationResult>> watchAll(String uid, {String? folderId}) =>
      Stream.value(const []);
  @override
  Stream<List<HistoryFolder>> watchFolders(String uid) =>
      Stream.value(const []);
  @override
  Future<void> createFolder(String uid, String name) async {}
  @override
  Future<void> deleteFolder(String uid, String folderId) async {}
}

// ------------------------------------------------------------------ helpers

Future<ProviderContainer> buildContainer({
  ContentGenerator? generator,
  HistoryRepository? history,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();

  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      firebaseInitProvider.overrideWith(
        (ref) async => const FirebaseRuntime(configured: false),
      ),
      sessionProvider.overrideWith(
        (ref) => Stream<Session?>.value(const Session(
          uid: 'user-1',
          displayName: 'Test Creator',
          email: 'test@postpilot.app',
          photoUrl: null,
          isAnonymous: false,
          plan: UserPlan.free,
        )),
      ),
      activeBrandVoiceProvider.overrideWithValue(StubBrandVoice()),
      usageRepositoryProvider.overrideWithValue(StubUsageRepository()),
      historyRepositoryProvider.overrideWithValue(
        history ?? StubHistoryRepository(),
      ),
      generatePostsUseCaseProvider.overrideWith(
        (ref) => GeneratePostsUseCase(
          generator: generator ?? StubContentGenerator(
            buildAllFixturePosts(),
          ),
          cache: StubCache(),
          limiter: UsageLimiter(
            StubUsageRepository(),
            OfflineRemoteConfigRepository(),
          ),
          brandVoice: StubBrandVoice(),
        ),
      ),
    ],
  );
  return container;
}

Widget buildApp(ProviderContainer container) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, __) => const GenerateScreen(),
      ),
      GoRoute(
        path: '/result/:id',
        builder: (context, state) => ResultScreen(
          generationId: state.pathParameters['id']!,
          initial:
              state.extra is GenerationResult ? state.extra as GenerationResult : null,
        ),
      ),
      GoRoute(
        path: '/brand-voice',
        builder: (_, __) => const Placeholder(),
      ),
    ],
  );
  return UncontrolledProviderScope(
    container: container,
    child: MaterialApp.router(routerConfig: router),
  );
}

// ------------------------------------------------------------------ tests

void main() {
  Future<void> useTallSurface(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  testWidgets('generate screen: select platform, generate, land on results',
      (tester) async {
    await useTallSurface(tester);
    final history = StubHistoryRepository();
    final container = await buildContainer(history: history);
    addTearDown(container.dispose);

    await tester.pumpWidget(buildApp(container));
    await tester.pumpAndSettle();

    // Idea input works.
    await tester.enterText(
      find.byType(TextField),
      'Launch my UPI autoretry update',
    );

    // Add Instagram to the default X + LinkedIn selection.
    await tester.tap(find.text('Instagram'));
    await tester.pump();

    // Generate.
    await tester.tap(find.text('Generate posts'));
    await tester.pump(); // start generation
    await tester.pumpAndSettle(); // complete + navigate + entrance anims

    // One card per requested platform (X, LinkedIn, Instagram).
    expect(find.byType(ResultCard), findsNWidgets(3));
    expect(find.textContaining('Everyone ships UPI'), findsOneWidget);
    expect(find.textContaining('payment success'), findsOneWidget);

    // The generation was persisted into history.
    expect(history.saved, hasLength(1));
    expect(history.saved.first.posts, hasLength(3));
  });

  testWidgets('generate screen: AI failure surfaces a friendly retry banner',
      (tester) async {
    await useTallSurface(tester);
    final container = await buildContainer(
      generator: StubContentGenerator(
        const [],
        error: const AiServiceException('boom'),
      ),
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(buildApp(container));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Some idea about launches');
    await tester.pump();
    await tester.tap(find.text('Generate posts'));
    await tester.pumpAndSettle();

    // No navigation happened; the friendly error banner is visible.
    expect(find.byType(ResultCard), findsNothing);
    expect(
      find.textContaining('Something went wrong generating content'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('generate screen: blocks generate when idea is too short',
      (tester) async {
    await useTallSurface(tester);
    final container = await buildContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(buildApp(container));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'hi');
    await tester.pump();
    await tester.tap(find.text('Generate posts'));
    await tester.pump();
    await tester.pumpAndSettle();

    // Still on the input screen — validation blocked the call.
    expect(find.byType(ResultCard), findsNothing);
    expect(find.text('Generate posts'), findsOneWidget);
  });
}
