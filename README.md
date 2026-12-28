# PostPilot ✈️

**One idea → native posts for Instagram, LinkedIn, Facebook, Threads and X.**

PostPilot is an AI creator tool built with Flutter. Describe an idea (or paste a
link / dictate it), pick platforms, tone and language — and get platform-native
posts in a single structured Gemini call. It also repurposes YouTube videos and
blog posts into 7-day content plans, learns your brand voice from past posts,
schedules drafts with reminders, and keeps a searchable history.

| | |
|---|---|
| Stack | Flutter 3.50 · Dart 3.14 · Riverpod · GoRouter · Firebase |
| AI | Firebase AI Logic (`firebase_ai`) → **Gemini Developer API backend** (Spark-plan friendly) |
| Backend | Firebase Auth (Google + anonymous + linking), Firestore, Remote Config, App Check |
| Platforms | Android · iOS · Web (voice input & link extraction are best on mobile) |

---

## 1. Feature tour

- **Generate** — text / voice (speech-to-text) / pasted URL-article input,
  multi-select platforms (X, LinkedIn, Instagram, Threads, Facebook), 4 tones,
  4 languages (English, Hindi, Gujarati, **Hinglish**), one structured Gemini
  call returning one native post per platform:
  - **X** — single post or thread, 280 chars enforced **per tweet** by the
    `TweetSplitter` domain service (prompt asks for it; the parser guarantees it)
  - **LinkedIn** — hook + body + takeaway + exactly 3 hashtags
  - **Instagram** — caption + exactly 15 hashtags + carousel outline
  - **Threads** — short & conversational
  - **Facebook** — longer community-style post
- **Result screen** — staggered-animated card per platform with edit
  (platform-aware editor with char counters), regenerate (single post), copy,
  share (`share_plus`), deep-link/open (`url_launcher`), and schedule.
- **Post images** — one tap generates an AI image per post with the Gemini
  image model (`gemini-2.5-flash-image`): platform-native aspect (4:5 IG/FB,
  16:9 X/LinkedIn, 1:1 Threads), art direction per platform, Indian-context
  visuals for Hindi/Gujarati/Hinglish, brand-voice mood injected, explicit
  no-text-in-image rule. Shown on the card, shareable via the OS share sheet.
- **Repurpose** — paste a YouTube link (captions scraped keylessly, falling
  back to title+description) or blog text → 7-day content plan across selected
  platforms, saved to history.
- **Brand voice** — paste 5–10 past posts; Gemini distills a style summary
  stored in Firestore and injected into every prompt.
- **Calendar** — schedule drafts, local notifications, per-platform best-time
  suggestions tuned for Indian audiences (IST).
- **History** — auto-saved generations with debounced search, favorites and
  folders.
- **Auth** — Google sign-in, anonymous guest mode, and guest → Google account
  linking (`linkWithCredential`).
- **Settings** — default tone/language/platforms, light/dark/system theme,
  Hinglish quick toggle, plan & usage card with **₹** INR formatting.
- **India UX** — INR currency formatting (`en_IN`), Hinglish support, IST-based
  day boundaries for usage limits, IST best-time suggestions.

## 2. AI layer — the important bits

- **Swappable provider**: UI and use cases depend only on the domain
  interfaces `ContentGenerator` (generate + regenerate), `ImageGenerator`
  (post images) and `ContentPlanner` (repurpose plans).
  `GeminiContentGenerator` / `GeminiImageGenerator` /
  `GeminiContentPlanner` are the only files that know Gemini exists — swap
  providers by overriding one Riverpod provider.
- **Structured output**: every call uses `responseMimeType:
  'application/json'` with a `responseSchema` (`PostSchemas`), so output is
  always parseable JSON. Parsing is defensive (`PostParser`) and enforces
  platform constraints (tweet length, hashtag counts).
- **Model name from Remote Config**: key `gemini_model_name` (default
  `gemini-2.5-flash`). Never hardcoded.
- **Per-platform prompts in separate files**:
  `lib/features/generate/data/prompts/{system,x,linkedin,instagram,threads,facebook}_prompt.dart`.
- **Quota / rate-limit handling**: transient failures (429, 5xx, timeouts,
  empty responses) retry with exponential backoff + jitter
  (`BackoffExecutor`, attempts from Remote Config). Terminal throttling
  surfaces a friendly *"try again in a moment"* UI with a one-tap Retry.
- **Caching**: identical requests (request + brand voice + prompt version +
  model name, SHA-256 keyed) are served from an in-memory LRU cache and cost
  no quota.
