# WireMit practical — Flutter app

A stable, null-safe Flutter app (mobile: Android + iOS) implementing the
practical brief: dashboard + card screens, an add-to-wallet flow, mock
identity verification with liveness, a shared in-repo UI package with a
component gallery, and a light/dark design system. Poppins is bundled;
no UI kits and no identity/liveness SDKs are used.

## Run it

Requires Flutter 3.35.1 (stable) / Dart 3.9.

```bash
flutter pub get
flutter run            # Android or iOS device/emulator/simulator
flutter analyze
flutter test           # unit + widget + golden
flutter test --update-goldens test/golden_test.dart   # regenerate goldens
```

- Android: `flutter run` on any API 21+ device/emulator (minSdk comes
  from the Flutter template). Biometrics need a device/emulator with a
  fingerprint or lockscreen enrolled; see the simulator note below.
- iOS: open `ios/Runner.xcworkspace` in Xcode, pick a team, run. Camera,
  Face ID and photo-library usage strings are already in `Info.plist`.

### Tested devices / environments

| Environment | Verified |
|---|---|
| Linux sandbox (this workspace), Flutter 3.35.1 | `flutter pub get`, `flutter analyze`, `flutter test` (unit, widget, golden) |
| Android/iOS physical devices | **Not run** — no hardware available in the build sandbox. Platform-plugin paths are coded defensively with fallbacks (below) but are unverified on hardware. |
| Android APK build | Attempted in the sandbox (JDK 21 + manually installed SDK 35): Gradle cannot reach Maven Central / the plugin portal from this sandbox (egress returns 403), so `assembleDebug` could not complete here. Run `flutter build apk --debug` in a networked environment to verify. |
| iOS/Android simulators | Not run here; flows are designed to complete on simulators (camera-less fallbacks). |

Run the app on a real device before any production claim; treat the
widget/unit/golden suites as the verified baseline.

## Debug switches (in-app, no special build)

Tap the bug icon (app bar or dashboard "Debug switches" row):

| Switch | Effect |
|---|---|
| Simulate repository failure | Next dashboard load / pull-to-refresh shows the error state with Retry |
| Empty activity | Dashboard shows the empty state (tap "Apply & reload") |
| Card not eligible for wallet | Wallet entry points show the not-eligible path; status chip updates |
| Liveness should fail | Selfie check ends in the failure-advice state |
| Liveness should time out | Selfie check ends in the timeout state |
| Simulate camera permanently denied | Capture step shows the permanently-denied panel with Open Settings |
| Apply & reload / Reset | Reloads dashboard data / clears switches + identity & wallet statuses |

Also on the liveness screen itself (debug builds): fail/timeout toggles +
"Restart check".

Reviewer shortcuts baked into demo copy: the wallet OTP screen states
"any 6-digit code except 000000"; the card screen's biometric prompt
falls back to a labelled "demo passcode" dialog on simulators.

## Architecture

```
lib/
  main.dart                  entry: prefs + repository + AppState wiring
  app.dart                   MaterialApp (system theme + override), app-switcher privacy cover
  core/
    debug_config.dart        debug switches (ChangeNotifier)
    formatters.dart          currency/date/masking (pure, unit-tested)
    validators.dart          OTP + document-file rules (pure, unit-tested)
    auth_service.dart        device auth (local_auth) + fake for tests
  data/
    models.dart              Customer / PaymentCard / ActivityItem
    banking_repository.dart  BankingRepository interface; JsonBankingRepository
                             (900 ms simulated delay + failure switch) and Fake for tests
  state/app_state.dart       dashboard phase/data, hide-balance, themeMode,
                             identityStatus, walletStatus (all persisted)
  features/
    dashboard/               balance, status chips, card tile, lazy 1,000-row activity
    card/                    masked details, biometric reveal (30 s auto-hide)
    wallet/                  summary → terms → OTP → processing → success/failure
    identity/                document → capture/upload → review → mock liveness
                             liveness_controller.dart, image_store.dart (AES staging)
    gallery/                 every mcf_ui component, all states, light/dark
  widgets/debug_sheet.dart   debug panel UI
packages/mcf_ui/             shared tokens + components (Flutter-only deps)
assets/data/                 customer.json, card.json, activity.json (1,000 seeded rows)
test/                        formatters/validators, liveness, widget, wallet, golden
```

Data flows: screens read `AppState`; flows write results back via
`setIdentityStatus` / `setWalletStatus`, which persist and repaint the
dashboard/card chips.

## Design system

- Tokens: `packages/mcf_ui/lib/src/tokens.dart` is the single source for
  light/dark semantic colours (`AppColors` ThemeExtension), spacing
  (4-pt grid), radii, and motion. Components never hard-code colours.
- Typography: Poppins; type scale in `packages/mcf_ui/lib/src/theme.dart`.
- Touch targets ≥ 48 dp; outlined Material icons only; layouts scroll and
  wrap, verified at 360 px wide with 200% text scaling (widget test).
