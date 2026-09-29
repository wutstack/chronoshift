# Handoff README — ChronoShift (Claude Design → Claude Code)

## Goal
Build **ChronoShift** — a personal task & time-management app (Thai language),
designed one-handed mobile-first but **responsive across mobile / tablet / web /
Windows / macOS from a single codebase** (layouts split by breakpoint).

It shows one shared dataset through multiple lenses, with **projects as the common
axis**; everything has a **start–end date range** (timeline / Gantt style), not a
single deadline. Three modes in the bottom nav:
- **Space** (green) — tasks grouped by project, plus an **Inbox** for unassigned tasks.
- **Time** (blue) — a **Gantt timeline** + a **day (hourly) view**, with events
  (online / onsite) that get an auto travel-time block and conflict warnings.
- **Sub** (purple) — subscription tracking (active / cancelled + monthly charge total).

Entry flow: **Login with Google → Splash → Space**. Includes settings, dark/light
mode, and logout. The original design transcripts are in the bundle's `chats/` —
read them for the full intent.

The visual design in this bundle was produced as web output (HTML/CSS).
**Do not copy the HTML structure literally.** Reinterpret the design as an
idiomatic Flutter widget tree, using the screenshots and design tokens as the
source of truth.

## Out of scope for v1 (phase 2 — do NOT build yet)
- **Voice input** (mic → text in the quick-add sheet). Deferred — do **not** add
  `speech_to_text` now. To revisit once v1 is stable, as a progressive enhancement
  (typing stays primary; partial platform support, Windows is beta).
- Per the design transcripts, these are also phase 2: dragging Gantt bars to
  reschedule, task dependencies (predecessor links), progress % bars, and data
  export/backup to a file.

Build the v1 scope the design specifies; don't pre-build the above.

## Target stack
- **Framework:** Flutter (latest stable), Dart (null-safe)
- **Platforms (single codebase):** iOS, Android, Web, macOS, Windows
- **UI:** Material 3 (`useMaterial3: true`)
- **State management:** `flutter_bloc` (BLoC pattern — events in, states out)
- **Dependency injection / service locator:** `get_it`
- **Routing:** `go_router` (GoRouter), with typed/named routes
- **Theming:** centralized `AppTheme` exposing **both light and dark** `ThemeData`
  from the bundle's design tokens. Drive it via `MaterialApp.router`'s `themeMode`,
  default `ThemeMode.system` with a manual override; persist the choice
  (system / light / dark) in `shared_preferences` and toggle it from Settings via a
  small theme cubit/bloc.

### Approved packages (use these, ask before adding others)
- `supabase_flutter` — **backend client** (Auth + Postgres + Realtime). All app
  data access and authentication go through this. Initialize once in `main.dart`
  and register the `SupabaseClient` in get_it.
- `app_links` + `url_launcher` — OAuth deep-link handling for Google sign-in.
  `app_links` captures the auth callback; `url_launcher` opens / falls back to the
  browser. supabase_flutter handles the callback internally (PKCE).
- `dio` — HTTP client for **external third-party APIs only**. Do **not** use the
  `http` package, and do **not** use dio for Supabase (that goes through
  `supabase_flutter`). Configure one base `Dio` with interceptors; inject via
  get_it. Skip entirely if there are no external APIs.
- `flutter_localization` (with `flutter_localizations` + `intl`) — i18n /
  multi-language. Register the localization delegates and supported locales in
  `app.dart`; keep ARB/strings under `core` (e.g. `core/l10n`). **Dates display in
  Buddhist era (พ.ศ. = Gregorian year + 543)** with Thai month/day names: **store
  dates as Gregorian** and do all date math in Gregorian; convert to B.E. only at
  the display layer, via **one shared date-format helper** (use intl `th` for
  month/day names and add 543 to the year — intl has no built-in Buddhist calendar).
- `shared_preferences` — local key/value for **non-sensitive** data (settings,
  flags, last locale).
- `flutter_secure_storage` — **sensitive** data only (auth tokens, secrets).
- `connectivity_plus` — connectivity/internet checks, wrapped behind a
  `NetworkInfo` abstraction in `core/network`.
- `permission_handler` — runtime permissions, behind a small permission service
  in `core`.
- `logger` — app logging (debug / info / warning / error). Wrap it in a
  `LogService` in `core/logging`, registered in get_it; don't call `logger`
  directly across the codebase, and keep it out of pure-Dart domain. Crash
  reporting (`sentry_flutter`) is **optional — add later** if you want to track
  crashes across devices.