- **Usage limiter**: Remote Config keys `daily_free_limit` / `pro_limit`
  (dev default **9999** = effectively unlimited). Counters live in Firestore
  (`users/{uid}/usage/{yyyy-MM-dd}`, IST day keys) and only increment on
  success. Plan comes from the Firestore user doc (`plan: free|pro`) and
  clients can never self-promote (see rules).
- **App Check** activates at startup (Play Integrity / DeviceCheck /
  reCAPTCHA Enterprise) and AI calls use limited-use App Check tokens
  (`useLimitedUseAppCheckTokens: true`).
- **No API keys in the app.** Gemini access is provisioned through the
  Firebase project itself — nothing to leak.

## 3. Firebase setup (README steps)

### 3.1 Create the project

1. Create a project at <https://console.firebase.google.com> (Blaze/Spark both
   work — Spark is fine for development).
2. In **Firebase AI Logic → Get started**, choose the **Gemini Developer API**
   backend and enable it. (Do **not** choose Vertex/Agent Platform.)
3. Install the CLI tools and configure platforms:

```bash
npm i -g firebase-tools
flutter pub global activate flutterfire_cli

firebase login
flutterfire configure \
  --project=<your-project-id> \
  --platforms=android,ios,web \
  --ios-bundle-id=com.postpilot.postpilot \
  --android-package-name=com.postpilot.postpilot
```

`flutterfire configure` **overwrites** `lib/firebase_options.dart` (currently a
compilable placeholder) and native config files. Until you run it, the app
boots in *demo mode*: sign-in is disabled with a clear banner and everything
degrades gracefully.

### 3.2 Authentication

1. Console → **Authentication → Sign-in method** → enable **Google** and
   **Anonymous**.
2. **Android**: add your debug + release **SHA-1** fingerprints
   (`./gradlew signingReport`) to the Android Firebase app so Google sign-in
   works. Re-download `google-services.json` afterwards (flutterfire configure
   handles placement).
3. **google_sign_in v7 needs a web OAuth client id to return an ID token** on
   Android. Create an OAuth **Web** client in Google Cloud console, then run:

```bash
flutter run \
  --dart-define=GOOGLE_SERVER_CLIENT_ID=<WEB_CLIENT_ID>.apps.googleusercontent.com
```

On web the same define is used as the `clientId`.

### 3.3 Firestore

```bash
firebase deploy --only firestore:rules
firebase deploy --only firestore:indexes
```

Data model (all under `users/{uid}`, owner-only access enforced by
`firestore.rules`):

```
users/{uid}
  plan, displayName, email, …            # plan immutable from clients
  brand_voice/{voiceId}                  # name, styleSummary, samplePosts[], isActive
  generations/{generationId}             # request snapshot, posts[], favorite, folderId
  folders/{folderId}                     # name
  calendar/{eventId}                     # platform, title, body, scheduledAt, status
  usage/{yyyy-MM-dd}                     # count (IST day key)
```

### 3.4 App Check

Console → **App Check → Apps** → register:

| Platform | Provider |
|---|---|
| Android | Play Integrity |
| iOS/macOS | DeviceCheck (App Attest available) |
| Web | reCAPTCHA Enterprise (site key) |

For web, pass the site key when activating in
`lib/core/di/firebase_providers.dart` (`FirebaseAppCheck.instance.activate`).
Once you enforce App Check for Cloud Firestore / AI Logic in the console, only
attested clients can burn your AI quota.

### 3.5 Remote Config (all keys have safe in-app defaults)

| Key | Default (dev) | Purpose |
|---|---|---|
| `gemini_model_name` | `gemini-2.5-flash` | Model used for every AI call |
| `gemini_image_model_name` | `gemini-2.5-flash-image` | Image model for post illustrations |
| `daily_free_limit` | **9999** | Daily generations for `free` plan |
| `pro_limit` | **9999** | Daily generations for `pro` plan |
| `ai_max_retries` | `3` | Backoff attempts for transient AI errors |
| `ai_cache_ttl_minutes` | `60` | Identical-request cache lifetime |

Set `daily_free_limit` to something real (e.g. `10`) before launch.

## 4. Running

```bash
flutter pub get
flutter run                     # demo mode until flutterfire configure
flutter test                    # 63 tests: use cases, JSON parsing, images, widgets
flutter analyze                 # clean — no issues
```

## 5. Architecture

Clean Architecture with three layers per feature, wired by Riverpod:

