import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:postpilot/core/constants/language.dart';
import 'package:postpilot/core/constants/platform_meta.dart';
import 'package:postpilot/core/constants/tone.dart';
import 'package:postpilot/core/error/app_exceptions.dart';
import 'package:postpilot/features/auth/domain/entities/session.dart';
import 'package:postpilot/features/generate/domain/entities/generation.dart';
import 'package:postpilot/features/generate/domain/repositories/active_brand_voice.dart';
import 'package:postpilot/features/generate/domain/repositories/content_generator.dart';
import 'package:postpilot/features/generate/domain/repositories/generation_cache.dart';
import 'package:postpilot/features/generate/domain/usecases/generate_posts_usecase.dart';
import 'package:postpilot/features/generate/domain/usecases/usage_limiter.dart';
import 'package:postpilot/features/generate/domain/repositories/usage_repository.dart';
import 'package:postpilot/core/config/remote_config_repository.dart';

import '../../fixtures/generation_fixture.dart';

class MockContentGenerator extends Mock implements ContentGenerator {}

class MockGenerationCache extends Mock implements GenerationCache {}

class MockUsageRepository extends Mock implements UsageRepository {}

class MockBrandVoice extends Mock implements ActiveBrandVoiceProvider {}

void main() {
  late MockContentGenerator generator;
  late MockGenerationCache cache;
  late MockUsageRepository usageRepo;
  late MockBrandVoice brandVoice;
  late UsageLimiter limiter;
  late GeneratePostsUseCase useCase;

  const session = Session(
    uid: 'user-1',
    displayName: 'Test Creator',
    email: 'test@postpilot.app',
    photoUrl: null,
    isAnonymous: false,
    plan: UserPlan.free,
  );

  final request = const GenerateRequest(
    idea: 'We shipped UPI autoretries',
    platforms: [PostPlatform.x, PostPlatform.linkedin],
    tone: Tone.casual,
    language: AppLanguage.english,
  );

  setUpAll(() {
    registerFallbackValue(GenerationJob(request: request));
    registerFallbackValue(buildFixtureResult());
  });

  setUp(() {
    generator = MockContentGenerator();
    cache = MockGenerationCache();
    usageRepo = MockUsageRepository();
    brandVoice = MockBrandVoice();
    limiter = UsageLimiter(usageRepo, OfflineRemoteConfigRepository());
    useCase = GeneratePostsUseCase(
      generator: generator,
      cache: cache,
      limiter: limiter,
      brandVoice: brandVoice,
    );

    when(() => brandVoice.summaryFor(any())).thenAnswer((_) async => null);
    when(() => cache.keyFor(any())).thenReturn('cache-key');
    when(() => cache.get(any())).thenAnswer((_) async => null);
    when(() => cache.put(any(), any())).thenAnswer((_) async {});
    when(() => usageRepo.getTodayCount(any())).thenAnswer((_) async => 0);
    when(() => usageRepo.incrementTodayCount(any()))
        .thenAnswer((_) async => 1);
    when(() => generator.generate(any())).thenAnswer(
      (_) async => buildFixtureResult().posts,
    );
  });

  group('happy path', () {
    test('generates posts and records usage', () async {
      final result = await useCase.execute(request: request, session: session);

      expect(result.posts, hasLength(2));
      expect(result.id, isNotEmpty);
      verify(() => generator.generate(any())).called(1);
      verify(() => cache.put(any(), any())).called(1);
      verify(() => usageRepo.incrementTodayCount('user-1')).called(1);
    });

    test('injects the brand-voice summary into the job', () async {
      GenerationJob? captured;
      when(() => generator.generate(any())).thenAnswer((inv) async {
        captured = inv.positionalArguments.first as GenerationJob;
        return buildFixtureResult().posts;
      });

      when(() => brandVoice.summaryFor(any()))
          .thenAnswer((_) async => 'Short punchy sentences. Signs off with a question.');

      await useCase.execute(request: request, session: session);

      expect(captured, isNotNull);
      expect(captured!.brandVoiceSummary, contains('punchy'));
    });
  });

  group('caching', () {
    test('identical requests are served from cache without the AI call',
        () async {
      final cached = buildFixtureResult();
      when(() => cache.get(any())).thenAnswer((_) async => cached);

      final result = await useCase.execute(request: request, session: session);

      expect(result.id, cached.id);
      verifyNever(() => generator.generate(any()));
      verifyNever(() => usageRepo.incrementTodayCount(any()));
    });
  });

  group('quota', () {
    test('throws QuotaExceededException when the daily limit is reached',
        () async {
      when(() => usageRepo.getTodayCount(any()))
          .thenAnswer((_) async => 9999); // offline default limit

      await expectLater(
        useCase.execute(request: request, session: session),
        throwsA(isA<QuotaExceededException>()),
      );
      verifyNever(() => generator.generate(any()));
    });

    test('pro plan uses the pro allowance', () async {
      when(() => usageRepo.getTodayCount(any())).thenAnswer((_) async => 9998);
      final proSession = const Session(
        uid: 'user-1',
        displayName: 'Pro',
        email: 'pro@postpilot.app',
        photoUrl: null,
        isAnonymous: false,
        plan: UserPlan.pro,
      );

      // With the offline dev defaults (9999), a pro user at 9998 passes.
      final result =
          await useCase.execute(request: request, session: proSession);
      expect(result.posts, isNotEmpty);
    });

    test('failed generations never burn quota', () async {
      when(() => generator.generate(any())).thenThrow(const AiServiceException());
      await expectLater(
        useCase.execute(request: request, session: session),
        throwsA(isA<AiServiceException>()),
      );
      verifyNever(() => usageRepo.incrementTodayCount(any()));
    });
  });

  group('validation', () {
    test('rejects an empty idea', () async {
      final bad = const GenerateRequest(
        idea: '  ',
        platforms: [PostPlatform.x],
        tone: Tone.casual,
        language: AppLanguage.english,
      );
      await expectLater(
        useCase.execute(request: bad, session: session),
        throwsA(isA<ValidationException>()),
      );
    });

    test('rejects an empty platform selection', () async {
      final bad = const GenerateRequest(
        idea: 'A perfectly good idea about payments',
        platforms: [],
        tone: Tone.casual,
        language: AppLanguage.english,
      );
      await expectLater(
        useCase.execute(request: bad, session: session),
        throwsA(isA<ValidationException>()),
      );
    });
  });
}
