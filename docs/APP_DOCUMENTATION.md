# PostPilot — Complete App Documentation

> **PostPilot** turns one idea into native, ready-to-publish posts for **X, LinkedIn, Instagram, Threads and Facebook** — built for Indian creators, powered by the **Gemini Developer API** (via Firebase AI Logic), written in **Flutter**.

| | |
|---|---|
| **Platform** | Flutter 3.50 (Android, iOS, Web) |
| **Language** | Dart · 101 files · ~10,100 lines |
| **State** | Riverpod 2.6 |
| **Navigation** | go_router (StatefulShellRoute, auth-guarded) |
| **AI backend** | Firebase AI Logic → Gemini Developer API |
| **Tests** | 63 passing across 11 test files |
| **Version** | 1.0.0+1 |

---

## 1. What the app does

You type (or speak, or paste a link to) **one idea**. PostPilot makes **one Gemini call** and returns a **platform-native draft for every network you selected** — a thread-style post for X, a hook-first long post for LinkedIn, a caption with hashtags for Instagram, and so on. You can edit any draft, regenerate it, copy or share it, open the real composer on each platform with the text pre-filled, schedule it with an IST reminder, and generate a matching **AI image** in each platform's native aspect ratio.

Everything a creator makes is saved: generations land in **History** (searchable, favouritable, folderable), scheduled posts live in the **Calendar**, and the way you write is learned into reusable **Brand voices**.

---

## 2. Screens — 9 screens + 2 sheets

The app runs inside a **5-tab bottom navigation shell** (Generate · Repurpose · Calendar · History · Settings).

| # | Screen | Route | What it does |
|---|--------|-------|--------------|
| 1 | **Splash** | `/` | Branded logo pulse while the auth session resolves |
| 2 | **Sign in** | `/signin` | Google sign-in (guest/anonymous supported, with account linking later). App Check guarded |
| 3 | **Generate** | `/generate` | The core screen: idea input, voice dictation, link/article extraction, platform multi-select, tone + language selection, active brand-voice chip, daily quota line, generate action |
| 4 | **Result** | `/result/:id` | One card per platform: edit, regenerate, copy, share, open native composer, schedule, star; **AI image generation** per post with on-device render + share |
| 5 | **Repurpose** | `/repurpose` | Paste a blog URL / YouTube link / text → rewritten captions per platform (7-day plan mode) |
| 6 | **Brand voice** | `/brand-voice` | Create voices from pasted sample posts or 60s of speech; lists voices, edit/delete, set active |
| 7 | **Calendar** | `/calendar` | Upcoming/past agenda grouped by day, best-time suggestions, mark posted, cancel, delete, notifications |
| 8 | **History** | `/history` | Every generation saved: search, favourites, folders (move, create, delete), open, repurpose again |
| 9 | **Settings** | `/settings` | Theme (light/dark/system), defaults (tone, language, platforms), plan & usage (₹ INR), account, sign out |

**Bottom sheets (modal surfaces):**

| Sheet | Where | What it does |
|-------|-------|--------------|
| **Schedule sheet** | Result card → Schedule | Pick date/time, queue the post with an IST notification reminder |
| **Post editor sheet** | Result card → Edit | Edit the post text, hashtags and plan-day before saving |

So: **9 routed screens, 2 modal sheets, 11 interactive surfaces** over a 5-tab shell.

---

## 3. The six feature areas

1. **AI Generate** — one idea → native posts for all 5 platforms. Voice-note input (`speech_to_text`, locale-aware: `en_IN`, `hi_IN`, `gu_IN`), URL/article extraction (fetches the page and feeds readable text to the model), tone selection.
2. **Repurpose** — turn an existing blog post, YouTube video or old caption into fresh platform-specific posts.
3. **Brand Voice** — paste 5–10 past posts (or record speech); the AI distills a style summary that is injected into every future generation. Multiple voices, one active.
4. **Content Calendar** — schedule results, best-time suggestions tuned for Indian audiences, local notifications (`flutter_local_notifications`, timezone pinned to `Asia/Kolkata`), mark-as-posted.
5. **History** — automatic persistence of every generation with search, favourites, folders and 30+ day retention for pinned items.
6. **AI Image Generation** — per-post image generation (`gemini-2.5-flash-image`), platform-native aspect ratio, share via the system share sheet, counted against the daily quota.

---

## 4. Platform-specific output

