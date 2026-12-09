# AI Usage Log & Engineering Workflow

## Overview: Context-Driven AI Governance
Rather than treating AI as an unconstrained code generator, I anchored the entire development lifecycle around explicit architectural guardrails (`AGENTS.md`, `CLAUDE.md`, and `DESIGN.md`). Providing these specification files upfront ensured that every generated module strictly respected:
* **Feature-First Clean Boundaries:** Strict isolation under `lib/src/features/notices/{data,domain,presentation}` with zero data-layer leakage into UI screens.
* **Design System Discipline:** Zero magic numbers or hardcoded hex values—enforcing `AppColorsExtension` (`context.appColors`), `AppSpacing`, `AppBorders`, and semantic typography tokens.
* **Targeted Dependency Control:** Reconciling the starter template's conventions against the assignment's mandatory stack (`flutter_riverpod` + `riverpod_annotation` codegen, `freezed`, `dio`, `go_router`, `easy_localization`) without introducing redundant abstractions.

All AI outputs were treated as untrusted drafts—reviewed line-by-line, audited against static analysis (`flutter analyze`), and verified across light/dark themes and failure edge cases.

---

## Sequential Prompt Log

### Phase 1: Context Grounding & Dependency Pruning

#### Prompt 1: Establishing Architectural Guardrails & Pruning Unused Services
> "I am adapting an existing Flutter scaffold governed by `AGENTS.md`, `CLAUDE.md`, and `DESIGN.md` for a single-screen mock-data assignment (`Notice 101`). Audit the starter template against the project brief: identify which cloud/hardware dependencies (`firebase_*`, `flutter_dotenv`, `geolocator`, `image_picker`, `device_info_plus`, `flutter_secure_storage`) must be stripped out, while preserving the required Riverpod codegen, Freezed, Dio, GoRouter, SharedPreferences, and `easy_localization` stack."

* **Engineering Intent:** Prevent dead code, unused native permissions, and build bloat before writing any feature logic.
* **Verification & Action:** Executed `flutter pub remove` on unused plugins, deleted orphaned service singletons under `lib/src/services/`, and cleaned barrel exports (`packages_imports.dart`, `services.dart`).

---

#### Prompt 2: Refactoring Bootstrap, Middleware & HTTP Client Setup
> "Following the removal of Firebase and connectivity services, refactor `AppConfig`, `main.dart`, and the `runTask` middleware so that: (1) `AppConfig` initializes a standalone `Dio` instance ready for a custom `HttpClientAdapter` without `.env` dependencies, (2) `main.dart` cleanly dismisses `FlutterNativeSplash` without relying on an auth session listener, and (3) `runTask` removes `InternetConnectionService` checks."

* **Engineering Intent:** Maintain clean app initialization order (`EasyLocalization` $\rightarrow$ `AppConfig.init()` $\rightarrow$ `runApp`) while eliminating dead auth/network hooks.
* **Verification & Action:** Manually inspected `AppConfig.init()` and `_bootstrap()` to ensure deterministic startup and proper `DioLoggingInterceptor` attachment.

---

### Phase 2: Data Modeling & Deterministic Mock Networking

#### Prompt 3: Bilingual Mock Dataset & Stateful `Dio` `HttpClientAdapter`
> "Create a 12-item localized mock dataset (`assets/mock/notices.json`) with English (`title_en`, `body_en`) and Bangla (`title_bn`, `body_bn`) fields plus optional attachment links. Alongside it, implement a custom `Dio` `HttpClientAdapter` (`MockNoticeAdapter`) that handles `GET /notices`, `GET /notices?filter=unread`, `POST /notices/{id}/read`, and `POST /notices/read-all`, maintains read flags in memory, hydrates persisted read IDs from disk, and exposes a deterministic `failNextRequestOnce` switch."

* **Engineering Intent:** Mock at the HTTP transport boundary (`HttpClientAdapter`) rather than stubbing repositories so the entire JSON deserialization, DTO-to-Entity mapping, and error pipeline is exercised realistically.
* **Verification & Action:** Registered `assets/mock/` in `pubspec.yaml` and wired `MockNoticeAdapter` into `AppConfig.dio`.

---

#### Prompt 4: Domain Contracts, Immutable Models & Local Persistence
> "Following the `feature-first` layout in `AGENTS.md`, generate the `notices` domain and data layers: a `Freezed` `Notice` domain entity with locale helpers, an abstract `NoticeRepository` interface, a `NoticeDto` with explicit `@JsonKey` mappings, a `NoticeLocalStorage` wrapper around `SharedPreferences`, and `NoticeRepositoryImpl` to synchronize in-memory API state with disk persistence across app restarts."

* **Engineering Intent:** Enforce strict separation between transport models (`NoticeDto`) and pure domain entities (`Notice`), ensuring read states survive cold restarts.
* **Verification & Action:** Ran `dart run build_runner build` and audited `NoticeRepositoryImpl` to verify that explicit read/unread overrides persist accurately.

---

### Phase 3: Design System Alignment & Presentation State

#### Prompt 5: Extending Theme Palette Tokens (`DESIGN.md` Compliance)
> "Per `DESIGN.md`, avoid hardcoded hex colors in feature widgets. Extend `AppColorsExtension` and `AppPalettes` (light and dark) in `lib/src/theme/color_schemes.dart` to define semantic tokens for the required palette (`#0891B2`, `#E6F6FA`, `#0F2530`, `#E5484D`) covering unread card surfaces, non-color unread badges, and alert/error states."

* **Engineering Intent:** Keep light and dark mode parity centralized in `ThemeExtension` so UI components remain declarative and theme-driven.
* **Verification & Action:** Updated `App.dart` seed color to `#0891B2` and verified contrast tokens across light and dark modes.

---

#### Prompt 6: Optimistic UI Notifier, Concurrency Guard & Screen Architecture
> "Implement the `@riverpod` `NoticeBoard` notifier and `NoticesScreen` presentation widgets (`NoticeCard`, `NoticeSkeletonList`, `NoticeEmptyView`, `NoticeErrorView`) with full `en.json` and `bn.json` localization keys. Enforce these invariants: (1) `NoticesScreen` never imports the `data` layer, (2) tapping a notice expands it in place and marks it read optimistically, (3) `inFlightIds` prevents duplicate taps, (4) failed saves revert to unread with a `Retry` snackbar, and (5) unread status is communicated via typography, indicator dot, and pill badge—not color alone."

* **Engineering Intent:** Deliver responsive, race-condition-free UX while strictly adhering to architectural boundaries and accessibility requirements.
* **Verification & Action:** Verified swipe-to-toggle with undo, pull-to-refresh skeletons, `"You're all caught up"` empty view, and deterministic failure rollback via the AppBar debug toggle.

---

### Phase 4: Codegen Reconciliation & Static Analysis Hygiene

#### Prompt 7: Resolving Codegen Signatures & Static Analysis Warnings
> "Resolve the `riverpod_generator` base class naming (`_$NoticeBoard` $\rightarrow$ `noticeBoardProvider`) in `NoticesScreen`, add explicit generic type arguments to `Future<void>.delayed` in `MockNoticeAdapter` to clear `inference_failure_on_instance_creation`, and verify a clean `dart format .` and `flutter analyze` pass."

* **Engineering Intent:** Ensure zero lint warnings, clean code generation, and reproducible builds before final submission.
* **Verification & Action:** Executed `flutter clean && flutter pub get`, regenerated `.g.dart` / `.freezed.dart` outputs, formatted all Dart files, and confirmed `flutter analyze` reported **0 issues**.
