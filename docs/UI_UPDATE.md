# PostPilot — Flutter showcase UI update

The existing Flutter application has been updated to follow `showcase-v2.html`. This is an implementation in `lib/`, not a replacement website or HTML prototype.

## Implemented

- Shared white/solid-blue theme, 10px card/field/action corners, flat surfaces and compact typography. Light and dark themes remain available.
- Existing approved PostPilot icon on splash, sign-in and app headers; no mascot redesign.
- Five-destination navigation with compact labels and active blue icons.
- Generate: idea/voice/article input, platform tiles, tone/language choices, real usage badge and brand-voice shortcut. Pasted and dictated text stays synchronized with the field.
- Results: compact expandable native post cards, edit/regenerate/copy/share/schedule actions and matching AI image access. Longer drafts expand with View more.
- Repurpose: source selection, paste/extract controls, matching creation choices and a working seven-day-plan switch. Disabling the switch generates ordinary platform drafts through the existing generation use case.
- Brand voices: create/list/edit/activate/delete, a separate editor for the selected voice, and microphone dictation for individual writing samples (up to 60 seconds each). The existing 5–10 sample validation is retained.
- Calendar: navigable month grid with event markers, selected-day filtering, real upcoming/past events and the existing scheduling/reminder actions.
- Content history: search, favorites, folders, compact cards and visible content-action menus.
- Settings: real account summary, subscription/usage, preference rows, brand voice, notification-permission entry and sign-out.
- Schedule sheet: draft preview, date/time selection, best-time suggestions, reminder choice and future-time validation.
- Editor sheet: platform-specific fields, save/copy/regenerate and AI improvement actions operating on the current edited draft. AI changes are persisted only after Save.
- Local Roboto font assets and platform marks are bundled; runtime UI does not depend on a font CDN.

## Deliberate product-truth differences from the static showcase

- Names, usage limits, dates, folders, voices and posts are not hardcoded to gallery sample values.
- Scheduling saves a local reminder and draft; it does not auto-publish or connect a social account. The sheet says this explicitly.
- No decorative social-account selector, fake restore-purchases action, paid subscription activation or unsupported notification toggles were added.
- Profile details come from the existing authentication account. There is no pretend profile-edit endpoint.
- The editor retains native structured fields for LinkedIn, threads and carousel slides rather than flattening away content. Unsupported rich-text toolbar decorations were not added.
- Device bezels, status bars and keyboard illustrations belong to the static gallery, not app-painted chrome.

## Verification

- Flutter 3.50.1 / Dart 3.14.0, existing dependency versions retained.
- `flutter analyze --no-pub`: no issues.
- `flutter test --no-pub --concurrency=1`: **83 tests passed**.
- Includes 15 UI tests covering all 11 destinations/sheets, narrow 320px screens with 1.3x text, 390px screens, dark theme, selection, calendar interaction, editing and scheduling-sheet presentation.
- Includes 4 new Repurpose controller tests for extraction, short-source validation, ordinary-post mode and seven-day-plan history.
- Release web build succeeded using the memory-conscious command below.
- Headless Chromium loaded the actual release Flutter app at 390×844 with a Flutter view and no JavaScript page errors.
- Authenticated UI screenshots in `ui-screenshots/` use isolated test repositories, not hardcoded app data. Modal screenshots come from the actual results screen. They are visual review artifacts, not evidence of a live Firebase integration test.

## Run

```sh
flutter pub get
flutter analyze
flutter test --concurrency=1
flutter run
```

For a release web build on a low-memory machine:

```sh
flutter build web --release --no-wasm-dry-run --optimization-level=1
```

Firebase configuration and platform setup remain as documented in `README.md`. This workspace has placeholder Firebase configuration: Google/guest authentication and real AI calls require your Firebase project setup. Physical-device microphone, OS notification delivery, social-app handoff and iOS/Android release signing were not validated here.

## Files

- Main source: `lib/`
- UI regression coverage: `test/ui/showcase_ui_test.dart`
- Repurpose coverage: `test/features/repurpose/repurpose_controller_test.dart`
- Review: `PostPilot-Flutter-UI-Review.pdf`
- Native widget screenshots: `docs/ui-screenshots/`
- Pre-edit source backup in the workspace: `.hallmark/flutter-before/ui-before.zip`

Regenerate screenshots (optional):

```sh
flutter test test/ui/showcase_ui_test.dart --concurrency=1 --dart-define=EXPORT_UI_SCREENSHOTS=true
```

The source archive includes the application and documentation, not generated build/cache folders or the earlier landing page/mascot experiments. The existing workspace retains those separate projects unchanged.