| Platform | Post style | Image aspect |
|----------|-----------|--------------|
| X (Twitter) | Thread split at the style limit, one idea per tweet | 16:9 landscape |
| LinkedIn | Hook-first long-form with a takeaway close | 16:9 landscape |
| Instagram | Caption with hashtags | 4:5 portrait |
| Facebook | Plain warm post for pages | 4:5 portrait |
| Threads | Short conversational square post | 1:1 square |

**Tones:** professional · witty · storytelling · casual
**Languages:** English · हिन्दी Hindi (Devanagari) · ગુજરાતી Gujarati · **Hinglish** (Hindi-English code-mixed in Latin script, mirroring how Indian creators caption reels)

---

## 5. How the AI pipeline works

```
idea / voice / link ──► prompt builder (system prompt + platform prompt
                        + tone + language + brand-voice summary)
        │
        ▼
GeminiClient  ── JSON-mode generateContent ──► ResponseSchema validation
        │            (retries via BackoffExecutor)
        ▼
PostParser ──► GenerationResult { per-platform GeneratedPost }
        │
        ├─► cache hit? (prompt-version keyed, TTL from Remote Config)
        │      └─ cache hits bypass the quota
        ├─► UsageLimiter.ensureWithinLimit() BEFORE the call
        └─► recordSuccess() AFTER success only (failed calls never burn quota)
```

- **Model:** `gemini-2.5-flash` (never hardcoded — Remote Config key `gemini_model_name`)
- **Generation config:** temperature 0.85, maxOutputTokens 8192, thinking budget 0
- **Retry/backoff:** exponential 800 ms → 8 s with ≤250 ms jitter; retry only on transient failures (`ai_max_retries` from Remote Config)
- **Image model:** `gemini-2.5-flash-image`, `ImageConfig(aspectRatio, imageSize: size1K)`, parsed from `response.inlineDataParts`
- **Security:** every AI call uses limited-use **App Check** tokens

---

## 6. Usage limits & plans

| Plan | Daily allowance | Notes |
|------|-----------------|-------|
| **free** | `daily_free_limit` (Remote Config) | Counter resets at **IST midnight** |
| **pro** | `pro_limit` (Remote Config) | ₹499/month upgrade card (mock — plan is console-granted) |

- Counters live in Firestore at `users/{uid}/usage/{yyyy-MM-dd}` — the day is keyed to **IST**, matching how Indian creators think about a day.
- The quota is checked **before** each AI call and incremented **only after success**.
- Cache hits never consume quota.

---

## 7. Architecture

Clean Architecture with Riverpod; every feature is vertically sliced:

```
lib/
├── core/
│   ├── ai/            GeminiClient, BackoffExecutor, prompt plumbing, exceptions
│   ├── config/        RemoteConfigRepository + keys/defaults
│   ├── constants/     platforms, tones, languages, Firestore paths, prefs
│   ├── di/            Firebase bootstrap providers
│   ├── error/         AppExceptions + friendly messages
│   ├── router/        go_router config, Routes, auth guard
│   ├── theme/         Material 3 light+dark theme (brand blue #1E88E5)
│   ├── utils/         formatters (IST/INR), debouncer, share targets
│   └── widgets/       AppShell, SplashPage, EmptyState, ErrorRetryView,
│                      AnimatedPressable/Entrance, PulsingPlaceholder
└── features/
    ├── auth/          domain · data (Google + anonymous + linking) · presentation
    ├── brand_voice/   domain · data (Firestore, Gemini summarizer) · presentation
    ├── calendar/      domain (entities, best_times) · data (Firestore, notifications)
    │                  · presentation (screen + schedule sheet)
    ├── generate/      domain (entities, usecases, limiter, tweet splitter)
    │                  · data (Gemini generator, parser, prompts per platform,
    │                    image generator, article extractor, cache)
    │                  · presentation (screen, result screen, editor sheet,
    │                    result card, controllers, providers)
    ├── history/       domain · data (Firestore + folders) · presentation
    ├── repurpose/     domain · data (planner, transcript fetcher, prompts)
    │                  · presentation
    └── settings/      domain · data (SharedPreferences) · presentation
```

**Layer rule:** `presentation` → `domain` ← `data`; usecases are the only cross-boundary API; providers expose controllers to widgets.

---

## 8. Firebase backend

