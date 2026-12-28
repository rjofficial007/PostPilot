import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:postpilot/features/auth/presentation/auth_providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postpilot/features/generate/domain/entities/plan.dart';
import 'package:postpilot/features/generate/domain/entities/generation.dart';
import 'package:postpilot/features/generate/presentation/generate_providers.dart';
import 'package:postpilot/features/repurpose/domain/repositories/content_planner.dart';
import 'package:postpilot/features/repurpose/domain/repositories/transcript_fetcher.dart';
import 'package:postpilot/features/repurpose/presentation/repurpose_controller.dart';
import '../generate/generate_screen_test.dart' as fixtures;
import '../../fixtures/generation_fixture.dart';

class _Transcript implements TranscriptFetcher {
  @override
  Future<String> fetch(String url) async =>
      List.filled(15, 'Useful original source text.').join(' ');
}

class _Planner implements ContentPlanner {
  @override
  Future<ContentPlan> createPlan(PlanRequest request) async =>
      ContentPlan(days: [
        for (var i = 1; i <= 7; i++)
          PlanDay(
              day: i,
              theme: 'Day $i',
              posts: [buildAllFixturePosts().first.copyWith(planDay: i)])
      ]);
}

void main() {
  Future<(ProviderContainer, ProviderContainer, fixtures.StubHistoryRepository)>
      setup() async {
    final history = fixtures.StubHistoryRepository();
    final parent = await fixtures.buildContainer(history: history);
    final child = ProviderContainer(parent: parent, overrides: [
      repurposeControllerProvider.overrideWith((ref) => RepurposeController(
          fetcher: _Transcript(),
          planner: _Planner(),
          extractor: ref.read(articleExtractorProvider),
          ref: ref))
    ]);
    await parent.read(sessionProvider.future);
    addTearDown(child.dispose);
    addTearDown(parent.dispose);
    return (parent, child, history);
  }

  test('extract resolves a YouTube source into reusable text', () async {
    final (_, container, _) = await setup();
    final c = container.read(repurposeControllerProvider.notifier);
    c.setSource(RepurposeSource.youtube);
    c.setInput('https://youtu.be/test-video');
    await c.extractSource();
    final state = container.read(repurposeControllerProvider);
    expect(state.source, RepurposeSource.blogText);
    expect(state.input, contains('Useful original source'));
    expect(state.working, isFalse);
    expect(state.errorMessage, isNull);
  });
  test('short input returns a friendly source error and clears busy', () async {
    final (_, container, _) = await setup();
    container.read(repurposeControllerProvider.notifier).setInput('Too short');
    await container.read(repurposeControllerProvider.notifier).createPlan();
    final state = container.read(repurposeControllerProvider);
    expect(state.errorMessage, isNotNull);
    expect(state.working, isFalse);
  });
  test('week switch off generates ordinary posts and persists history',
      () async {
    final (_, container, history) = await setup();
    final c = container.read(repurposeControllerProvider.notifier);
    c.setInput(List.filled(20, 'This is my source content.').join(' '));
    c.setCreateWeek(false);
    await c.createPlan();
    final state = container.read(repurposeControllerProvider);
    expect(state.errorMessage, isNull);
    expect(state.result, isNotNull);
    expect(state.result!.request.kind, GenerationKind.posts);
    expect(state.plan, isNull);
    expect(history.saved, hasLength(1));
  });
  test('week switch on preserves the seven-day planner and plan history',
      () async {
    final (_, container, history) = await setup();
    final c = container.read(repurposeControllerProvider.notifier);
    c.setInput(List.filled(20, 'This is my source content.').join(' '));
    await c.createPlan();
    final state = container.read(repurposeControllerProvider);
    expect(state.errorMessage, isNull);
    expect(state.plan!.days, hasLength(7));
    expect(history.saved.single.request.kind, GenerationKind.plan);
    expect(history.saved.single.posts, hasLength(7));
  });
}
