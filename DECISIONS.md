# Decisions log

Dated, append-only record of decisions, changes of direction and dead ends.

## 2026-12-12 — Project setup

- Chose Flutter 3.35.1 (stable) / Dart 3.9, sound null safety throughout.
  Mobile targets only are configured as deliverables (Android + iOS);
  `web/`, `linux/`, `macos/`, `windows/` exist from `flutter create` but
  are not the acceptance target and are not claimed as supported.
- No prebuilt UI kits, no identity/liveness SDKs. All components are
  hand-built on Material 3 primitives inside the in-repo `mcf_ui` package.
- Poppins (Regular/Medium/SemiBold/Bold) bundled from the Google Fonts
  repo into `assets/fonts/` and declared with weights in `pubspec.yaml`.
  *Dead end avoided:* `fonts.google.com/download` zip endpoint is
  unreliable; raw GitHub TTFs under `ofl/poppins/` work deterministically.

## 2026-12-12 — Architecture

- Repository interface (`BankingRepository`) with `JsonBankingRepository`
  (bundled JSON, 900 ms simulated delay, debug failure switch) and an
  in-memory `FakeBankingRepository` for tests. Screens never touch assets
  directly, so a real API drops in behind the same interface.
- Activity: exactly 1,000 items generated deterministically (seed 42,
  `tool/generate_activity.py`) and shipped as `assets/data/activity.json`.
  Dashboard renders it with `SliverList.builder` (lazy) — parsing 1,000
  rows takes a few ms; building is lazy so scroll stays smooth.
- State: a single `AppState extends ChangeNotifier`, no state-management
  package. Rationale: one screen stack + two flows; a package would add
  removal cost without adding clarity here. Preferences (hide-balance,
  theme override, identity/wallet status) persist via SharedPreferences.
- Debug switches live in `DebugConfig` + an in-app Debug panel (bug icon /
  dashboard row), so every failure path is reachable by reviewers with no
  special build: repository failure, empty activity, card-not-eligible,
  liveness fail, liveness timeout, camera permanently denied, resets.

## 2026-12-12 — Design system

- All semantic colours live in one place:
  `packages/mcf_ui/lib/src/tokens.dart` (`AppColors` light/dark as a
  `ThemeExtension`, plus spacing/radii/motion tokens). Components read
  tokens only — no raw hex in widgets.
- Verified every text-bearing token pair against WCAG AA (≥ 4.5:1) in
  both themes with a scripted relative-luminance check (see README
  table). Decorative outlines are intentionally below text contrast and
  are never used for text.
- Theme: system by default, remembered in-app override
  (System/Light/Dark segmented control), per the brief.
- Icons: Material `*_outlined` set only, for the specified outlined style.

## 2026-12-12 — Wallet flow

- Platform wording via `defaultTargetPlatform`: iOS → "Add to Apple
  Wallet", otherwise "Add to Google Wallet", with a neutral wallet icon
  (no trademarked logo artwork bundled). `McfWalletButton` accepts an
  explicit platform override for the gallery/tests.
- OTP rule implemented literally from the brief: any 6 digits except
  `000000` passes; each `000000` consumes one of three attempts; the
  third failure lands on the failure state with retry.
- Card-not-eligible is a first-class state (from bundled JSON flag or
  the debug switch), reflected on dashboard + card screens; an
  already-added card shows "In your wallet" and is never re-offered.
- Card reveal: `local_auth` with `biometricOnly: false` (device passcode
  fallback). Simulators without biometrics get an honest "demo passcode"
  dialog instead of a dead end. Reveal auto-hides after 30 s with a
  visible countdown; app-switcher/background also hides immediately.
- Android: `FLAG_SECURE` in `MainActivity` + `FlutterFragmentActivity`
  (required by `local_auth`). iOS: lifecycle privacy cover in the app
  root (no `FLAG_SECURE` equivalent). PAN/CVV are never logged — there
  are no log statements touching card data anywhere (grep-verifiable).

## 2026-12-12 — Identity verification

- Mock liveness: a pure-Dart state machine (`LivenessController`) with
  randomised pose sequences (shuffled, no repeats), per-pose timeout,
  progress, debug fail/timeout. No camera ML is claimed; poses
  auto-complete to simulate detection so the flow is completable on
  simulators. A production build would feed a real classifier into the
  same controller interface.
- Capture uses the platform camera UI (`image_picker`) framed by the
  in-app `McfCameraFrame` guide (there is no live-preview dependency);
  without a camera it falls back to the gallery picker with a notice.
  Upload via `file_picker` (JPG/PNG/PDF, ≤ 5 MB validated in pure Dart).
- Permission is just-in-time: rationale first, then the system prompt;
  denied and permanently-denied states each offer Open Settings
  (`permission_handler`) and the upload alternative.
- Encrypted staging (`EncryptingFileImageStore`): AES-CBC via the
  `encrypt` package, random IV per file, key in `flutter_secure_storage`,
  ciphertext-only files in app-documents staging. Deleted on submit and
  on abandon (confirm dialog + dispose safety net). An in-memory variant
  with identical crypto backs tests/plugin-less environments.
- *Dead end:* an early draft of the liveness timeout raced two equal
  timers (non-deterministic). Rewritten as an explicit forced-timeout
  branch vs a real `Future.any` race; unit tests cover pass/fail/timeout.

## 2026-12-12 — Testing & CI

- Unit: formatters, OTP/file validators, image-store staging, liveness
  pass/fail/timeout/cancel. Widget: dashboard load + hide-balance,
  dashboard error→retry recovery, empty state, wallet success,
  wallet 3-strike failure, 360 px @ 200% text layout. Golden:
  `McfStatusChip` + `McfAmountDisplay` in light and dark.
- CI (`.github/workflows/ci.yml`): Flutter 3.35.1 pinned,
  `pub get` → `analyze` → `test` on every push/PR.
- Goldens are generated with the pinned Flutter version; CI runners use
  the same version for determinism.

## 2026-12-12 — AI use

- The app was built with an AI coding assistant (see `AI_USAGE.md` for
  the truthful breakdown). All design-token contrast ratios, test
  outcomes and SDK versions recorded here were verified by running the
  tools in this workspace, not taken on trust.