| Service | Used for |
|---------|----------|
| **Firebase AI Logic** (`firebase_ai`) | Gemini text + image calls with App Check limited-use tokens |
| **Firebase Auth** | Google Sign-In 7 + anonymous, account linking, merged profile stream |
| **Cloud Firestore** | `users`, `users/{uid}/brand_voice`, `generations`, `folders`, `calendar`, `usage` — everything under `users/{uid}` so one rules matcher enforces ownership (`firestore.rules`, composite indexes in `firestore.indexes.json`) |
| **Remote Config** | Model names, daily limits, retry count, cache TTL (see below) |
| **App Check** | Protects AI + Firestore surfaces |

**Remote Config keys** (defaults in `RemoteConfigDefaults`):

| Key | Default | Purpose |
|-----|---------|---------|
| `gemini_model_name` | `gemini-2.5-flash` | Text model |
| `gemini_image_model_name` | `gemini-2.5-flash-image` | Image model |
| `daily_free_limit` | 9999 (dev) | Free-plan daily drafts |
| `pro_limit` | 9999 (dev) | Pro-plan daily drafts |
| `ai_max_retries` | — | Transient-failure retry budget |
| `ai_cache_ttl_minutes` | — | Generation cache lifetime |

---

## 9. Platform support & permissions

- **Android:** minSdk 23; permissions `INTERNET`, `RECORD_AUDIO` (voice notes), `POST_NOTIFICATIONS` (calendar reminders). Launcher icons in all 5 densities.
- **iOS:** mic + speech usage strings in `Info.plist`; `LSApplicationQueriesSchemes` for `x`, `instagram`, `linkedin`, `fb`, `threads` (deep links into real composers); 15-size AppIcon set.
- **Web:** favicon + 192/512 and maskable icons; blue background `#1E88E5`.
- **Deep links out:** open the actual X / LinkedIn / Instagram / Threads / Facebook composer with text pre-filled (`url_launcher`), share text or images via `share_plus`.

---

## 10. Testing — 63 tests, 11 files

| Suite | Covers |
|-------|--------|
| `test/core/backoff_executor_test.dart` | transient vs permanent classification, backoff curve, jitter |
| `test/core/formatters_test.dart` | IST day keys, INR formatting, next-IST-midnight |
| `test/features/calendar/best_times_test.dart` | best-time suggestion logic |
| `test/features/generate/generate_posts_usecase_test.dart` | orchestration, quota, cache, platform filtering |
| `test/features/generate/generate_screen_test.dart` | widget flow: select platforms → generate → results; friendly error banner; short-idea blocking |
| `test/features/generate/image_feature_test.dart` | aspect mapping (5 platforms), cache keys, parser behaviour, prompt building, Indian-context language handling |
| `test/features/generate/post_parser_test.dart` | model JSON → entities |
| `test/features/generate/tweet_splitter_test.dart` | X thread splitting |
| `test/features/generate/usage_limiter_test.dart` | quota windows, plan limits, resets |
| `test/features/repurpose/youtube_url_test.dart` | YouTube URL parsing |

Run: `flutter test --concurrency=1` · Lint: `flutter analyze` (clean).

---

## 11. Getting started

1. **Prereqs:** Flutter 3.50+, a Firebase project (Auth: Google + anonymous; Firestore; Remote Config; App Check; AI Logic enabled with the Gemini Developer API).
2. **Configure Firebase:** `flutterfire configure` → writes `lib/firebase_options.dart`
   *(the checked-in file is a placeholder until you run this)*
3. **Google sign-in (Android/iOS):** `flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=<your-web-client-id>`
4. **Run:** `flutter run` · **Test:** `flutter test --concurrency=1` · **Analyze:** `flutter analyze`
5. **Deploy rules/indexes:** `firebase deploy --only firestore:rules,firestore:indexes`

---

## 12. Honest status: mocks & placeholders

- `lib/firebase_options.dart` is a **placeholder** until `flutterfire configure` runs.
- **No API key ships in the app** — calls go through Firebase AI Logic.
- The **pro plan is console-granted**; the ₹499/month upgrade card is a **mock**.
- Reminders stay approximately correct when the device timezone is not IST (UTC fallback in the notification service).

---

## 13. Showcase

`showcase-v2.html` is a self-contained single-file visual showcase of all nine screens (inline SVG icon sprite, embedded app icon, no external requests, no gradients, no glow effects) — open it in any browser.