- `freezed_annotation` + `json_annotation` — code-gen annotations. Use **freezed**
  for immutable entities, DTO `copyWith`, and especially **BLoC events/states**
  (sealed unions). Use **json_serializable** (via `json_annotation`) for DTO
  `fromJson`/`toJson` in the **data layer only**.
  - Required dev dependencies: `build_runner`, `freezed`, `json_serializable`.
  - Generated files (`*.freezed.dart`, `*.g.dart`) are produced by
    `dart run build_runner build --delete-conflicting-outputs` — add this step to
    the README/setup instructions and run it before first build.
- `drift` — **local database** (SQLite ORM) for the offline cache and a queryable
  local store (tasks by date / status / priority). Companion deps:
  `sqlite3_flutter_libs`, `path_provider`, `path`; dev: `drift_dev` (+ build_runner).
  **Web needs extra setup**: drop `sqlite3.wasm` and the drift worker into `web/`.
  Avoid Isar (not maintained for new projects); Hive only for simple key-value.
- `flutter_local_notifications` + `timezone` + `flutter_timezone` — **scheduled
  local reminders** (the app's core). Use exactly one notification plugin — do not
  add a second. See the Notifications section below for platform limits and the
  iOS 64-pending cap.

> Platform note: `flutter_secure_storage`, `connectivity_plus`, and
> `permission_handler` need per-platform setup/capabilities across iOS, Android,
> macOS, Windows, and Web — verify each platform builds, and guard any API that
> isn't supported on a given platform (e.g. some permissions are mobile-only).

## Backend & data (Supabase, free tier)
- **Auth:** Supabase Auth with the **Google** provider via `signInWithOAuth`
  (PKCE flow, default in supabase_flutter v2; the SDK detects and handles the
  callback internally). Works on all 5 platforms. Details:
  - `redirectTo`: `null` on web; a custom scheme on native, e.g.
    `io.<company>.<app>://login-callback/`.
  - Register that scheme per platform: iOS Info.plist (Custom URL Scheme), Android
    `<intent-filter>` on the main activity, macOS Info.plist, Windows protocol.
  - Supabase Dashboard → Authentication → URL Configuration: set Site URL and add
    every redirect URL (the native scheme + the web URL).
  - Google Cloud Console: OAuth client authorized redirect URI =
    `https://<project-ref>.supabase.co/auth/v1/callback`.
  - Refresh token: pass `queryParams: {access_type: 'offline', prompt: 'consent'}`.
  - Common failure `redirect_uri_mismatch` = the scheme/URL in the app, the
    Dashboard, and Google console don't all match.
  - Native `google_sign_in` + `signInWithIdToken` on mobile is optional for nicer
    UX — ask before adding it.
- **Data model:** single-user / **per-user** data. Core entities: **Project, Task,
  Event, Subscription** (Inbox = a task with no project). Every table carries a
  `user_id` referencing `auth.uid()`. The full schema, constraints, and RLS live in
  **`supabase/migrations/`** (ship it alongside this README) — treat it as the
  data-model source of truth and mirror it in the drift tables and domain entities.
- **Row Level Security (RLS) is mandatory.** The anon key ships inside the app, so
  RLS policies are what actually protect data. Enable RLS on every table and add
  per-user policies (`auth.uid() = user_id`) for select/insert/update/delete.
  Never leave a table open.
- **Session:** `supabase_flutter` persists the session itself; store sensitive
  tokens via `flutter_secure_storage` where possible.
- **Offline:** check `NetworkInfo` (connectivity_plus) before calls; cache reads
  in the local `drift` database and degrade gracefully when offline. Add a small
  sync layer (last-write-wins) between drift and Supabase.
- **Sync (v1):** keep it simple — sync on app launch / resume to foreground and
  after writes (drift ↔ Supabase). Supabase **Realtime** (live cross-device
  updates) is **optional / later** — do not build it for v1.
- **Free-tier pause:** free projects pause after ~7 days with no database activity.
  Prevent it with the keep-alive cron in the **Appendix** at the end of this file —
  and document the setup in the generated README.

## Configuration (env)
- Provide `SUPABASE_URL` and `SUPABASE_ANON_KEY` via **`--dart-define-from-file`**
  (no env package — the anon key is public, so obfuscation isn't needed). Read them
  with `String.fromEnvironment(...)` and pass them into `Supabase.initialize`.
- Keep `config/dev.json` and `config/prod.json` **gitignored**; commit a
  `config/example.json` template. Add `config/*.json` (except the example) to
  `.gitignore`.
- Run/build with `flutter run --dart-define-from-file=config/dev.json`. Store the
  flag in `.vscode/launch.json` (or a Makefile) so it isn't typed each time; use
  `config/prod.json` for release builds.

## Notifications & reminders (the app's core)
- **Stack:** `flutter_local_notifications` + `timezone` + `flutter_timezone`.
  Schedule reminders **on-device** — no Firebase/push needed for personal use.
  Initialize timezones at startup and resolve the device zone via
  `flutter_timezone` for correct local-time scheduling.
- **Platform coverage:** scheduled local notifications work on Android, iOS, macOS,
  and Windows. **Web is limited** — browsers can't reliably fire scheduled
  notifications in the background, so on web fall back to in-app reminders (or
  accept the limitation). Guard notification code so web builds don't break.
- **iOS pending cap (design around this):** iOS keeps at most **64** pending
  notifications. Do **not** pre-schedule one per task — use a **rolling window**:
  schedule only the nearest reminders and re-schedule as time passes / data changes.
- **Android permissions:** request `POST_NOTIFICATIONS` (Android 13+). For exact
  reminders request the "Alarms & reminders" access at runtime (Android 14+),
  prefer `SCHEDULE_EXACT_ALARM`, and degrade gracefully if denied.
- **Reboot:** register the boot receiver so scheduled reminders survive a restart
  (re-arm them on boot).
- **Architecture:** wrap it in a `NotificationService` in `core/notifications`,
  registered in get_it; features schedule/cancel reminders through use cases, never
  by touching the plugin directly.

## How to interpret the design bundle
- Map design tokens (colors, typography, spacing, radii) into a single
  `ThemeData` / `AppTheme`. **No hardcoded colors or font sizes inside widgets** —
  pull everything from the theme.
- Treat the screenshots as the visual ground truth. Translate layout into
  Flutter widgets (Row/Column/Stack/Flex, etc.), not into HTML-equivalent boxes.
- Any animation specified via CSS must be re-implemented with Flutter's
  animation APIs (AnimationController / implicit animations).
- **Splash:** the design's splash (pulsing green/blue dots + "ChronoShift" wordmark
  + tagline, auto-fading to Space) is an **in-app animated screen** — build it as a
  Flutter route with `AnimationController`, not a static native splash. Use its ~2s
  window to do real startup work (restore Supabase session, open drift, initial
  sync), then route on: logged out → Login, logged in → Space. Optionally add a
  matching **static** native launch screen (`flutter_native_splash`) to avoid a
  white flash before it — ask before adding that package.

## Responsive & adaptive (important — 5 platforms)
- Use `LayoutBuilder` / `MediaQuery` and respect the design's breakpoints.
- Provide adaptive navigation: e.g. `BottomNavigationBar` on compact (mobile)
  widths, `NavigationRail` / persistent side nav on expanded (tablet/desktop/web)
  widths.
- Handle desktop window resizing and minimum window sizes (macOS/Windows).
- Handle mobile safe areas (notches, system bars).
- Web: use path-based URLs (`usePathUrlStrategy`) so GoRouter routes are clean.

## Accessibility & haptics
- **Don't rely on color alone.** Mode indicators (Space / Time / Sub) and status
  chips must pair color with a text label and/or icon, per the design.
- **Contrast & text:** aim for WCAG AA contrast; minimum readable text ~12px;
  respect the system text scale (`MediaQuery.textScaler`) so layouts don't break
  when text is enlarged. Tap targets ≥ ~48px.
- **Screen readers:** add `Semantics` labels to interactive controls (checkboxes,
  FAB, mode toggle, chips) so TalkBack / VoiceOver read them sensibly.
- **Haptics:** light `HapticFeedback` on mode switch (built into Flutter — no
  package). Optionally expose a setting to disable it.
- **Reduced motion:** when `MediaQuery.disableAnimations` is set, shorten or skip
  non-essential animations (splash, the mode-switch pill slide).

## Suggested project structure (BLoC Clean Architecture)
Three layers per feature — **presentation → domain → data** — with dependencies
pointing inward: presentation and data depend on domain; **domain depends on
nothing** (pure Dart).

```
lib/
  main.dart                     # bootstraps DI, runs App
  app.dart                      # MaterialApp.router, theme + GoRouter wiring
  core/
    di/                         # get_it service locator (injection.dart)
    router/                     # GoRouter config, route names, guards
    theme/                      # AppTheme built from design tokens
    l10n/                       # arb files + localization setup (intl)
    error/                      # Failures + Exceptions
    usecase/                    # base UseCase<Type, Params> abstraction
    supabase/                   # SupabaseClient init + provider (registered in di)
    database/                   # drift DB + DAOs (local cache / offline store)
    notifications/              # NotificationService (flutter_local_notifications)
    network/                    # Dio (external APIs only) + NetworkInfo (connectivity_plus)
    storage/                    # prefs service (shared_preferences) + secure storage (flutter_secure_storage)
    services/                   # permission service (permission_handler), etc.
    logging/                    # LogService (logger); registered in di
    widgets/                    # shared reusable widgets
    utils/  constants/
  features/
    splash/                     # animated splash; routes to Login or Space
    auth/                       # Google sign-in + session + Login screen
    space/                      # "what to do" lens — projects + tasks + Inbox
      data/
        datasources/            # remote (Supabase) + local (drift)
        models/                 # DTOs (json <-> model)
        repositories/           # repository IMPLEMENTATIONS
      domain/
        entities/               # Project, Task
        repositories/           # abstract repository CONTRACTS
        usecases/               # add / edit / delete / complete, list by project
      presentation/
        bloc/                   # bloc + events + states
        pages/                  # screens
        widgets/                # feature-local widgets
    time/                       # "scheduled" lens — Gantt timeline + day view + Events
    sub/                        # subscription tracking (active / cancelled)
    settings/                   # theme (light/dark), language, logout
```

Layer rules:
- **domain** is pure Dart — no Flutter, no JSON, no get_it. Entities + abstract
  repository contracts + use cases only.
- **data** implements the domain repository contracts, maps models ↔ entities,
  and talks to data sources. Depends on domain, never the reverse.
- **presentation** holds BLoCs that call **use cases** (not repositories
  directly) and render state.
- **get_it** wiring (in `core/di`): data sources → repository impls (bound to the
  domain contract) → use cases → blocs registered as factories.
- **go_router**: one central config in `core/router`; provide blocs at the route
  via `BlocProvider` using the `get_it` instances.
- **feature ownership**: `space` owns `Project` & `Task` (Inbox = tasks with no
  project); `time` owns `Event` and **reads** Project/Task through their domain
  repositories; `sub` owns `Subscription`. Every feature follows the same
  `data / domain / presentation` split shown under `space`.
- **infra access**: only `data/datasources` touch the Supabase client, the drift
  database, Dio, shared_preferences, secure storage, or connectivity directly.
  Repository impls check `NetworkInfo` (connectivity_plus) before remote calls and
  fall back to the local drift cache. Reminders are scheduled via the
  `NotificationService` (called from use cases). Domain and presentation never
  import these packages.

## Definition of done
- Builds and runs on **all 5 platforms** (`flutter run -d` for each).
- Renders correctly at mobile / tablet / desktop breakpoints with **no overflow**.
- All user interactions flow through BLoC events → states.
- All dependencies resolved via `get_it` (no manual singletons scattered around).
- Navigation handled by GoRouter (deep-link / URL friendly on web).
- All visuals driven by the theme/tokens, matching the screenshots.
- **Test coverage ≥ 80%** (generated files excluded), with tests for every use
  case, bloc, and repository — see Testing & coverage below.

## Testing & coverage
Target: **line coverage ≥ 80%**, measured over hand-written code (generated files
excluded). Write tests for **every** use case, bloc, and repository impl, plus
widget tests for the key screens.

- **Stack:** `bloc_test` + `mocktail` (dev). `flutter_test` and `integration_test`
  ship with the SDK — no package needed.
- **What to cover, by layer:**
  - domain — pure-Dart unit tests for each use case (success + failure paths).
  - data — repository impl tests with mocked data sources (mocktail): mapping,
    online/offline fallback, error → `Failure` conversion.
  - presentation — `bloc_test` for each bloc (every event → state path); widget
    tests for the primary screens.
- **Measure:** `flutter test --coverage` → `coverage/lcov.info`; view with
  `genhtml coverage/lcov.info -o coverage/html`.
- **Exclude generated code** so 80% reflects real code — strip from lcov:
  `*.g.dart`, `*.freezed.dart`, `*.drift.dart`, `*.config.dart`, generated l10n,
  and `main.dart`. e.g.
  `lcov --remove coverage/lcov.info '*.g.dart' '*.freezed.dart' '*.drift.dart' -o coverage/lcov.info`
- **Enforce:** gate 80% in CI (e.g. the `very_good_coverage` GitHub Action with
  `min_coverage: 80`) so it can't silently regress.

## Plan before coding (do this first)
Before writing implementation code, output and wait for confirmation on:
1. Folder structure
2. Widget tree for the main screen(s)
3. GoRouter route table
4. `get_it` registration plan (what's registered, as singleton vs factory)
5. The list of pub packages you intend to add

Then implement screen by screen.

## Project setup (first steps)
1. Enable desktop + web:
   `flutter config --enable-macos-desktop --enable-windows-desktop --enable-web`
2. Generate all platform folders **with the app identity** (bundle ID + name):
   `flutter create --org io.<company> --project-name chronoshift --platforms=android,ios,web,macos,windows .`
   This makes the bundle ID `io.<company>.chronoshift` — **reuse it as the OAuth
   deep-link scheme** (`io.<company>.chronoshift://login-callback/`). Set the
   user-facing **display name** to "ChronoShift" per platform (Info.plist
   `CFBundleDisplayName`, Android `android:label`, etc.).
3. Add the approved packages, then run codegen:
   `dart run build_runner build --delete-conflicting-outputs`
4. Per-platform config (see the sections above): OAuth deep-link schemes, notification
   receivers/permissions, drift web `sqlite3.wasm` + worker, secure-storage entitlements.
5. Apply `supabase/migrations/` with the Supabase CLI; enable the Google provider + add redirect URLs.
6. Create `config/dev.json` (`SUPABASE_URL` + `SUPABASE_ANON_KEY`); run with
   `flutter run --dart-define-from-file=config/dev.json`.

## Notes
- Stick to the **Approved packages** list above (flutter_bloc, get_it, go_router,
  supabase_flutter, app_links, url_launcher, dio, drift (+ sqlite3_flutter_libs,
  path_provider, path), flutter_local_notifications, timezone, flutter_timezone,
  flutter_localization, shared_preferences, flutter_secure_storage, connectivity_plus,
  permission_handler, logger, freezed_annotation, json_annotation — plus dev: build_runner,
  freezed, json_serializable, drift_dev, bloc_test, mocktail, very_good_analysis).
  Ask before adding anything else.
- Keep platform-specific code behind small abstractions registered in get_it,
  so the 5 platforms stay on one codebase.
- **Lint:** use `very_good_analysis` — in `analysis_options.yaml` add
  `include: package:very_good_analysis/analysis_options.yaml`. Keep the build
  lint-clean.

## Appendix — Keep-alive cron (historical proposal; superseded)
This appendix is retained only as design-handoff history. The current Phase 2 spec explicitly keeps a `keep_alive` table and keep-alive workflow out of scope; do not implement this section unless a later ticket/spec reintroduces it.

The original proposal was to set this up only once the app is built and the Supabase project is in real use.
Supabase pauses a free project after ~7 days with **no database activity**.
Dashboard logins and cached responses do **not** count — only a real query does.
Run an **external** scheduler that fires a trivial query well within that window.

Recommended: a GitHub Action on a cron schedule. Add `.github/workflows/keep-alive.yml`:

```yaml
name: supabase-keep-alive
on:
  schedule:
    - cron: '0 6 */3 * *'    # every 3 days (must stay under 7)
  workflow_dispatch:          # allow manual runs
jobs:
  ping:
    runs-on: ubuntu-latest
    steps:
      - name: Query the database
        run: |
          curl -sS -o /dev/null -w "%{http_code}\n" \
            "${{ secrets.SUPABASE_URL }}/rest/v1/keep_alive?select=id&limit=1" \
            -H "apikey: ${{ secrets.SUPABASE_ANON_KEY }}" \
            -H "Authorization: Bearer ${{ secrets.SUPABASE_ANON_KEY }}"
```

Setup:
- Add repo secrets `SUPABASE_URL` and `SUPABASE_ANON_KEY` (the anon key is safe to
  expose — it already ships inside the app).
- Historical assumption only: the design handoff expected a `keep_alive` table with an anon-read policy. The current `supabase/migrations/` intentionally does not define it because the Phase 2 spec excludes keep-alive from this scope.
- Keep the schedule at ~3 days, not 7, for margin.

Caveats:
- GitHub disables scheduled workflows after ~60 days with no repo commits — push
  occasionally, or add an external cron (e.g. cron-job.org) as a backup pinger.
- An in-database scheduler (pg_cron) cannot wake a paused/idle compute on its own,
  so the ping must originate from **outside** the project.
