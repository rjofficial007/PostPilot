import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:postpilot/core/config/remote_config_repository.dart';
import 'package:postpilot/core/error/app_exceptions.dart';
import 'package:postpilot/features/auth/domain/entities/session.dart';
import 'package:postpilot/features/generate/domain/repositories/usage_repository.dart';
import 'package:postpilot/features/generate/domain/usecases/usage_limiter.dart';

class MockUsageRepository extends Mock implements UsageRepository {}

class StubRemoteConfig extends Fake implements RemoteConfigRepository {
  StubRemoteConfig({this.free = 9999, this.pro = 9999});

  final int free;
  final int pro;

  @override
  int getInt(String key, {int fallback = 0}) {
    if (key == RemoteConfigKeys.dailyFreeLimit) return free;
    if (key == RemoteConfigKeys.proLimit) return pro;
    return fallback;
  }
}

void main() {
  late MockUsageRepository repo;

  const freeSession = Session(
    uid: 'u1',
    displayName: '',
    email: '',
    photoUrl: null,
    isAnonymous: false,
    plan: UserPlan.free,
  );
  const proSession = Session(
    uid: 'u1',
    displayName: '',
    email: '',
    photoUrl: null,
    isAnonymous: false,
    plan: UserPlan.pro,
  );

  setUp(() {
    repo = MockUsageRepository();
    when(() => repo.getTodayCount(any())).thenAnswer((_) async => 0);
    when(() => repo.incrementTodayCount(any())).thenAnswer((_) async => 1);
  });

  test('passes when under the free limit', () async {
    final limiter = UsageLimiter(repo, StubRemoteConfig(free: 3));
    when(() => repo.getTodayCount('u1')).thenAnswer((_) async => 2);

    await limiter.ensureWithinLimit(freeSession);
    verifyNever(() => repo.incrementTodayCount(any()));
  });

  test('throws when the free limit is exhausted', () async {
    final limiter = UsageLimiter(repo, StubRemoteConfig(free: 3));
    when(() => repo.getTodayCount('u1')).thenAnswer((_) async => 3);

    await expectLater(
      limiter.ensureWithinLimit(freeSession),
      throwsA(isA<QuotaExceededException>()),
    );
  });

  test('pro plan is checked against pro_limit', () async {
    final limiter = UsageLimiter(repo, StubRemoteConfig(free: 1, pro: 50));
    when(() => repo.getTodayCount('u1')).thenAnswer((_) async => 10);

    // Would fail under the free limit (1), passes under pro (50).
    await limiter.ensureWithinLimit(proSession);

    when(() => repo.getTodayCount('u1')).thenAnswer((_) async => 50);
    await expectLater(
      limiter.ensureWithinLimit(proSession),
      throwsA(isA<QuotaExceededException>()),
    );
  });

  test('offline dev defaults are effectively unlimited (9999)', () async {
    final limiter = UsageLimiter(repo, OfflineRemoteConfigRepository());
    when(() => repo.getTodayCount('u1')).thenAnswer((_) async => 9000);

    await limiter.ensureWithinLimit(freeSession);
    expect(limiter.limitFor(UserPlan.free), 9999);
    expect(limiter.limitFor(UserPlan.pro), 9999);
  });

  test('usageFor reports remaining allowance', () async {
    final limiter = UsageLimiter(repo, StubRemoteConfig(free: 10));
    when(() => repo.getTodayCount('u1')).thenAnswer((_) async => 4);

    final info = await limiter.usageFor(freeSession);
    expect(info.used, 4);
    expect(info.limit, 10);
    expect(info.remaining, 6);
    expect(info.exhausted, isFalse);
  });
}
