import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:postpilot/core/di/firebase_providers.dart';
import 'package:postpilot/core/theme/app_theme.dart';
import 'package:postpilot/core/widgets/app_shell.dart';
import 'package:postpilot/core/widgets/splash_page.dart';
import 'package:postpilot/core/constants/platform_meta.dart';
import 'package:postpilot/features/auth/domain/entities/session.dart';
import 'package:postpilot/features/auth/presentation/auth_providers.dart';
import 'package:postpilot/features/auth/presentation/sign_in_screen.dart';
import 'package:postpilot/features/brand_voice/domain/entities/brand_voice.dart';
import 'package:postpilot/features/brand_voice/domain/repositories/brand_voice_repository.dart';
import 'package:postpilot/features/brand_voice/presentation/brand_voice_providers.dart';
import 'package:postpilot/features/brand_voice/presentation/brand_voice_screen.dart';
import 'package:postpilot/features/calendar/data/calendar_providers.dart';
import 'package:postpilot/features/calendar/domain/entities/scheduled_post.dart';
import 'package:postpilot/features/calendar/domain/repositories/calendar_repository.dart';
import 'package:postpilot/features/calendar/presentation/calendar_screen.dart';
import 'package:postpilot/features/calendar/presentation/schedule_sheet.dart';
import 'package:postpilot/features/generate/domain/entities/generation.dart';
import 'package:postpilot/features/generate/presentation/generate_providers.dart';
import 'package:postpilot/features/generate/presentation/generate_screen.dart';
import 'package:postpilot/features/generate/presentation/result_screen.dart';
import 'package:postpilot/features/generate/presentation/widgets/post_editor_sheet.dart';
import 'package:postpilot/features/history/data/history_providers.dart';
import 'package:postpilot/features/history/presentation/history_screen.dart';
import 'package:postpilot/features/repurpose/presentation/repurpose_screen.dart';
import 'package:postpilot/features/settings/presentation/settings_screen.dart';
import '../features/generate/generate_screen_test.dart' as fixtures;
import '../fixtures/generation_fixture.dart';

class _Calendar implements CalendarRepository {
  @override
  Stream<List<ScheduledPost>> watchAll(String uid) => Stream.value([
        ScheduledPost(
            id: 'event',
            platform: PostPlatform.linkedin,
            title: 'Building a better creative habit',
            body: 'Small steps create meaningful progress.',
            scheduledAt: DateTime.now().add(const Duration(hours: 2)),
            notify: false,
            createdAt: DateTime.now()),
      ]);
  @override
  Future<void> save(String uid, ScheduledPost post) async {}
  @override
  Future<void> delete(String uid, ScheduledPost post) async {}
  @override
  Future<void> updateStatus(String uid, String id, String statusName) async {}
}

class _Voices implements BrandVoiceRepository {
  final voices = [
    for (var i = 0; i < 2; i++)
      BrandVoice(
          id: 'voice-$i',
          name: i == 0 ? 'My Professional Voice' : 'My Casual Voice',
          styleSummary: i == 0
              ? 'Clear, confident and informative writing.'
              : 'Friendly, conversational and approachable.',
          samplePosts: List.generate(
              5,
              (n) =>
                  'My writing sample $n has enough detail to express a personal voice.'),
          isActive: i == 0,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now())
  ];
  @override
  Stream<List<BrandVoice>> watchAll(String uid) => Stream.value(voices);
  @override
  Future<BrandVoice?> getActive(String uid) async => voices.first;
  @override
  Future<void> save(String uid, BrandVoice voice) async {}
  @override
  Future<void> setActive(String uid, String voiceId, bool active) async {}
  @override
  Future<void> delete(String uid, String voiceId) async {}
}

class _History extends fixtures.StubHistoryRepository {
  @override
  Stream<List<GenerationResult>> watchAll(String uid, {String? folderId}) =>
      Stream.value([buildFixtureResult()]);
}

Future<ProviderContainer> _container() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(prefs),
    firebaseInitProvider
        .overrideWith((ref) async => const FirebaseRuntime(configured: false)),
    currentSessionProvider.overrideWithValue(const Session(
        uid: 'ui-test',
        displayName: 'Test Creator',
        email: 'creator@example.test',
        photoUrl: null,
        isAnonymous: false,
        plan: UserPlan.free)),
    sessionProvider.overrideWith((ref) => Stream.value(const Session(
        uid: 'ui-test',
        displayName: 'Test Creator',
        email: 'creator@example.test',
        photoUrl: null,
        isAnonymous: false,
        plan: UserPlan.free))),
    activeBrandVoiceProvider.overrideWithValue(fixtures.StubBrandVoice()),
    usageRepositoryProvider.overrideWithValue(fixtures.StubUsageRepository()),
    historyRepositoryProvider.overrideWithValue(_History()),
    brandVoiceRepositoryProvider.overrideWithValue(_Voices()),
    calendarRepositoryProvider.overrideWithValue(_Calendar()),
  ]);
  return container;
}

final _capture = GlobalKey();
Future<void> _mount(
    WidgetTester tester, ProviderContainer container, Widget child,
    {double width = 390, double scale = 1, bool dark = false, int? tab}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(scale),
                  disableAnimations: true),
              child: RepaintBoundary(key: _capture, child: child!)),
          home: tab == null
              ? child
              : Scaffold(
                  body: child,
                  bottomNavigationBar: AppNavigationBar(selectedIndex: tab)))));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  expect(tester.takeException(), isNull);
}