```
lib/
├── main.dart                     # composition root (prefs, notifications)
├── app.dart                      # MaterialApp.router, themes
├── firebase_options.dart         # placeholder → replaced by flutterfire configure
├── core/
│   ├── ai/                       # GeminiClient, BackoffExecutor, error classifier
│   ├── config/                   # RemoteConfig repository (Firebase + offline fallback)
│   ├── constants/                # platforms, tones, languages, collections
│   ├── di/                       # firebase bootstrap providers
│   ├── error/                    # sealed AppException hierarchy
│   ├── router/                   # GoRouter + auth guard (refreshListenable)
│   ├── theme/                    # Material 3 light & dark
│   ├── utils/                    # INR/IST formatters, share targets, debouncer
│   └── widgets/                  # error/empty states, animated pressables
└── features/
    ├── auth/          (data | domain | presentation)   # Google + guest + linking
    ├── generate/      (data | domain | presentation)   # the core flow
    │     └── data/prompts/   # one file per platform + schema builder
    ├── brand_voice/   (data | domain | presentation)   # style summary → prompts
    ├── history/       (data | domain | presentation)   # search, favorites, folders
    ├── calendar/      (data | domain | presentation)   # scheduling + notifications
    ├── repurpose/     (data | domain | presentation)   # YouTube/blog → 7-day plan
    └── settings/      (data | domain | presentation)   # defaults, theme, INR plan card
```

- **Domain** holds entities, repository *interfaces* and use cases — no
  Flutter/Firebase types.
- **Data** implements interfaces (Firestore, Gemini, SharedPreferences) and
  contains all parsing/limits enforcement.
- **Presentation** holds StateNotifier controllers and screens; every list has
  loading (pulsing placeholders), error (retry view) and empty states.
- **Routing**: `StatefulShellRoute.indexedStack` with 5 branches and an auth
  redirect driven by the session stream.

## 6. Tests

```
test/
├── core/            backoff executor, INR/IST formatters
├── fixtures/        canonical Gemini JSON fixtures
└── features/
    ├── generate/    TweetSplitter (280-char), PostParser (schema JSON),
    │                GeneratePostsUseCase (mocktail), UsageLimiter,
    │                ImageResponseParser + image prompts + aspect mapping,
    │                GenerateScreen widget test (input → generate → result cards,
    │                friendly error banner, validation)
    ├── calendar/    best-time suggestions
    └── repurpose/   YouTube URL parsing
```

## 7. Assumptions & known limitations

- **Plan upgrades** (`free → pro`) are granted via the Firebase console; the
  INR pricing card is a mock (payments integration deliberately out of scope).
- **History search** is client-side over the last 200 generations. For
  production full-text search at scale, mirror to Algolia/Typesense via a
  Firestore trigger.
- **Voice input & YouTube/blog fetching** are mobile-first: speech recognition
  is unavailable on most desktops, and browsers' CORS blocks arbitrary page
  fetches on web — the UI guides users to paste text there.
- **YouTube transcripts** are scraped keylessly and can break if YouTube
  changes its player response; the flow falls back to title + description and
  finally to a friendly "paste text instead" error.
- **Guest data migration on account linking** is trivial (same uid, no copy
  needed); Firebase keeps data intact when linking anonymous → Google.
- **Generated images are session-scoped**: bytes live in memory and are
  shared/saved through the OS share sheet — never uploaded to Firestore
  (1 MB doc limit). Persisting them needs Cloud Storage, noted as roadmap.
- **Image generations count toward the daily usage limit** (they share the
  same Remote-Config-driven counter as text generations).
- **The Gemini image model** (`gemini-2.5-flash-image`) is a Gemini
  Developer API model consumed through `generateContent` with
  `responseModalities: [text, image]` + `ImageConfig(aspectRatio:)` — same
  backend, App Check and quota as text. For Imagen models (`imagen-3.0-*`)
  Firebase AI Logic requires the Vertex AI backend; the Remote Config key
  cannot point there without switching backends.
- **Notification timezone** is seeded to `Asia/Kolkata` (the target
  audience); swap in `flutter_timezone` if you need device-local zones.
- **Usage counters** are client-incremented (rules cap the increment size);
  App Check enforcement keeps this honest. For hard billing guarantees, move
  counting into a Cloud Function.
- `google_sign_in` v7 API is used (`initialize` + `authenticate`), pinned in
  `pubspec.yaml` with the rest of the dependency set resolved at install time.

## 8. Roadmap

- RevenueCat/Play Billing for Pro · image generation for carousels ·
  scheduled auto-publishing via a trusted backend · multi-voice brand profiles
  per platform · analytics on best-time performance.
