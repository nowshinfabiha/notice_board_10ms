# Notice 101 — Single-Screen Student Notice Board

A calm, scannable, single-screen Flutter notice board built with strict feature-first clean architecture, optimistic UI updates with deterministic rollback, offline read-state persistence, and bilingual localization (English & Bangla).

---

## Architecture & Engineering Decisions

### 1. Feature-First Layered Architecture
The codebase follows strict separation of concerns under `lib/src/features/notices/{data,domain,presentation}`:
* **Domain Layer (`domain/`):** Pure Dart `Freezed` entities (`Notice`) and repository contracts (`NoticeRepository`). Zero dependencies on Flutter UI, Dio, or local storage.
* **Data Layer (`data/`):** Implements `NoticeRepository` via `NoticeRepositoryImpl`, bridging an in-memory `Dio` `HttpClientAdapter` (`MockNoticeAdapter`) and local disk persistence (`NoticeLocalStorage` backed by `SharedPreferences`).
* **Presentation Layer (`presentation/`):** Driven by code-generated Riverpod notifiers (`@riverpod`) and thin, declarative widgets. **Screens never import the data layer**—dependency wiring is isolated at the provider boundary.

### 2. Deterministic Mock Networking & State Persistence
* **Custom `HttpClientAdapter`:** Rather than mocking at the repository level, `MockNoticeAdapter` intercepts actual `Dio` requests (`GET /notices`, `POST /notices/{id}/read`, `POST /notices/read-all`). This validates the full serialization pipeline (`NoticeDto` $\rightarrow$ `Notice`), HTTP status handling, and interceptors.
* **Cross-Session Persistence:** Read/unread mutations are persisted in `SharedPreferences` and hydrated into the mock adapter on bootstrap so read states survive cold app restarts.
* **Deterministic Failure Testing:** Instead of flaky random errors, a debug switch (`failNextRequestOnce`) in the AppBar arms the next network call to fail with HTTP `500`, allowing repeatable verification of error states and optimistic rollbacks.

### 3. Optimistic UI, Rollback & Concurrency Guard
* **Instant Feedback:** Tapping an unread notice expands the card in place (`AnimatedCrossFade`) and immediately decrements the unread badge without waiting for network latency.
* **In-Flight Double-Tap Protection:** Active notice IDs are tracked in an `inFlightIds` set inside `NoticeBoardState` (alongside an `isMarkingAll` lock for bulk actions), preventing duplicate network mutations on rapid taps.
* **Graceful Rollback:** If a save fails, the notifier reverts the mutated item(s) to their pre-mutation snapshot and surfaces a non-intrusive floating `SnackBar` with a `RETRY` action—never exposing raw exceptions to the user.

### 4. Accessibility, Theme & Localization
* **Non-Color Unread Signifiers:** Unread notices combine surface elevation/tint (`#E6F6FA` in light mode) with typographic weight (`w700` vs `w500`), a leading indicator dot, and a `"New"` pill badge so status remains unmistakable without relying on color alone.
* **Theme-Driven Design System:** All colors, semantic extensions (`AppColorsExtension`), and light/dark surfaces are resolved from `ThemeData` with zero hardcoded hex values in widget trees.
* **Bilingual Support:** Full English (`en`) and Bangla (`bn`) support via `easy_localization` with dynamic locale switching and zero hardcoded user-facing strings.

---

## How to Run

### Prerequisites
* Flutter SDK (latest stable, Dart 3+)
* iOS Simulator / Android Emulator or physical device

### Setup & Execution
1. **Install dependencies:**
   ```bash
   flutter pub get
   ```
2. **Run code generation (Riverpod, Freezed, JSON Serializable):**
   ```bash
   dart run build_runner build
   ```
3. **Verify formatting and static analysis:**
   ```bash
   dart format .
   flutter analyze
   ```
4. **Launch the application:**
   ```bash
   flutter run
   ```

### Testing States & Edge Cases
* **Loading State (Skeletons):** Initial fetch and pull-to-refresh include a configurable delay (default `5s` per spec) displaying `Skeletonizer` placeholders.
* **Error State & Rollback:** Tap the **bug icon** in the top-right AppBar to arm a one-time simulated `500` failure:
  * Pulling to refresh triggers the full-screen **Error State** with a `Retry` button.
  * Tapping an unread notice or `Mark all read` demonstrates **optimistic UI followed by automatic rollback** and a `Retry` snackbar.
* **Empty / Caught-Up State:** Select the **Unread** filter after reading all notices to verify the `"You're all caught up"` empty state.
* **Language & Theme:** Use the `বাং / EN` toggle in the AppBar to switch locales at runtime, and toggle system appearance to verify Light/Dark mode parity.


---

## Screenshots & 30-Second Walkthrough

### Demo Recording
* **30-Second Screen Recording:** [Watch Demo Video](https://drive.google.com/file/d/1JOQRxTu1WfFyRII_F2hKbdt6ooeyK2LS/view?usp=sharing) *(covers initial skeleton loading, in-place notice expansion, optimistic read with rollback & retry, filters, Bangla localization, dark mode, and cold-restart persistence)*

### Screen States (Single Device)

| 1. Loading State (Skeletons) | 2. Notices Feed (Unread & Read) | 3. Notice Opened (In-Place) | 4. Save Failed (Rollback + Retry) |
| :---: | :---: | :---: | :---: |
| <img src="screenshots/01_loading.jpg" width="200" alt="Loading Skeletons"/> | <img src="screenshots/02_notices_list.jpg" width="200" alt="Notices List"/> | <img src="screenshots/03_notice_opened.jpg" width="200" alt="Notice Opened"/> | <img src="screenshots/04_save_failed_rollback.jpg" width="200" alt="Rollback Snackbar"/> |

| 5. Unread Caught-Up State | 6. Error State (With Retry) | 7. Bangla Localization | 8. Dark Mode |
| :---: | :---: | :---: | :---: |
| <img src="screenshots/05_caught_up_empty.jpg" width="200" alt="Caught Up State"/> | <img src="screenshots/06_error_state.jpg" width="200" alt="Error State"/> | <img src="screenshots/07_bangla_locale.jpg" width="200" alt="Bangla UI"/> | <img src="screenshots/08_dark_mode.jpg" width="200" alt="Dark Mode"/> |

---

## What I Would Do With More Time
* **Widget & Notifier Unit Tests:** Add comprehensive unit tests for `NoticeBoardNotifier` (verifying optimistic rollback race conditions and double-tap locks) and golden/widget tests for light/dark themes and Bangla typography overflow.
* **Offline Mutation Queue:** Persist failed `markAsRead` intents in local storage and replay them automatically when connectivity returns rather than relying solely on manual snackbar retry.
* **Relative Time Formatting:** Replace static `published_at` strings with locale-aware relative timestamps (e.g., *"2h ago"* / *"২ ঘণ্টা আগে"*) computed against `server_time`.

---

## AI Usage Log
All AI prompts used during architecture setup, refactoring, and implementation are documented sequentially in [`AI_USAGE_LOG.md`](./AI_USAGE_LOG.md).