Future<void> _screenshot(WidgetTester tester, String name) async {
  if (!const bool.fromEnvironment('EXPORT_UI_SCREENSHOTS')) return;
  await tester.pump(const Duration(milliseconds: 500));
  final boundary =
      _capture.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('docs/ui-screenshots/$name.png')
        .writeAsBytes(data!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  setUpAll(() async {
    final loader = FontLoader('Roboto');
    for (final style in ['Regular', 'Medium', 'Bold']) {
      loader.addFont(File('assets/fonts/Roboto-$style.ttf')
          .readAsBytes()
          .then((b) => ByteData.sublistView(b)));
    }
    await loader.load();
    final icons = FontLoader('MaterialIcons');
    icons.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });
  final screens = <String, (Widget, int?)>{
    '01-splash': (const SplashPage(), null),
    '02-sign-in': (const SignInScreen(), null),
    '03-generate': (const GenerateScreen(), 0),
    '04-results': (
      ResultScreen(
          generationId: 'fixture-1',
          initial: buildFixtureResult(platforms: ['linkedin', 'instagram'])),
      null
    ),
    '05-repurpose': (const RepurposeScreen(), 1),
    '06-brand-voices': (const BrandVoiceScreen(), null),
    '07-calendar': (const CalendarScreen(), 2),
    '08-history': (const HistoryScreen(), 3),
    '09-settings': (const SettingsScreen(), 4),
  };
  for (final entry in screens.entries) {
    testWidgets('${entry.key}: phone, narrow large-text and dark layouts',
        (tester) async {
      addTearDown(tester.view.reset);
      final container = await _container();
      addTearDown(container.dispose);
      await _mount(tester, container, entry.value.$1, tab: entry.value.$2);
      await _screenshot(tester, entry.key);
      await _mount(tester, container, entry.value.$1,
          width: 320, scale: 1.3, tab: entry.value.$2);
      expect(tester.takeException(), isNull);
      await _mount(tester, container, entry.value.$1,
          dark: true, tab: entry.value.$2);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
  testWidgets('platform select all, clear, and dictation state synchronization',
      (tester) async {
    addTearDown(tester.view.reset);
    final container = await _container();
    addTearDown(container.dispose);
    await _mount(tester, container, const GenerateScreen(), tab: 0);
    await tester.tap(find.text('Select all'));
    await tester.pump();
    expect(container.read(generateControllerProvider).platforms, hasLength(5));
    await tester.tap(find.text('Clear all'));
    await tester.pump();
    expect(container.read(generateControllerProvider).platforms, isEmpty);
    container
        .read(generateControllerProvider.notifier)
        .setIdea('This is a dictated idea');
    await tester.pump();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'This is a dictated idea');
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('calendar navigates months and selects a date', (tester) async {
    addTearDown(tester.view.reset);
    final container = await _container();
    addTearDown(container.dispose);
    await _mount(tester, container, const CalendarScreen(), tab: 2);
    await tester.tap(find.byTooltip('Next month'));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Previous month'));
    await tester.pump();
    await tester.tap(find.text('15').first);
    await tester.pump();
    expect(find.text('No posts on this day'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('schedule sheet preserves body, date and reminder controls',
      (tester) async {
    addTearDown(tester.view.reset);
    final container = await _container();
    addTearDown(container.dispose);
    await _mount(
        tester,
        container,
        Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                    onPressed: () => showScheduleSheet(context,
                        platform: PostPlatform.linkedin,
                        title: 'A real draft',
                        body: 'This is my draft content.'),
                    child: const Text('Open')))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('This is my draft content.'), findsOneWidget);
    expect(find.text('Schedule post'), findsNWidgets(2));
    await _screenshot(tester, '10-schedule');
    await tester.tap(find.text('Tomorrow'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('editor applies AI to current draft and saves edits',
      (tester) async {
    addTearDown(tester.view.reset);
    final container = await _container();
    addTearDown(container.dispose);
    GeneratedPost? saved;
    String? submitted;
    await _mount(
        tester,
        container,
        Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                    onPressed: () async {
                      saved = await showPostEditor(
                          context,
                          const GeneratedPost(
                              platform: PostPlatform.linkedin,
                              hook: 'A real draft',
                              body: 'My original content',
                              takeaway: 'Keep learning.'),
                          onImprove: (draft, instruction) async {
                        submitted = draft.body;
                        return draft.copyWith(body: 'Improved content');
                      });
                    },
                    child: const Text('Open')))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await _screenshot(tester, '11-editor');
    await tester.enterText(
        find.widgetWithText(TextField, 'Body'), 'My edited content');
    await tester.pump();
    await tester.drag(find.byType(ListView), const Offset(0, -650));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Shorten'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Shorten'));
    await tester.pumpAndSettle();
    expect(submitted, 'My edited content');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(saved?.body, 'Improved content');
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('brand voice edit opens the chosen voice, not the first voice',
      (tester) async {
    addTearDown(tester.view.reset);
    final container = await _container();
    addTearDown(container.dispose);
    await _mount(tester, container, const BrandVoiceScreen());
    await tester.tap(find.text('Edit').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(TextField, 'Voice name'));
    expect(
        tester
            .widget<TextField>(find.widgetWithText(TextField, 'Voice name'))
            .controller!
            .text,
        'My Casual Voice');
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('result opens the native schedule and editor sheets',
      (tester) async {
    addTearDown(tester.view.reset);
    final container = await _container();
    addTearDown(container.dispose);
    await _mount(
        tester,
        container,
        ResultScreen(
            generationId: 'fixture-1',
            initial: buildFixtureResult(platforms: ['linkedin'])));
    await tester.tap(find.text('Schedule').first);
    await tester.pumpAndSettle();
    await _screenshot(tester, '10-schedule');
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit').first);
    await tester.pumpAndSettle();
    await _screenshot(tester, '11-editor');
    expect(find.text('Save changes'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