- Theme: system by default; System/Light/Dark override in the dashboard
  and gallery, remembered across launches.
- WCAG AA — every text-bearing token pair, both themes (scripted
  relative-luminance check, 2026-12-12):

  Light: body 17.7, muted 7.7, on-primary 6.7, on-primary-container 10.0,
  success-container 8.5, warning-container 8.3, error-container 9.0,
  info-container 8.8, success text 6.0, error text 6.6, wallet 21.0.
  Dark: body 17.1, muted 11.9, on-primary 9.0, on-primary-container 9.2,
  success-container 9.7, warning-container 10.0, error-container 10.3,
  info-container 9.1, wallet 21.0. (All ≥ 4.5:1.)

- States, not just happy paths: loading skeletons, error+retry, empty,
  disabled/loading buttons, OTP attempts-left + 3-strike failure,
  permission denied/permanently-denied, liveness timeout/failure advice,
  card-not-eligible, already-in-wallet.

## Privacy & security handling

- Card details are masked everywhere by default (`•••• last4`). Revealing
  them requires device authentication (biometrics or passcode via
  `local_auth`) and auto-hides after 30 s; backgrounding hides instantly.
- App switcher: Android `FLAG_SECURE` (no screenshots/recents snapshot);
  all platforms get a lifecycle privacy cover in the app root.
- Card PAN/CVV are never logged (no log/print statements touch them) and
  the bundled PAN is the published `4242…` test number, demo-only.
- Identity images: AES-CBC encrypted before storage (random IV per file,
  key in `flutter_secure_storage`), ciphertext-only staging files,
  deleted on submission or abandonment. File contents are never logged.
- Camera permission is requested just-in-time behind a rationale; the
  flow always offers the upload alternative.

## Performance

- Observation: the dashboard carries 1,000 activity rows. The list is a
  `SliverList.builder`, so only visible rows build; row widgets are
  const-friendly and token lookups are per-build. JSON parsing of the
  1,000-row file is a few ms — measured implicitly by the 900 ms simulated
  delay dominating first paint (skeleton shown meanwhile).
- Improvement levers if this were production: parse activity in a
  background isolate, paginate the repository contract, and image-cache
  the document preview. None were needed for the brief's scale.

## Package choices (and removal cost)

Kept deliberately small; `mcf_ui` itself depends on Flutter only.

| Package | Used for | Removal cost |
|---|---|---|
| `shared_preferences` | persisted prefs (hide balance, theme, statuses) | Low — swap for secure storage / a file |
| `local_auth` | biometric/passcode gate for card reveal | Medium — platform channel rewrite |
| `permission_handler` | camera permission + open settings | Medium |
| `image_picker` | platform camera/gallery capture | Low–Medium |
| `file_picker` | JPG/PNG/PDF upload | Low |
| `path_provider` | encrypted staging directory | Low |
| `flutter_secure_storage` | AES key storage | Low |
| `encrypt` | AES-CBC staging encryption | Low (pure Dart) |

No state-management, routing, UI-kit or liveness packages: navigation is
the template `Navigator`, state is one `ChangeNotifier`.

## UX rationale (short)

- Status first: identity and wallet chips sit above the fold on the
  dashboard and update in place after each flow, so progress is legible.
- One obvious next action per screen (Verify identity / Show details /
  Verify & add card), with failure screens that say what to do next.
- Demo-honest copy: simulator/no-camera/no-biometric fallbacks say what
  is being simulated instead of silently failing.
- Accessibility: live-region announcements for liveness prompts and OTP
  errors, labelled icon buttons, colour never the only signal (icons +
  text in chips), reduced-motion respected in skeletons/step pulses.

## Assumptions

- "Any six-digit code except 000000" is taken literally (see wallet flow).
- Wallet product name comes from the host platform (`Apple Wallet` on
  iOS, `Google Wallet` elsewhere); no trademarked button artwork bundled.
- Sample data is invented; balances are USD, locale en_GB-style dates.
- Liveness "detection" is simulated — poses auto-complete; see
  unfinished work.

## Unfinished / next steps

- Run on physical Android + iOS hardware; verify camera, Face ID/fingerprint,
  permission prompts and haptics end-to-end (not possible in the sandbox).
- Replace mock liveness with a real on-device pose classifier behind the
  existing `LivenessController` interface; replace JSON repository with a
  real API behind `BankingRepository`.
- Live camera preview inside `McfCameraFrame` (currently the platform
  camera UI framed by the guide overlay) for a tighter capture UX.
- Freeze-card is local UI state only; wire to the card service.
- Golden tests cover one component family in both themes; extend to the
  button/code-input if the suite grows.

## Decisions & AI use

See `DECISIONS.md` (dated log incl. dead ends) and `AI_USAGE.md`
(truthful AI-use disclosure).
