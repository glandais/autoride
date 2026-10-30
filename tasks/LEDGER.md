# AutoRide — Project State Ledger

**Date**: 2026-08-31
**Branch**: `develop` @ `d6a53f7` (clean tree)
**Toolchain**: Flutter 3.47.2 / Dart 3.13.2
**Gates at time of audit**: `flutter analyze` → *No issues found!* · `flutter test` → *190/190 passed* · line coverage 869/1698 = **51.2%**

> **Remediation status (2026-08-31)**: steps 1–3 of §5 are done — see the **Remediation log** below. Sections 1–4 are the audit snapshot at `d6a53f7` and are intentionally left unmodified; consult the log for which findings are since closed.

## Remediation log

Executed the same day as the audit, one commit per step, each by an Opus subagent whose changes were reviewed and gate-checked before committing. Gates after step 3: `flutter analyze` clean, **191/191 tests** (+1 regression test).

| Step | Commit | Findings closed | Notes |
|---|---|---|---|
| — | `3cb0aad` | — | This ledger added. |
| 1 — tracker truth | `b84bc88` | L-019, L-020, L-036, L-037, L-041 (annotated), L-053 (annotated), L-054 | T041 added as ⚠️ Blocked with the three maintainer decisions; T006/T013 reopened. Honest count is `Blocked: 3` (T006, T013, T041), not the `Blocked: 1` §5 step 1 suggests. T029/T033 kept ☐ with status notes; the T033 dependency of T038/T039 recorded as a caveat, not silently dropped. |
| 2 — docs truth | `9fcfd6e` | L-021, L-028 (README side), L-038, L-039, L-040, L-052, L-055, L-056 | `docs/` needed no changes (L-065 re-verified). Corrections to this ledger's own claims: L-039's build_runner drift was in **10** places, not 5; L-055's "three map widgets" is two widgets plus one screen; L-021 omits that `tflite_flutter` *is* declared in pubspec (unused). README's false "Force start" line (L-001's doc surface) also future-tagged. |
| 3 — bounded code fixes | `11e74b7` | L-008, L-009, L-016, L-022, L-023, L-025, L-029, L-030, L-031, L-042, L-044, L-046; L-012/L-024 annotated (`TODO(T041)`, nothing deleted) | 34 files, +758/−150. L-042's strict modes surfaced one real bug (a `dynamic` `Trip` field), fixed. L-028's manifest side (undeclared `ACTIVITY_RECOGNITION` still modelled in the permission layer) and L-043 remain open — not on the step-3 list. **Caveat on L-008**: the retry path has no test; the buffer is only fillable through the un-injectable `locationStream(ref)` call (L-002), testable after T041 #5. |
| 4a — T041 #5+#2 | `7afb833` | L-002, L-003, L-005, L-010; L-015 and the L-008 test caveat closed (tests 191→219) | All six call sites providerized; trip-scoped `ref.keepAlive()`. Discovery contradicting the blocked doc's option list: Riverpod 3 deactivates `ref.listen` subscriptions when the last listener leaves even under keepAlive, so session streams are container-owned and closed by hand — option 1 (`keepAlive: true`) would have had the same silent-starvation defect. |
| 4b — T041 #3+#4 | `529db42` | L-004, L-006 (tests →227) | GPS gating in the coordinator (decision b), `GPSController` + test deleted; power modes drive location settings and sensor Hz; named `distanceFilterLowPower`/`CriticalPower` added, dead `distanceFilter` removed (part of L-024). |
| 4c — T041 #11+#7/#8 | `da3ad62` | L-001, L-007; L-025's follow-up (marker no longer defeats the gate); L-045 partially (`AutoDetectionState` is freezed) (tests →245) | `AutoDetectionController` + `automaticDetectionEnabled` setting (default ON, decision c); manual start button; coordinator no longer suspends mid-trip so auto-pause/stop is reachable; isolate reduced to notification-holder per decision (d), `location_tracking_provider` deleted. Replaced the unread `autoStartEnabled` tile (field kept for now). |

| 5a — unit-test recut | `a3dd31c` | L-014, L-026, L-011 (test side) | Database tests run the production schema (`onCreate`/`onUpgrade` made public — rename only; DDL helper reduced to zero SQL); real `CyclingPatternDetector` tests pin the layer-3 quirk **and a new consequence: hardcoded speedScore 0.5 also makes the walking/driving classification arms unreachable** (extends L-011); sensor/permission tests exercise their real units via platform-interface seams. Coverage: database 0→29/31, detector 0→80/89, sensors 19→41/43, permissions 0→58/58. Ledger correction: L-026's "0/37 on SensorService" was already stale after T041 part 1 (19/43 at start). |
| 5b — widget tests | `99eae4c` | L-013 (started) | 25 `testWidgets` (repo had zero): onboarding permission flow incl. POST_NOTIFICATIONS paths, tracking screen idle/active/pause/stop, HomeShell tab-switch session guarantee. Shared fakes in `test/helpers/widget/`. T030 stays ⏳ — settings/history/detail screens and map interactions remain. |

| 6a — T039 iOS release | `1857040` | L-017 (code side), L-049 | Modeled on ../tribly/mobile: ios/fastlane beta+release lanes (ASC API-key auth instead of tribly's interactive session), export compliance verified HTTPS-only, iPhone-only targeting, automatic signing, publish_beta.sh does iOS-then-Android with commit/tag only after both. One-time manual steps remain (App ID/ASC record, API key, first-signing repair). **New finding**: Flutter 3.47 resolves `permission_handler_apple` via SPM, bypassing the Podfile's `PERMISSION_*` macros (`cc1c088` fix inert) — iOS permission prompts must be re-verified on device (`T041-device-validation.md` item 7); plausible TestFlight blocker. Also stale: T039's D2 premise and its deployment-target claim (toolchain auto-raised to iOS 15). |

| 6b — ASC verification | (read-only) | L-017 manual half re-scoped | Chrome + asc CLI against app 6761954840 (2026-09-01): **three of the four "one-time manual steps" were already done** — ASC record (2026-04-09, bundle id matches), App ID `WF72C6G7CS`, distribution cert (valid 2027-04-07), ASC API key (in keychain/`~/.blitz`), and a first upload already happened (two expired TestFlight builds, group `Test`). What actually remains for TestFlight: wire `ASC_*` env vars to fastlane; bump build number ≥ `+3` (train 1.0.0 already holds builds 1 and 2); no App Store provisioning profile yet (automatic signing should mint one). For store submission: 33 `asc validate` errors, App Privacy questionnaire never started, pricing/availability unset, ASC version `1.0` vs pubspec `1.0.0`, name `Autoride` vs `AutoRide` (cosmetic). App ID capability oddity: `IN_APP_PURCHASE` present, spurious. |

| 6c — store blockers cleared | `0966a0c`, `856f7a8` + ASC mutations | L-017 closed; L-018/L-050 remain (CI) | Build number → `+3`; ASC credentials wired via `~/.secrets/autoride-asc.env`. **TestFlight build 3 uploaded and VALID** (existing April profile reused — no signing repair needed). ASC surface: `asc validate` 33 → 3 errors (name AutoRide, version 1.0.0, metadata, App Privacy published per data-safety.md, age rating 4+, content rights, free + 175 territories). Remaining: review-details **phone number** (user input), build attach, screenshots. First on-device iOS run validated the permission prompts (SPM concern allayed for location/notifications) and caught a real bug — manual start before the recorder's build completed → null-check crash, fixed in `856f7a8` (build 3 still carries it). iOS listing copy now lives only in ASC (no git source); minOS rose 13→15 with the toolchain. |

| 6d — review details + build 4 | ASC mutations | — | App Review contact details completed (name/email/phone — the number stays out of git — plus reviewer notes: no sign-in, "Always" rationale, manual start as the no-motion test path, OSM attribution). `asc validate` now shows **2 blocking errors**: build attach and screenshots (plus one info: App Privacy publish state unverifiable via API — it was published through the UI). The maintainer launched the first full dual-platform `publish_beta.sh` run (build `1.0.0+4`, carrying the `856f7a8` crash fix); the script commits its own bump on success. Build 4 is the one to attach — build 3 carries the manual-start crash. |

| 7 — FGS covers the detection phase | (this change) | **L-067** (new) | `AutoDetectionController` now starts the Android foreground service as soon as the coordinator starts listening, not only while a trip records, and stops it when listening stops (setting off / permission revoked). Two notification phases (`AppConstants.notificationTitleDetecting`/`notificationContentDetecting` vs the trip's distance • duration). Manual-ride-with-detection-off behaviour is unchanged. Tests 331 → 339. |

| 8 — trip lifecycle in the database | (this change) | **L-068** (new) | `trips.status` (`active`/`completed`/`discarded`) added in schema **v2** with an `onUpgrade` that backfills existing rows as `completed`; the recorder inserts `active`, snapshots distance/max speed/provisional end time onto the row on the existing 30 s flush, and on stop either completes it or *deletes* a sub-`minTripDurationSeconds` false start (no end-of-trip notification for those, via `stopTrip(discarded: true)`); a new `TripRecoveryService` + `tripRecoveryProvider` closes trips left `active` by a process death, recomputing metrics from the persisted route points; every history/stats query now filters `status = 'completed'`. Tests 339 → 365. |

| 9 — the end-of-trip notification tells the truth | (this change) | **L-069** (new) | `TripStateMachine.stopTrip` no longer reads `tripRecorderServiceProvider` for the numbers it announces: the recorder now hands it the finalized `Trip` (`stopTrip({discarded, finalTrip})`). The old path read the recorder's live `TripMetrics` *after* `_stopRecording` had zeroed them, so the "trip recorded" notification announced 0 m / 0 s / 0 km/h (or, on a different interleaving, a value up to one metrics tick stale) — and, being wrapped in `whenData`, it emitted nothing at all (foreground notification included) whenever that provider was loading or in error. `cancelForegroundNotification()` is now unconditional, and the duplicated `active:`/`paused:` bodies are factored into one `_finishRecording`. Tests 365 → 370. |

| 10 — auto-pause works with a carried phone | (this change) | **L-070** (new) | `TripStopDetector` decides "stationary" over a **1.5 s sliding window** (`StationaryWindow`: accelerometer-magnitude std-dev + mean gyroscope magnitude) instead of one instantaneous 50 Hz sample, and a fresh GPS fix now outranks the sensors in both directions. The hard-coded 2 km/h literal became `stationarySpeedMaxKmh`. While the trip is *paused*, intermittent movement no longer resets the pause (`analyzeForTripStop(..., tripIsPaused: true)` from the coordinator's paused branch). Dead code removed: `TripStateMachine.hasPauseTimedOut()` (+ its test) and `AppConstants.stationaryThresholdSeconds`. Tests 370 → 376. |
| 11 — the app says when background location is insufficient | `4559820` | **L-071** (new); L-030's iOS half | `backgroundLocationStatusProvider` reads the *real* OS grant (`locationAlways` via permission_handler **plus** geolocator's accuracy) as `BackgroundLocationState` with `issue ∈ {alwaysMissing, preciseMissing, none}`, re-read on app resume and after every request. A banner above `HomeShell`'s navigation bar and the settings "Background location" switch (now bound to the OS grant, not the stored preference) show the platform-specific fix and open app settings. Fixed on the way: `PermissionRationaleDialog.show` double-popped (answer always `null`, caller's route removed), so the settings toggle had never worked. `Info.plist` gains `NSLocationTemporaryUsageDescriptionDictionary` (not yet requested from Dart). Podfile `PERMISSION_*` macros confirmed dead under SPM but harmless — the plugin's `Package.swift` derives them from `Info.plist`. Tests 376 → 402. Verified on iPhone 13 Pro. |
| 12 — the app survives its own first launch | (this change) | **L-072** (new) | `BackgroundLocationService.initialize()` awaits `notificationServiceProvider.future` before `configure()`. The foreground-service notification posts on `AppConstants.tripTrackingChannelId`, but that channel is created by `NotificationService.build()`, which nothing awaited: on a device where the channel did not already exist, `startService()` raised `CannotPostForegroundServiceNotificationException: Bad notification for startForeground` and Android crash-looped the process until `AppStandbyController` restricted the app — it simply vanished. Notification channels persist across launches, so every dev and TestFlight/Play device that had ever run the app was immune; only a **first launch after a clean install** hit it, i.e. exactly what a new Play Store user gets. Found on Pixel 6a (Android 17) after uninstalling the Play build to sideload a local release APK. |

| 13 — a trip records how long it stood still | (this change) | **L-073** (new) | `trips.pause_duration` (seconds, `INTEGER NOT NULL DEFAULT 0`) added in schema **v3**. `duration` has always been the *moving* time — the recorder subtracts the pauses before writing it — but the subtrahend lived only in `TripRecorderService`'s memory, so "45 min moving, 8 min stopped" was unreconstructible and the startup recovery had to assume `duration = end − start`. The recorder now writes the pause total on the final update *and* on the 30 s snapshot, so an interrupted trip recovers as `(end − start) − pauseDuration` (floored at 0, clamped to the surviving span) instead of over-counting every stop as ride time. Rounding fixed while in there: `_totalPauseDuration` is a `Duration` (ms) rounded once at the write, not `+= pauseDuration.inSeconds` per pause — ten 200 ms stops used to round away to 0 s and inflate the moving time. `Trip` gains `pauseDuration` plus `movingDuration` / `pausedDuration` / `totalDuration`, and the detail screen shows **Moving / Stopped / Total** tiles when `pauseDuration > 0` (otherwise the grid is unchanged, down to the "Duration" label). Tests 408 → 423 (+15). |
| 14 — a trip cannot outlive its GPS, and a finished trip resets the detectors | (this change) | **L-074** (new) | The coordinator now runs a **GPS-loss watchdog** on its existing 1 Hz supervisor: a recording (active *or* paused) trip with no fix for `AppConstants.gpsLossStopTimeout` (**10 min**) is finalized through the same `_finalizeAndStopTrip` path as an automatic stop, with an explicit warning log. The reference instant is the *reception* time of the last fix, or the trip's own start while none has arrived yet, so a slow first fix cannot end a ride. Two detector-reset bugs closed in the same file: `TripStartDetector.reset()` was called only on the `startRecording` **error** path, so a finished trip left `consecutiveDetections ≥ 3` in place and a single strong sample arriving within `tripStartDetectionWindowSeconds` of the last positive detection started the next trip on **one** sample (the streak rule silently defeated after every ride); and `TripStopDetector.reset()` is now called when a trip *starts*, not only when one ends. `TripRecorderService.stopRecording()` returns `Future<Trip?>` and logs a warning instead of throwing `StateError` when nothing is recording. Tests 423 → 430 (+7 coordinator tests, each mutation-checked: removing the watchdog tick or either detector reset fails them). || 15 — detection stops going blind for half the time | (this change) | **L-075** (new) | The trip-start path had a ~50 % duty cycle. `Detecting` was entered on the **first motion sample of any kind** (`_onMotionData`'s idle branch called `startDetecting()` before it had asked the detector anything), so a merely-carried phone sat in `Detecting` permanently; 30 s later `_checkDetectionTimeout` fired and did three things — returned to idle, **armed `tripStartCooldownPeriodSeconds` (30 s) of cooldown**, during which `analyzeForTripStart` returns `false` before computing anything, and tore the motion + GPS subscriptions down to restart them 100 ms later. The next motion sample re-entered `Detecting` and the cycle repeated for as long as anything moved the phone, so a real departure landing in a cooldown was missed for up to half a minute, over and over. Three changes: (1) the cooldown is **removed from the timeout path** — nothing happened there, no trip was started, so there is nothing to back off from; (2) the cooldown is **moved to where a false start actually occurs** — `_finalizeAndStopTrip` now reads the `Trip` returned by `stopRecording()` and arms it when `status == TripStatus.discarded`, i.e. a trip that really started and was thrown away for being under `minTripDurationSeconds` (L-068); no cooldown was applied there before, which is the case that most deserved one; (3) `Detecting` is entered by `_analyzeForTripStart` only once the detector has **counted a detection** (`consecutiveDetections > 0`), so the phase means what the UI says it means ("Analyzing motion…") and a carried phone no longer generates a timeout every 30 s. The timeout itself stays at 30 s but now costs exactly one streak reset — no cooldown, no stream teardown, so detection is never interrupted. The confirmation rule (3 detections, ≤ 1/s, 5 s window) and `TripStartDetector`'s score formula are untouched. Also in this change: `wakelock_plus` **removed** from `pubspec.yaml` (zero call sites in `lib/`; its Android implementation is `FLAG_KEEP_SCREEN_ON` on the *activity window* and its iOS one `UIApplication.isIdleTimerDisabled` — a **screen** wake lock that does nothing without a foregrounded activity, so it could never have helped background sensor delivery, which `flutter_background_service_android`'s real `PARTIAL_WAKE_LOCK` already covers since L-067), and five constants with no consumer and an explicit `TODO(T041)` deleted: `movementThreshold`, `tripStartGpsGracePeriodSeconds`, `onboardingPageCount`, `onboardingAnimationDuration`, `onboardingPageTransitionDuration`. Tests 430 → 448. |

| 16 — a trip starts where the riding started | (this change) | **L-076** (new) | Every automatic ride used to be clipped at the front. The coordinator opens the GPS gate on the first moving sample and keeps only the *last* fix (`_lastLocation`, for the start detector's speed score); the trip is confirmed 2-3 s later at the earliest and up to `detectionTimeoutSeconds` (30 s) later at the latest, and only then does `TripRecorderService` open its own location subscription, stamp `startTime = now` and begin counting distance from its **second** fix. Everything in between was discarded — typically **50-200 m and 10-40 s at the head of every trip**. The coordinator now keeps those fixes in a bounded `PreTripLocationBuffer` (new plain-Dart file next to `stationary_window.dart`; `AppConstants.preTripLocationBufferDuration` = 90 s and `preTripLocationBufferMaxPoints` = 64, two independent bounds), skims them to the tail starting at the first fix at `cyclingSpeedMin` (8 km/h) so the walk to the bike is not recorded, and hands that tail to `startRecording(priorLocations:)`. The recorder replays them chronologically through the **same** code path as live fixes — `_handleLocationUpdate`'s filter/accumulate half is factored into `_recordLocation`, so accuracy, speed-outlier and 15 m distance filters, distance, max speed and the route-point buffer all behave identically — and back-dates `startTime` to the first point that survived those filters (`now` if none did), with one immediate `updateTrip` so a process death in the first 30 s recovers the real start. The buffer is emptied at the gate closing, on a location-stream error, at hand-over, when a trip ends and while one is recording (the gate is pinned open then and the recorder owns its own subscription). Manual start (`AutoDetectionController.startTripManually`) passes nothing and is unchanged: there is no trustworthy history behind a button press. Neither the score formula nor any detection threshold is touched. Tests 448 → 472 (+24). |


| 17 — the app can say what it did | (this change) | **L-077** (new) | An opt-in **audit log** (T043). `lib/core/audit/` holds the port — a static `AuditLog` with a lazy-closure API — and `lib/features/diagnostics/` the SQLite adapter, the gzip-streaming export and the settings section. Instrumented: the coordinator (session, state transitions, GPS gate, fixes, detector evaluations, watchdog, detection timeout, cooldown, heartbeat), the recorder (trip lifecycle, back-dating, route points kept/dropped, flushes), the stop detector's stationary window, the battery optimiser, the location stream's resubscription, the auto-detection controller, settings changes, app lifecycle, and `Logger` itself. `debugLoggingEnabled` — dead since it was added — is replaced by `auditLogEnabled` + `auditLogLevel`. Tests 472 → 547. |

| 18 — the foreground service starts, and the log says which OS it means | (this change) | **L-078** (new) | `ios/Runner/Info.plist` declares `BGTaskSchedulerPermittedIdentifiers` = `dev.flutter.background.refresh`, without which the plugin's BGAppRefresh submit silently threw. `backgroundLocationServiceProvider` is `@Riverpod(keepAlive: true)`: autoDispose plus a bare `ref.read(...notifier)` destroyed it inside `await initialize()`, so the `state =` ending `startTracking` threw `UnmountedRefException` and `AutoDetectionController`'s catch swallowed it — the foreground service never started on the 2026-09-02 iPhone and Android was one scheduler tick away. `startTracking`/`stopTracking` guard their state writes with `ref.mounted`. The failure is now journalled (`fgs a:fail` with `ex`), every `fgs` line carries `plat`, and a new `perm` line with `k` = background reports the real OS grant (`alw`, `acc`, `issue`) on each session start and each change. Fixed on the way: `AutoDetectionController.build()` compared its new state against `state`, which throws "Tried to read the state of an uninitialized provider" on a first build — i.e. whenever the audit log was already installed, which is every cold start it exists to explain, and why neither iPhone session has a `perm` line at all; the previous value is held in a field instead. Tests 630 → 636. |
| 19 — a verbose log outlives its own session | (this change) | **L-085**, **L-086** (both closed) | T047. Three audit emits ran on the 50 Hz motion path — the stationary window verdict (`win`), the stop decision (`stop`) and the resume evaluation (`res`) — 136 674 of the 151 212 lines of the 2026-09-02 Pixel file, 90 % of it, for 26 minutes of recording, and enough for the 20 MB byte bound to silently delete that file's own launch header, `sess start`, `fgs` and `perm` lines. All three now carry the throttle `07fabee` gave `start`: one line per `detectionEvaluationInterval` (`win` per `auditWindowVerdictInterval`, 1 s), with every decision, every counter change and every change of verdict or deciding arm kept — the transitions are what the events are read for, and only the repeats between them are dropped. A retention purge is no longer silent either: it leaves an `aud {a:"purge", n, why:age|rows|bytes}` line, written after the deletion so it survives it. Verbose should now be ~2 MB/h where the same instrumentation *measured* ~6 — a projection from the line counts, not a device figure; the next verbose run is what confirms it. The auto-stop-from-pause decision is journalled on the way (a trip ended by `maxPause`, the way trip 6 ended, left no `stop` line at all), and `res` gains `mv`, the milliseconds of continuous movement the resume decision is actually made on — L-082 was believed to be a 100 ms defect that the `cm` counter — which the resume path never touches — could not show; T045 withdrew that finding (the resume rule was already a 5 s one), and `mv` now reports the quantity the decision is made on either way. Three honesty fixes with it (L-086): the `perm k:background` listener ignores the `AsyncLoading` that `refresh()` produces and drops a re-read that reports what the OS already reported (two identical lines per app resume); `bat` de-duplicates through a process-wide `BatteryAuditThrottle` that outlives the notifier's rebuild, so a session restart no longer writes the same reading twice, while an unchanged level still gets one line per 5-minute tick; and the stop/resume detector's pause clock is now `so` — seconds since the **stationary onset** — where it was `pd` and read like the trip's own `pau`, which counts from the pause *transition* `minPause` seconds later (schema `sv` 1 → **2**). `07fabee`'s "the configured rate exactly" is corrected rather than enforced: a sampling period is a request the OS rounds to its own rate (55.6 Hz backgrounded, 83 Hz foregrounded against a configured 50 on the Pixel; 51.4 Hz on the iPhone), so `hb` now carries `hz` and the measured rate is read as `mn / (dt / 1000)` against it. Holding the pipeline to the configured rate is a detection-and-battery decision and stays with T045. Tests 636 → 654. |
| 20 — one departure, one trip | (this change) | **L-080** (closed) | T044, the bounded half. The motion stream runs at ~50 Hz and `_onMotionData` is launched with `unawaited`, so every sample that arrived while `startRecording` was awaiting its `saveTrip` re-entered `_analyzeForTripStart` with the state machine still in `Detecting` and a detector still answering `shouldStart` — one departure, two `startRecording` calls, two database rows, and trip 5 left `active` for the next launch's recovery to close. `_activeTrip != null` could never have caught it: that field is assigned *from* the awaited result, and `hasActiveTrip` is the same guard one layer up, true only at `startTripWithId`. All three start paths now claim the departure **synchronously**, which is sufficient because neither the test nor the set can be interleaved on Dart's single thread: `TripRecorderService.startRecording` sets `_startInFlight` before its first `await`; `TripDetectionCoordinator._analyzeForTripStart` claims the same flag before the pre-trip buffer hand-off, re-checked after the detector's `await` because the guard at the top of the method only rejects samples arriving *after* the decision, not the one already parked on that future; and `startTripManually` claims before its audit line and before `await startListening()` — a double tap is otherwise indistinguishable from the coordinator's own race, and it used to write a second `trip start` line before being rejected. Everything that can throw between a claim and its release sits inside the `try`, and `startListening` clears the coordinator's flag as well: a claim released nowhere would have stopped detection for the life of the process, silently, since the early return also suppresses the `start` eval. The loser of a race is then told *which* failure it is: the recorder throws `TripAlreadyStartingError` (a `StateError`, so the existing double-start contract holds) and both callers skip their teardown on that type only. `hasActiveTrip` cannot answer that question — the rejection necessarily lands before the winner reaches `startTripWithId`, so it reads false in exactly the window it was meant to cover, and both error paths would have stopped the ride the other caller had just started; a manual tap that loses now returns quietly instead of raising a "Could not start the trip" snackbar over a trip that is starting. One rollback added as defence in depth and marked untested for the honest reason: a failure *after* `startTripWithId` would leave `_activeTrip` set (every later start rejected for the life of the process) behind a state machine saying `active` with nothing driving it, so the recorder's `catch` now unpublishes — no current path reaches it, because every await past that point already swallows its own failure. **Not device-validated**: the acceptance test is the next control run, where one departure must leave exactly one row and no `active` orphan. L-079 (walking scores as cycling) and L-081 (a 0 m trip is saved) are untouched and keep T044 open. Tests 654 → 664. |
| 21 — a ride the app has no record of | (this change) | **L-081** (half closed) | T044. `Trip.isValidTrip` asked one question — is this longer than `minTripDurationSeconds`? — and nothing looked at whether anything had been *recorded*, so the 2026-09-02 control run put two 0 m recordings in History as rides: trip 4 ran 627 s on a single fix the accuracy filter rejected, trip 6 ran 134 s without a fix at all. The same recordings were already deleted after a process kill — `TripRecoveryService.rebuildFromRoutePoints` has always refused to describe a ride from fewer than two points — so an enregistrement survived or not depending on how it ended. The getter becomes `isRideWorthKeeping(int routePointCount)`, applied by the live stop path and by recovery alike: too short, or fewer than `minTripRoutePoints` (**2**) points. Two is the code's own number, not a taste: `_recordLocation` accumulates distance only against a previous point, so a one-point recording reads 0 m whatever really happened, and 2 is the smallest count that *can* describe a movement. Still no minimum-distance rule — a 22 m ride is kept — because the question is whether the app has any record of a ride, not how far it went. The count had to be built: `_routePointBuffer.length` empties on every flush, so a cumulative `_routePointsRecorded` now feeds the decision, the `trip` line (`n`, without which a `discard` would not say what decided it) and `TripMetrics.routePointCount`, which was reporting the buffer's sawtooth to a field no UI reads. Two consequences followed the rule rather than the finding. `discarded` stopped meaning "false start": an eleven-minute ride through an urban canyon whose fixes are all rejected is discarded too, and arming `tripStartCooldownPeriodSeconds` on it would blind the detector for another 30 s just as the rider comes back into the open — the cooldown now tests the duration arm, and only that. And a *manual* stop used to end in silence, because the "trip recorded" notification is suppressed for a discarded ride (L-069): after confirming a dialog reading "0 m · 45:12" the user landed on an unchanged history with nothing to explain it, so the tracking screen now says which rule rejected the ride. **The other half of L-081 stays open**: both trips ended through a safety net rather than a decision (trip 4 by the L-074 watchdog at the full 600 s, trip 6 by `maxPause`), which is a *detection* failure of the same family as L-079 and belongs with the rest of T044/T045. Worth saying plainly, because this change makes it harder to see: such a recording used to leave two traces — an audit line and an aberrant history entry, and it is the second that got L-081 opened — where it now leaves only a `trip discard` line in an opt-in log. The next control run must count the `trip discard` lines carrying `n: 0`; if there are any, detection is still starting rides that are not there and the new rule is only hiding the result. `minTripPts` is in the header's `k` so that line stays readable three weeks later. Tests 664 → 674. |
| 22 — the sampling rate becomes a rate | (this change) | **L-086** rate leftover (closed); **L-082** withdrawn; **L-083** re-diagnosed, still open | T045. `motionDataStream` now holds itself to `PowerModeConfig.sensorSamplingRate` by dropping the surplus accelerometer samples, scheduling by slot (`nextSlot += period`) so the long-run average is the configured rate rather than drifting with every late sample. The battery arithmetic is the smaller half of the reason: 83 Hz foregrounded against a configured 50 is two thirds more coordinator passes than asked for. The larger half is that without it `sensorSamplingRate` was **decorative** — dropping from 50 Hz in `normal` to 20 Hz in `critical` only lengthened a *requested* period, and an OS free to round it to its own supported rate could hand back 55 Hz in either mode; the whole battery-mode ladder changed nothing the pipeline could feel. Nothing downstream counts samples (both windows age on wall time; the detectors count one detection per `detectionEvaluationInterval`), and `stationaryWindowMaxSamples` — 128, against ~125 at 83 Hz over 1.5 s — is now comfortably clear instead of nearly biting. **The risk this creates is in `critical` mode**, where 20 Hz becomes real for the first time: the 1.5 s window falls to ~30 samples and its Nyquist limit to 10 Hz, while `accelerationStdDev` is measuring exactly the high-frequency vibration of a rolling bike. 20 Hz has never been validated on a device, and a control run in `critical` is what would close it. `hb` gains `dr`, the drops, because `mn` is counted downstream of them and would otherwise read `hz` for ever — `(mn + dr) / (dt / 1000)` is what the OS delivered, `mn / (dt / 1000)` what the pipeline paid for, and without `dr` this change would have blinded the instrument that found L-086. Two hazards of pacing on a wall clock are handled: a forward jump (a suspension) resynchronises instead of firing a catch-up burst, and a **backward** jump — an NTP correction, which `clk` already journals past 2 s — resynchronises instead of refusing every sample until the clock catches up, which would have been minutes of silent detection death with `hb.mn` at zero and nothing saying why. Pacing on `AccelerometerEvent.timestamp` instead was considered and declined: it is a monotonic *uptime* (Android `uptimeMillis`, iOS `CMDeviceMotion`), so putting it in `AccelerometerData.timestamp` would make that field read as 1970-plus-uptime for every reader, and the batching it would guard against is not requested by the plugin (`registerListener` without `maxReportLatencyUs`). Tests 674 → 681. |
| 23 — iOS stops being suspended, and can come back | (this change) | **L-084** (closed, pending device) | T046. Two failures with one owner. (a) `_closeGpsGate` removed the only CoreLocation session in the process, so iOS suspended it 40 s later and the sensors that were supposed to re-open the gate stopped arriving — an absorbing state, with "Always" granted. The coordinator now hands a native session the **complement** of the gate: closed gate → a coarse 3 km session (cell/Wi-Fi, no GNSS) that keeps the process scheduled; open gate → nothing, geolocator's fine session has it. Stated from the gate's own state at `startListening` too, because a session that *starts* with the gate closed makes no transition and that is precisely the idle window that was being lost. (b) Nothing could relaunch a terminated app: the three APIs that can — significant-change, region monitoring, visits — are exposed by no Flutter package, so `ios/Runner/AutoRideBackgroundSession.swift` (~180 lines) owns a `CLLocationManager` of its own and `AppDelegate` re-arms it **synchronously** in `didFinishLaunchingWithOptions` from a `UserDefaults` flag, before `super` and before any Dart runs — the relaunch event reaches only a manager already monitoring when launch returns. `AutoDetectionController` arms and disarms it with `_appliedShouldListen`, the disarm being what makes iOS stop relaunching an app whose feature the user switched off. The native fixes are **never** positions: a 3 km fix in `_lastLocation` or the pre-trip buffer would cap the start confidence the way L-087's bogus 0 km/h did, so they cross the channel as `ios` audit lines and stop. Found on the way and fixed: `main.dart` instantiated the audit log, trip recovery and `AutoDetectionController` from an `addPostFrameCallback`, and a process relaunched into the background is not guaranteed to produce a frame — a relaunch that succeeded natively would have done nothing at all in Dart; only the navigation listener, a genuine UI concern, still waits for a frame. **Not device-validated**: the five-run protocol (idle survival, departure after a long stop, kill, reboot, disarm) plus a re-measure of T041 item 4 is in `tasks/T046-ios-background-survival.md`, and the decision paragraph in §6 says what was traded against the battery target. Tests 702 → 724. **Xcode/privacy checked against Apple's documentation rather than assumed**: `Info.plist` needed nothing (`UIBackgroundModes: location` was already there, and it is the only requirement for `allowsBackgroundLocationUpdates`), no entitlement or capability exists for any of the three APIs, and CoreLocation is in none of the five required-reason categories so `PrivacyInfo.xcprivacy` needed no addition. It did need a **correction**, and one that predates T046: the User Defaults reason was `1C8F.1`, the *App Group* case, in a project with no `.entitlements` file at all — a false statement in the manifest, now `CA92.1` ("only accessible to the app itself"). T046 is what made it worth finding, the native session writing `autoride.detectionArmed` being a second consumer of that category. `store-metadata/data-safety.md` §4.2 updated with the same reasoning. |

**Decision (2026-09-02) — L-077: the journal is a separate database, a static port, and it declares its own gaps.**

Six choices, and the reasons that are not obvious:

1. **A separate `autoride_audit.db`, not schema v4 on `autoride.db`.** The usual arguments apply —
   the journal is disposable while trips are not, clearing it is one `deleteDatabase()`, and no
   migration is imposed on the trip database for a diagnostic feature. The one that actually
   decided it is different: the audit database runs `synchronous = NORMAL` under WAL, and putting
   audit batches on the trip database would have charged an fsync per batch to the very code path
   whose battery cost item 4 of the device checklist is trying to measure. An observer that
   changes the measurement is not an observer.

2. **The stored line is the already-serialized NDJSON**, with `t` and `type` duplicated into
   indexed columns. Exporting is then a concatenation — no decode/re-encode of 200 000 objects —
   the serialization happens outside the transaction, and the field schema can change without a
   migration because the column is opaque text. The duplication costs ~19 % before gzip and ~2 %
   after.

3. **Static port, provider lifetime.** The call sites are inside stream callbacks, inside
   plain-Dart pipeline pieces (`stationary_window.dart`) and inside `core/utils/logger.dart`.
   Threading a `Ref` through them would pollute a dozen signatures and make the pure pieces
   un-instrumentable; and if the emitting API lived in a feature, `core/` would have to import
   one. So `core/audit` defines the port and `features/diagnostics` installs the adapter.

4. **A lazy closure *and* an explicit `if (AuditLog.enabled)` guard on anything at 1 Hz or more.**
   The guard is not belt-and-braces. A closure that captures locals allocates a context object
   every time it is evaluated — including when the log is off — because the allocation is in
   building the argument, not in the call; only a non-capturing closure is canonicalised. The
   guard is what keeps the disabled cost at a static load and a branch.

5. **A heartbeat (`hb`).** Three integers every 30 s, and without them a gap in the timeline is
   ambiguous: the OS suspended the process (a failure of items 3 and 8) or the log lost its buffer
   to a kill (no conclusion available). `n` below the elapsed seconds means the timer was frozen;
   `n` intact with `mn == 0` means the process ran while `sensors_plus` delivered nothing — which
   is precisely the regression item 8 exists to catch.

6. **Gaps are declared, never silent.** The buffer is bounded at 5 000 lines; past that the oldest
   are dropped and an `aud {a:"overflow"}` marker is written, because a silent hole would be read
   as an OS suspension. For the same reason every event whose absence would make the log
   inconclusive (`st`, `trip`, `bdate`, `gpsw`, `perm`, `pwr`, `err`, `app`) is flushed
   immediately, so it reaches the disk before the thing it announces happens.

Corrections to the plan this change came from, found while building it: 200 000 rows is ~26 MB at
~130 bytes a line, above the 20 MB target, so retention needs a third bound in bytes
(`PRAGMA page_count * page_size`, which sizes the file from inside SQLite and so needs no
`DiskSpace` reasoning in the iOS privacy manifest — `FileTimestamp` is a separate matter and is
already declared there, since the export stats the file it wrote); and at verbose level a full journal covers about seven *hours of riding*, not seven
days, so the settings screen shows the span actually covered rather than repeating the promise.
Two real defects were fixed in the sink while testing it: a failed batch used to be dropped rather
than retried, and `flush()` returned early while another flush was in flight — which would have
shipped an export missing its last batch.

Also corrected on the way: `docs/legal/privacy-policy.md` claimed map tiles were "the only
transmission" and that nothing expires automatically, and its §10 still said file export was not
implemented — untrue since T042, whose FIT export the policy had never covered.

**Decision (2026-09-01) — L-071: the app reports the OS grant it actually has, and the fix is a settings link.**
Two facts about iOS drove this. First, "Always" is never offered in the first location prompt: the
system asks "While Using / Once / Don't Allow", and the "Change to Always?" upgrade dialog appears once
per install — `permission_handler` additionally records that it asked (`NSUserDefaults`) and never asks
again. A user who tapped "Keep Only While Using" therefore lives with an app whose stored
`backgroundLocationEnabled = true` preference, onboarding "✓" and settings switch all say background
tracking is on while automatic detection can never start with the app closed. Second,
`permission_handler` ignores *accuracy*: "Always" with "Precise Location" off (iOS 14+, or Android 12+
coarse-only) reads as granted while positions are kilometres off. Choices:

1. **One provider, one state.** `BackgroundLocationState { permission, accuracy }` with a derived
   `issue`; the permission outranks the accuracy because it is the thing to fix first, and the accuracy
   is only queried when the permission is granted (asking the OS otherwise buys nothing, and
   `getLocationAccuracy` is wrapped so a plugin error can never block the UI — it falls back to
   `precise`). Kept alive and re-read on `AppLifecycleState.resumed` unconditionally, because the grant
   can be *downgraded* in system settings as well as upgraded.
2. **Tell, then link — never re-prompt.** Both surfaces (home banner, settings switch) explain what to
   change in the OS's own vocabulary ("Always" / "Precise Location" on iOS, "Allow all the time" /
   "Precise" on Android) and open app settings. The settings toggle still tries a request first when the
   permission is missing — that is the one path Android < 11 can prompt on — but a permanently-denied
   result (what iOS reports once its one-shot upgrade prompt is spent) lands on the settings dialog
   instead of escaping as an uncaught exception, and a reduced-accuracy state skips the request
   entirely. Turning the switch off explains that revocation happens in system settings; the app
   persists nothing, because the preference had no consumer and lying about the OS is the bug.
3. **Banner placement.** Above the navigation bar, not the top of the body: each tab owns its app bar,
   so a top banner sat under the status bar and above the screen title (seen on the first device run).
4. **Not done, deliberately.** `requestTemporaryFullAccuracy` is not called; the plist key is in place
   so a later change can ask for precise location for the duration of a ride, but the permanent setting
   is what automatic detection needs and that can only be granted in Settings.

The `PermissionRationaleDialog.show` double pop was found because the settings switch never reached the
request: its buttons already pop, and `show`'s callbacks popped again, so the future resolved `null` and
the *settings screen* left the navigator. `show` now captures the answer from the callbacks.

**Decision (2026-09-01) — L-073: the stopped time is a stored column, not a re-derivation, and the individual intervals are not stored.**
`duration` was already the moving time, so nothing about how a ride reads had to change — the only
question was where the number that was subtracted goes. Four choices:

* **A total, not a table.** A `trip_pauses` table (one row per interval: start, end, whether it was the
  auto-pause or the user's button) would answer questions nothing asks today — where on the route the
  rider stopped, how the auto-pause behaved over a ride, a moving-time chart. Every display surface that
  exists wants one number, and the total is exactly recoverable from the intervals if that changes, so
  the table stays a **possible extension**, deliberately not built here. Whoever builds it should note
  the two write points (`_stopRecording` and `_persistPartialMetrics`) and that the recovery would then
  be able to close an interval left open by a process death, which the total cannot.
* **Stored, not derived.** `pauseDuration` could have been computed as `tripDuration − duration` instead
  of persisted. It cannot: `duration` is floored at 0 and rounded, `endTime` is provisional between
  snapshots, and the recovery *rewrites* `endTime` to the last route point — so the difference silently
  becomes "however much of the ride was lost", not "how long the rider stood still". A column that says
  0 for pre-v3 rows is honest; a subtraction that invents 4 minutes of stopping is not.
* **Rounded once, at the write.** `_totalPauseDuration += pause.inSeconds` truncated up to 999 ms *per
  pause*. Auto-pause fires at every stop of a commute, so the error accumulated in one direction: the
  moving time drifted upwards and the average speed with it. The total is now a `Duration` and the
  in-progress pause is added on demand (`_pauseTotalAt`), with `_movingSeconds` doing the single
  rounding — and clamping at 0, so a clock adjustment cannot produce a −3 s ride.
* **The recovery trusts the snapshot only as far as it goes.** A pause total larger than the span the
  surviving route points describe (the snapshot outlived the last point that reached disk) is clamped to
  that span rather than producing a negative duration. What is genuinely lost is at most one flush
  interval of an in-progress pause — 30 s — which is well inside the noise of a recovered ride.

On the UI: the fourth tile pair appears only when `pauseDuration > 0`, and the existing "Duration" tile is
relabelled "Moving" only in that case. A "Stopped: 0s" tile on every pre-v3 ride would be a worse lie than
silence, and renaming a label users already read costs more than it explains when there is nothing beside
it to confuse it with.

**Decision (2026-09-01) — L-067: the foreground service covers the whole listening window, not just recordings.**
The service was scoped to a recording (decision (d) of step 4c). That left the detection phase with no
foreground service and no wake lock, so with the screen off Android suspends the process under Doze,
`sensors_plus` stops delivering and automatic detection can never fire with the phone in a pocket — the
app's headline feature. The alternatives considered were a wake lock (`wakelock_plus` is declared but
unused) and `WorkManager`-style periodic wakeups; both are strictly worse (a wake lock without a
foreground service is still killable, and periodic wakeups miss the start of a ride). Cost: a permanent
ongoing notification and a continuously-running service while detection is on — the battery figure of
`tasks/T041-device-validation.md` item 4 must be re-measured, and item 8 was added to validate the
screen-off auto-start. No manifest change: the service is already `foregroundServiceType="location"` with
`FOREGROUND_SERVICE_LOCATION` declared, and both start paths run with the app in the foreground (Android
12+ forbids background FGS starts) with the location permission already granted (Android 14+ requires it
for a `location`-type service).

**Decision (2026-09-01) — L-068: a trip's lifetime is a database column, and false starts are deleted rather than kept.**
The `trips` row has always been inserted at *start* (route points need a foreign key), with `end_time =
start_time`, 0 m and 0 s, and nothing ever marked it unfinished — the `FIXME(T009)` in
`database_service.dart` had named the gap since T009. Two consequences were reachable in a shipped build:
an app kill mid-ride left that empty row in history forever as a phantom trip, and `Trip.isValidTrip`
(the ≥ 60 s rule) was never applied to anything, so a 3-second mis-tap on the manual start button became
a permanent entry too. Three choices were made:

* **Discarded vs deleted.** A rejected recording is *deleted*, not stored as `status = 'discarded'`.
  `route_points.trip_id` already carries `ON DELETE CASCADE` with `PRAGMA foreign_keys = ON`, so one
  delete removes the whole thing and leaves nothing for a later export, statistic or migration to trip
  over. The `discarded` value stays in the enum and the schema so that a row which ever acquires it is
  still hidden from history rather than silently reappearing there — and so that failing to delete can
  degrade to marking rather than to lying.
* **Where recovery lives.** `TripRecoveryService` is a plain class over `TripRepository`, wrapped in a
  keep-alive `tripRecoveryProvider` that `main.dart` reads once from the post-frame callback, before the
  auto-detection listener. It does **not** resume an interrupted recording: the sensor and GPS sessions
  are gone, and a trip stitched across an unknown gap would be worse than an honestly-closed one. It only
  closes the books — metrics recomputed from the route points that reached the database, `endTime` = the
  last point's timestamp (not "whenever the app was reopened"), `duration` = end − start because pauses
  are unknowable after the fact. That over-counts a ride with long stops, which is the safe direction: it
  keeps a real ride above the validity threshold instead of deleting it. Fewer than two points, or a span
  under the minimum, means delete.
* **Partial metrics are persisted.** Distance, max speed and the pause total lived only in memory, so
  recovery would have had nothing but the raw points. The existing 30 s flush timer now also writes them
  onto the `active` row (`_flushProgress`), which costs one extra UPDATE per flush — not one per point —
  and gives the recovery a floor to fall back on.

Not addressed here, deliberately: the end-of-trip notification still reports 0 m because `_stopRecording`
zeroes the in-memory metrics before `_stateMachine.stopTrip()` reads them (separate change in flight).
`AppConstants.minTripDurationSeconds` now holds the threshold `Trip.isValidTrip` used to hardcode; there
is intentionally **no** minimum-distance rule, since a slow ride is still a ride.


Gates after step 5: `flutter analyze` clean, **331/331 tests**. T029 and T033 closed in the tracker (T033's leftover — the CI format gate — is step 6's L-050; the T038/T039 dependency caveat L-053 is thereby resolved).

**Code-complete but pending on-device validation** (`tasks/T041-device-validation.md`): the entire step-4 cluster — GPS-stops-when-stationary, trip-survives-backgrounding, recording under OS suspension, ≤5 %/hr drain, notification behaviour. T041/T006/T013 stay ⏳ until it passes.

**Still open after steps 1–5 and 6a**: L-013 partially (T030 in progress: settings/history/detail screens uncovered); L-017's manual half (ASC app record, API key, first signing) and the new SPM permission-macro issue; the remaining release findings L-018, L-032…L-035, L-048, L-050, L-051 (step 6; L-049 closed in `1857040`); L-011's product half — `CyclingPatternDetector` is now fully tested but *still unwired*: `TripStartDetector` remains the live algorithm, and the detector cannot classify walking/driving until it gets a location source (maintainer decision: wire it or retire it); plus L-028 (manifest side), L-043, L-045 (TripMetrics), L-047, L-057.

**Decision (2026-09-01) — L-069: the stop notification is built from the saved trip, not from provider state.**
Two options were on the table: keep reading `tripRecorderServiceProvider` but reorder `_stopRecording` so
the reset happens after `stopTrip`, or pass the finalized data down. The reorder was rejected — it fixes
the zeroing but not the two other faults (the live metrics are a 1 s-granular ticker snapshot, not the
final computation that excludes pauses; and `whenData` still swallows everything on a loading/error
recorder) and it leaves the machine depending on the very provider that depends on it, an ordering hazard
one edit away from returning. Passing the `Trip` (rather than a `TripMetrics`) also lets
`trip_state_machine.dart` drop its `trip_recorder_service.dart` import entirely, so the notification now
reports exactly the row that reached the database. `finalTrip` is optional: the three call sites that stop
a trip from the *detecting* phase (the coordinator's failed-start and detection-timeout paths,
`AutoDetectionController.startTripManually`'s failure path) have no trip to report and take the
`detecting:` branch, which never notified; a `null` on the recorded branches degrades to "cancel the
foreground notification, announce nothing" instead of announcing zeros. Every stop of a *recorded* ride
still goes through `TripRecorderService.stopRecording()` — UI button, notification action, coordinator —
which is the only caller that can know the final metrics.


**Decision (2026-09-01) — L-070: the stop detector judges a window, and GPS outranks the sensors.**
The old `_isStationary` required, on a *single* 50 Hz sample, `|accel − g| ≤ 1.0 m/s²` **and**
`gyro ≤ 0.2 rad/s` **and** GPS speed `< 2.0` km/h (a literal). That is a description of a phone lying
on a table, not of a phone in a jersey pocket or a pannier: at a red light the carried device reads
0.1–0.5 rad/s on individual samples, so nearly every sample failed the test, the pause counter almost
never reached its three counted detections, "active" duration silently included every stop, and the
300 s auto-stop was unreachable in practice. Three changes, each deliberately narrow:

1. **Window, not sample.** A plain-Dart `StationaryWindow` (scratch state owned by the notifier, not
   part of `TripStopState`, so the UI-visible state is unchanged) keeps ~1.5 s of samples and exposes
   the accelerometer-magnitude **standard deviation** and the **mean** gyroscope magnitude. Std-dev
   rather than mean acceleration because the mean is gravity in every orientation, while the spread is
   exactly the road vibration that distinguishes rolling from standing. New thresholds
   `stationaryAccelerationStdDevMax = 0.8 m/s²` and `stationaryRotationAverageMax = 0.6 rad/s` sit
   between the two measured bands (standstill: std-dev < 0.5, gyro mean 0.1–0.5; rolling: std-dev > 1,
   gyro mean > 0.5). They are **new constants, not a relaxation of `stationaryAccelerationMax` /
   `stationaryRotationMax`**: those two keep their instantaneous meaning and their only remaining
   consumer, `MotionWindow.state`, which drives the coordinator's GPS gate. The gate's behaviour is
   therefore untouched by this change — deliberately, since it is a separate subject.
2. **A fresh fix outranks the sensors.** A fix younger than `stationaryGpsMaxAge` (10 s) reading
   ≥ `movingSpeedMinKmh` (6 km/h) means moving whatever the sensors say (phone wedged in a basket);
   one reading < `stationarySpeedMaxKmh` (3 km/h, replacing the 2.0 literal — a standstill GPS commonly
   reports 1–3 km/h of noise) means standing still with only the vibration criterion having to agree,
   because a pocketed phone rotates freely at a stop. In between, or with GPS missing or **stale**, the
   two windowed sensor criteria decide alone. Staleness matters: a stalled position stream must not
   keep asserting "0 km/h".
3. **No more zombie pause.** The movement hysteresis (`tripStopMovementHysteresisSamples`) exists so a
   single noisy reading cannot zero an accumulating pause, but while the trip was already *paused* it
   did the opposite of its intent: 3 counted non-stationary readings (~3 s) called `resetPause()`, while
   resuming needs 5 s of *uninterrupted* movement — so a rider nudging the bike every few seconds sat in
   a pause that could neither resume nor reach the 300 s auto-stop, with GPS and the foreground service
   up indefinitely. The detector now takes a `tripIsPaused` flag (passed only from the coordinator's
   `_analyzeForResume`) that disables the hysteresis reset: while paused, the pause clock only ever
   moves forward, and only a confirmed resume — which already calls `reset()` — clears it. The
   alternative, making the paused countdown a wall-clock delta from `pauseStartTime`, is what this
   effectively is, with one fewer piece of state to keep in sync. A paused trip is now guaranteed to end
   in a resume or a stop.

Also removed while in the area: `TripStateMachine.hasPauseTimedOut()` (no caller ever — `_evaluatePauseDuration`
owns that decision) and its test, plus `AppConstants.stationaryThresholdSeconds` (a TODO with no consumer;
`minPauseDurationSeconds = 30` remains the delay before a pause). Five scenario tests were added driving the
detector the way the coordinator does — several samples per second with injected timestamps: red light with a
pocketed phone (pauses at 30 s), steady riding (never pauses), calm phone in a basket at 15 km/h (never pauses),
paused with 2 s of movement every 10 s (auto-stops at 300 s), paused with 5 s of continuous movement (resumes).
On-device confirmation is item 9 of `tasks/T041-device-validation.md`.


**Decision (2026-09-01) — L-074: the watchdog counts silence, not staleness, and it lives in the coordinator.**
A trip could stay "active" for hours with the phone forgotten in a building: `locationStreamProvider`
re-subscribes forever with backoff (2 s → 30 s) and never signals defeat, and `TripStopDetector` treats a
fix older than `stationaryGpsMaxAge` (10 s) as *GPS absent* and falls back to the sensors — so any stray
gyroscope motion kept the ride alive. What was missing was not a better stop rule but an upper bound on
how long a recording may go with no positions at all. Choices made:

1. **Where.** In `TripDetectionCoordinator`, not in the location service or the recorder. The coordinator
   already owns the 1 Hz `_detectionTimer` and the GPS gate, and it is the only place that both sees
   every fix and can end a trip through the same path as an automatic stop (`_finalizeAndStopTrip` — so
   the end-of-trip notification, the L-068 sub-60 s deletion and the session restart all behave
   identically to a sensor-driven stop). The gate is pinned open for the whole recording, so "no fix"
   here provably means the OS is not delivering positions rather than that we stopped asking.
2. **What is measured.** Silence since the last *received* fix — not `LocationData.timestamp`, and not
   the fix's age. A position replayed from the plugin's cache, or one carrying a skewed device clock,
   still proves the stream is alive, which is the only property the watchdog cares about; the *quality*
   of a fix stays the stop detector's business (`stationaryGpsMaxAge`). While no fix has arrived at all,
   the clock runs from the start of the trip, which makes "a trip that never got a single fix" stoppable
   while giving the first fix a full `gpsLossStopTimeout` of grace.
3. **10 minutes.** It has to sit above every *recoverable* outage and below anything a user would call
   "stuck". The longest road tunnel a cyclist realistically rides is under 5 min, so 10 min leaves a 2x
   margin; the cost of waiting is bounded and cheap (the tail carries no route points anyway), while
   stopping too early loses the second half of a real ride. Note `maxPauseDurationSeconds` (5 min)
   already covers the case where the *sensors* also go quiet: this timeout only catches "motion
   continues, positions do not".
4. **Known gap, deliberately not closed.** The watchdog only supervises while a detection session runs,
   so a manual ride started with automatic detection *off* has no watchdog — exactly as it has no
   auto-pause and no auto-stop today. Giving the recorder its own watchdog would duplicate the stop
   path; the honest fix is the pre-existing question of whether a manual ride should start a coordinator
   session at all, which is out of scope here. Recorded as item 10 of `tasks/T041-device-validation.md`.

**Decision (2026-09-01) — L-074b: a finished trip resets the start detector.**
`_analyzeForTripStart` called `tripStartDetector.reset()` only when `startRecording` **threw**. On the
success path the streak survived the entire ride: after `_finalizeAndStopTrip` suspends and (100 ms later)
restarts listening, `TripStartState.consecutiveDetections` was still ≥ 3, so the very first sample scoring
≥ `tripStartConfidenceThreshold` within `tripStartDetectionWindowSeconds` of the last positive detection
started a *new* trip — the consecutive-detection rule, the whole defence against single-bump false starts
(L-022), applied to the first trip of a session only. Reset now happens on every stop path, and also
before `activateCooldown()` on the detection-timeout path (`reset()` returns the state to `initial()`, so
the two only compose in that order). `TripStopDetector.reset()` was symmetrically missing at trip
*start*: a new recording inherited whatever pause the previous one had accumulated. The scoring logic and
every threshold are untouched — this is purely about when the accumulators are cleared.

**Decision (2026-09-01) — L-074c: `stopRecording()` returns `null` instead of throwing, and an
unflushed buffer stays a documented risk.**
"Stop" arrives from three places — the tracking screen's button, the notification's Stop action and the
coordinator — and the first two race with the third and with themselves (a double tap, a notification
whose trip was auto-stopped a second earlier). The `StateError('No active trip to stop')` was already
meaningless to all of them: the notification path logged and swallowed it, the coordinator only reaches
it with a trip in flight, and the tracking screen let it escape into an *unhandled* async error. It is
now a warning log and a `null` return (`Future<Trip?>`; the existing test asserting `throwsStateError`
became one asserting a no-op). The route-point buffer is deliberately left as it is: if the final flush
fails all `routePointFlushMaxAttempts` times the points stay in memory, carry their own trip id and are
retried by the next `startRecording`, and are lost only if the process dies before then. Persisting them
elsewhere would mean a second write path with its own failure mode to guard a scenario — three
consecutive SQLite write failures *and* a process death — that is far rarer than the bug such a path
would introduce.


## Method

Six independent Opus dimension audits — **pipeline**, **architecture**, **quality-gates**, **platform**, **release**, **docs-tasks** — each followed by an adversarial verification pass that re-checked every claim against today's tree at file:line level and re-ran the gates. Every finding in this ledger carries verdict **confirmed**: no finding survived as merely plausible, and none was carried over from the prior audit without independent re-verification. Where a confirmed code defect is currently unreachable at runtime (because its consumer is itself dead code), the row is marked *confirmed (latent)*. Where closing a finding needs a physical device or a maintainer decision rather than more analysis, it is marked in the **Next actions** section, not in the verdict.

## Relation to the prior audit (2026-06-17)

Two documents from the June pass remain in the tree and were re-verified rather than assumed:

- `tasks/AUDIT-FINDINGS.md` — 42 findings; a fixed table (20 items) and a deferred cluster. **Still accurate.** Its quality-gate claim ("190 tests pass", analyze clean) reproduces exactly today, and every fix it records is still present and correct in the code.
- `tasks/BLOCKED-pipeline-refactor.md` — findings #2, #3, #4, #5, #7/#8, #11, the three architecture decisions they need, and a dependency order. **Every code-level assertion in it is still literally true 2.5 months later.** The document is not stale as a technical description; it is stale only as a *tracked work item* — nothing in `TASKS.md` or `CLAUDE.md` references it, and `TASKS.md` still reads `Blocked: 0`.

Nothing from the June pass regressed. Nothing from its deferred cluster was resolved.

---

## 1. Executive state summary

**Overall health**: the *surface* of this repo is in genuinely good shape — clean analyzer under a stricter-than-default lint set, 190 green tests with no flakes, perfect freezed/Riverpod conventions across all 12 model files, complete subscription/timer disposal, coherent platform declarations, a real Android release path, and a self-consistent legal/privacy artefact chain. The Flutter 3.47.2 / Dart 3.13 upgrade and 51 transitive bumps caused zero regressions.

**The core of the product does not run.** Underneath the green gates, the tracking engine that the app is named for has no entry point, its headline algorithms are dead code, and the task tracker says all of it is complete.

The five things that matter most:

1. **The shipped app cannot start a trip — automatically or manually.** `startListening()` is called only by the coordinator restarting itself; `startRecording()` has exactly one caller (that same coordinator); nothing in `lib/` constructs `tripDetectionCoordinatorProvider`. The tracking screen offers only pause/resume/stop, and the Active Trip tab is permanently disabled. There is no `Idle → Detecting → Active` path in the binary. This is finding #11 from June, and it is *broader* than that document states. (L-001)

2. **The June deferred cluster is unchanged, and the tracker hides it.** #2, #3, #4, #5, #7/#8, #11 are all present verbatim. Meanwhile `TASKS.md` marks T006 ("motion-gated GPS") and T013 ("automatic trip start detection") ✅ complete, contains no reference to either audit document, and reports `Blocked: 0`. A future session following the documented workflow ("check TASKS.md for the next pending task") cannot see any of this. (L-019, L-020)

3. **The documented cycling algorithm is not what runs, and nothing tests it.** `CyclingPatternDetector` — the 40/35/25 three-layer detector in CLAUDE.md and the README — has zero references anywhere in `lib/`, zero lines in `lcov.info`, and a 19-test file named after it that never imports it. What actually decides a trip start is an instantaneous single-sample accel+gyro fit with no frequency analysis. 17 providers in total are unreferenced, including the sole consumer of the background isolate's output. (L-011, L-012)

4. **Release readiness is asymmetric and premature.** Android is genuinely wired end-to-end (signing, fastlane, `publish_beta.sh` with guards, verified Play API auth, clean secret hygiene). iOS (T039) has **zero** in-repo work — no `ios/fastlane`, no export-compliance key, legacy signing identity, universal iPad targeting. CI never compiles either platform, so dependabot's AGP/Kotlin/Gradle bumps land unverified — a class of drift that already broke the release build once. And the release phase has overtaken its own declared test/quality gate: T029/T030/T031/T033 are all still ☐ while T038 lists T033 as a dependency. (L-017, L-018, L-027)

5. **The green gate measures a narrow and partly fictional surface.** Test count has not moved since June despite T036–T039 shipping. 87 of 137 `lib` files are never loaded by any test, including the entire presentation layer (zero `testWidgets` in the repo). Four test files (50 of 190 tests, 26%) are named for units they never import — `CyclingPatternDetector`, `DatabaseService`, `SensorService`, `PermissionHandlerService` — so their green ticks assert nothing about production code. The database tests validate a *duplicated* schema in a test helper, making prod/test DDL drift invisible. (L-013, L-014, L-015, L-026)

**Release readiness verdict**: **not ready for a public store release; arguably not ready for internal beta either.** The Android *mechanics* are ready. The *product* is not: a tester who installs the internal build can view history and settings, open a tracking screen whose map marker and re-center button are permanently inert, and never start a ride. Beyond that, `POST_NOTIFICATIONS` is declared but never requested at runtime, so on Android 13+ the notifications the whole background design depends on can be silently suppressed. The Play listing still lacks a feature graphic and screenshots (hard gate for production, not for internal), and the privacy/data-safety declarations were last verified against a pre-upgrade commit on a dead branch.

---

## 2. Per-dimension state

### 2.1 Pipeline

**Healthy.** Every fix from the June pass is still present and correct: gravity-relative stationary check (`trip_stop_detector.dart:93`), movement hysteresis (`:56-70`), peak-span cadence (`cycling_pattern_detector.dart:116-124`), weighted combined confidence (`activity_confidence.dart:60-63`), battery/GPS timer and subscription disposal, the coordinator `_disposed` guard and `startRecording` try/catch, the recorder's `onError` logging and 1 s metrics ticker, and the `keepAlive` database owner. Detector logic is internally consistent with `AppConstants` wherever it is actually used. `git log` since June shows only UI/release (T036–T039) and dependency work.

**Issues.** The entire deferred cluster is present verbatim. On top of it, three defects the June audit never recorded: the final route-point flush destroys the tail of a ride after logging that it failed to save it; the foreground location stream carries a 30 s `timeLimit` and is never re-subscribed after an error, so a trip can keep "recording" with a frozen distance for the rest of the ride; and the "consecutive detections" thresholds are evaluated per 50 Hz sample, so `tripStartMinConsecutiveDetections = 3` represents ~60 ms, not the ~5 s the neighbouring `tripStartDetectionWindowSeconds = 5` implies. A large block of `AppConstants` (12 sampled names, zero consumers) makes CLAUDE.md's "check AppConstants for all thresholds" advice actively misleading.

### 2.2 Architecture

**Healthy.** `flutter analyze` clean; all 12 freezed models follow the mandated `sealed class` → private ctor → factory → extension shape exactly; plain `Ref ref` everywhere with no generated-`Ref` types left; every `StreamSubscription` and `Timer` in `lib/` has a cancel path wired to `ref.onDispose`; the strict lint set (`cancel_subscriptions`, `close_sinks`, `sort_constructors_first`, …) passes clean; codegen is current with the upgraded toolchain.

**Issues.** All six direct generated-provider-function call sites remain, defeating overrides and spawning duplicate unmanaged 50 Hz sensor pipelines. This pass surfaced sharper failure modes than June recorded: `CurrentMotionState` calling another Notifier's `build()` runs two concurrent loops over one shared mutable buffer; `TripRecorderService` registers its teardown in a `build()` that also `ref.watch`es, so a dependency change silently kills an in-progress recording while `_activeTrip` stays non-null; and `HomeShell`'s single-child tab rendering makes the autoDispose session loss reachable by one tab tap. `locationServiceProvider` is never populated, so the tracking screen's map marker and re-center FAB are inert. `TripMetrics` is the lone model living in the data layer and imported by presentation.

### 2.3 Quality gates

**Healthy.** Gates are reproducible and fast (3 s plain, ~17 s with coverage, zero flakes across two runs). Generated files are gitignored (0 tracked, 44 on disk) and CI regenerates them with `--delete-conflicting-outputs` before analyzing, so June's critical stale-codegen incident is structurally prevented. CI pins Flutter 3.47.2 matching local, with concurrency cancellation. Where tests do reach production code they are substantive: `trip_stop_detector` 100% (32/32) with both June fixes as named regressions, `trip_start_detector` 91.7%, `trip_repository` 84.7%, `trip_state_machine` 74.1%, settings/platform models 100%.

**Issues.** The gate measures the wrong surface: 51.2% line coverage of which a slice is unreachable production code (`gps_controller` is covered only by its own test and referenced by nothing), four phantom test files, zero widget tests, 100% of the coordinator's decision routing (lines 46–256) and the recorder's entire location handler (306–431) uncovered — with the recorder tests visibly hitting the real geolocator and running only the `onError` arm. `analysis_options.yaml`'s `strong-mode` keys are inert on Dart 3, so the clean analyze is weaker than the config implies.

### 2.4 Platform

**Healthy.** Android declares the full required permission set with the background service correctly typed `foregroundServiceType="location"` and `exported="false"`; the `allowBackup="false"` hardening from June survives; `minSdk` 26 is pinned with a documented rationale. iOS carries all four location strings plus `NSMotionUsageDescription`, `UIBackgroundModes` location+fetch, and a privacy manifest whose `DeviceID` over-declaration has been removed. The privacy chain is coherent end to end — policy on GitHub Pages, `AppConstants` URLs, real in-app links, Play prominent-disclosure block, `data-safety.md`. Three earlier documented inconsistencies (OSM User-Agent, fictional privacy toggles, policy stub) are fixed in code.

**Issues.** The gap is functional rather than declarative: `POST_NOTIFICATIONS` is declared with a comment claiming it is requested during onboarding — it is not, anywhere. (iOS is fine: `DarwinInitializationSettings` prompts at initialize.) `ACTIVITY_RECOGNITION` is modelled in the permission layer and advertised in the README but undeclared in the manifest. The startup `PlatformConfigValidator` always prints "All configuration checks passed" and would print the same with an emptied manifest. Background-permission state is never re-read after the Android 11+ settings detour (no `AppLifecycleState` observer exists anywhere in `lib/`).

### 2.5 Release

**Healthy.** Dependency health is excellent — direct and dev dependencies all up to date, `json_annotation` correctly a direct dep, no lockfile diff, no git/path/`any` sources or overrides. Secret hygiene verified rather than assumed: nothing matching key/secret patterns has ever been committed on any ref, `android/.gitignore` covers the keystore artefacts, the Appfile reads the service account from `~/.secrets` with an env override, and `publish_beta.sh` refuses to build without `key.properties`. The Android path is real and guarded (clean-tree, keystore, bump-rollback).

**Issues.** iOS is at zero. CI compiles nothing. The Play listing lacks its required images. The version-controlled changelog is uploaded by no lane. `release_status: "draft"` is a one-time setting with no reminder, and leaving it produces silently successful runs that reach no tester. The release script's own comments name a Gradle/AGP pair the repo no longer uses, and its `git tag` has no existence guard, so the documented partial-failure recovery path aborts.

### 2.6 Docs & tasks

**Healthy.** All 13 paths in CLAUDE.md's Key Files table resolve; the three extracted skills exist; `docs/` is a small self-consistent legal site whose `_config.yml`, `index.md` and two legal documents agree with each other, with the README's privacy section, and with `store-metadata/data-safety.md`; CLAUDE.md's cycling thresholds/weights match `AppConstants` verbatim; the toolchain/target claims match `pubspec`, `Info.plist` and `build.gradle.kts`. `TASKS.md`'s summary block is internally consistent (25 done / 2 in-progress / 13 pending of 40, matching the actual markers).

**Issues.** The tracker is blind to the audit backlog and marks the broken pipeline complete. Per-task detail docs have drifted (T038 still "☐ Pending" after shipping; T037's checklist asks for an edit already made and cites a README version string that no longer exists). README advertises an ML/HAR product absent from `lib/`, contradicts itself in its own roadmap on the same page, claims a permission the app never declares, and documents a command (`flutter format .`) that hard-errors. CLAUDE.md's battery table is wrong in exactly the two rows a reader is least likely to check, and its mandated commit format is used by 0 of the last 30 commits.

---

## 3. Findings

All 66 findings below are **confirmed** — verified against today's tree. Overlapping findings across dimensions are merged into a single row; the *Dim* column lists every dimension that reported it.

### Critical

| ID | Dim | Area | Title | Verdict | Detail |
|---|---|---|---|---|---|
| L-001 | pipeline · arch · docs | `trip_detection_coordinator.dart` | No entry point at all — the app can never start a trip | Confirmed | `startListening()` is called only by the coordinator's own self-restart (:238, :256) and `startRecording()` only from :142; nothing in `lib/` starts the coordinator, and the tracking screen offers only pause/resume/stop, so no `Idle→Detecting→Active` path exists. |
| L-002 | arch · pipeline · gates | `data/services/` (6 sites) | Sensor/location consumed via generated provider *functions*, not `ref.watch` | Confirmed | `motionDataStream(ref)`/`locationStream(ref)`/`notifier.build()` at coordinator :51,:69, motion service :18, sensor service :46-47, recorder :283, gps_controller :33 — bypasses overrides (fakes cannot be injected) and opens a fresh unmanaged accel+gyro pair per call. |
| L-003 | arch | `motion_detection_service.dart:98` | `CurrentMotionState` runs a second `build()` loop over one shared mutable buffer | Confirmed (latent) | `ref.watch(motionDetectionServiceProvider.notifier).build()` starts a second `await for` on the same instance, both mutating `_buffer`, corrupting window spans; latent only because both extra consumers are themselves dead code. |

### High

| ID | Dim | Area | Title | Verdict | Detail |
|---|---|---|---|---|---|
| L-004 | pipeline · arch · gates · docs | `gps_controller.dart` | Motion-gated GPS is a no-op enum flipper with zero consumers (#3) | Confirmed | `_startGPS`/`_stopGPS` only assign `_gpsState` behind `FIXME(T006)`; `gpsControllerProvider` has no references in `lib/`; real GPS lifecycle is `locationStream()` subscribed unconditionally at high accuracy / 10 m. |
| L-005 | pipeline · arch | recorder / state machine / coordinator | Three session-owning providers are autoDispose while holding the live trip (#2) | Confirmed | All three are bare `@riverpod` with `_activeTrip`/`_routePointBuffer`/`_totalDistanceMeters` in instance fields; the recorder's only watcher is the tracking screen, and `HomeShell` renders one child, so a tab tap disposes an in-progress trip. |
| L-006 | pipeline · arch · gates | `adaptive_location_settings.dart` | Adaptive settings and power modes are computed but never applied (#4) | Confirmed | `adaptiveLocationSettingsProvider`'s only mention in `lib/` is a FIXME comment; every GPS subscription uses `kDefaultLocationSettings` and both sensor streams hardcode 50 Hz, so the per-mode table and the <5 %/hr target are unenforced. |
| L-007 | pipeline · arch | `background_location_service.dart` | Background isolate disconnected, fixed-interval, non-adaptive (#7/#8) | Confirmed | Polls `getCurrentPosition` on a hardcoded 30 s timer with no motion/battery gating and emits via `service.invoke('update')`; its only subscriber (`LocationTracking`) is itself unreferenced, and `start/stopBackgroundTracking` have no callers. |
| L-008 | pipeline | `trip_recorder_service.dart:210-242` | Final route-point flush discards the ride's tail after logging the failure | Confirmed | `_flushRoutePointBuffer` keeps the buffer "for retry" on failure, but `stopRecording` logs the error and then unconditionally `_routePointBuffer.clear()`s with no retry path — June's fix #9 made the loss loud, not survivable. |
| L-009 | pipeline | `location_service.dart:9-13` | 30 s `timeLimit` on the position stream, never re-subscribed after error | Confirmed | A tunnel, canyon or red light terminates the stream; the recorder's `onError` logs and returns while the 1 s ticker keeps advancing duration with frozen distance, and the coordinator's handler only nulls `_lastLocation`, degrading detection to motion-only for the rest of the run. |
| L-010 | arch | `trip_recorder_service.dart:97,106-110` | Teardown registered via `ref.onDispose` inside a `build()` that also `ref.watch`es | Confirmed (latent) | Riverpod fires `onDispose` on every recomputation, so a dependency change cancels the location subscription and both timers while `_activeTrip` survives — the trip looks active and records nothing; the permission-provider path is the plausible trigger. |
| L-011 | arch · pipeline · gates | `cycling_pattern_detector.dart` (+ its test) | The documented three-layer cycling detector is dead code *and* its test never imports it | Confirmed | `cyclingPatternDetectorProvider` has zero references in `lib/` or `test/` and 0 lines in `lcov.info`; its layer-3 `currentLocation` is declared and never assigned so `speedScore` is hardcoded 0.5; the 19 "CyclingPatternDetector" tests import only models. June's #23/#24 fixes live here, untested. |
| L-012 | arch | `lib/` provider graph | 17 providers have zero references anywhere | Confirmed | Includes `gPSController`, `locationTracking` (sole consumer of the isolate's output), `sensorService`, `accelerometer/gyroscopeStream`, all three settings providers and four trip-history query providers; three more are referenced only by the inert `adaptiveLocationSettingsProvider`. |
| L-013 | gates · arch | `test/` vs `lib/**/presentation` | Zero widget tests for the entire presentation layer | Confirmed | `grep -rl testWidgets test/` returns nothing; all 190 tests in 18 files are pure-Dart unit tests, while 42 presentation files (onboarding, settings, tracking, history, shared widgets) have no coverage at all — including the permission flow that gates all data collection. |
| L-014 | gates | `database_service.dart` | Production DB schema 0/31 covered; tests validate a duplicated schema | Confirmed | `database_service_test.dart` imports `test/helpers/test_database.dart`, which re-declares the trips/route_points DDL by hand; production `_onCreate`/`_onUpgrade` — the only migration path real users take — execute in no test, so prod/test DDL drift is invisible. |
| L-015 | gates | coordinator + recorder | Core decision logic is untested: coordinator 46–256 and recorder 306–431 uncovered | Confirmed | Coordinator at 14.3 % (15/105), recorder at 66.9 % with the entire `_handleLocationUpdate` + flush block uncovered; the recorder tests visibly reach the real geolocator and exercise only the `onError` arm. Root cause is L-002. Trip distance — the primary user-visible number — is asserted by nothing. |
| L-016 | platform | Android manifest / `notification_service.dart` | `POST_NOTIFICATIONS` declared but never requested at runtime | Confirmed | The manifest comment claims it is requested during onboarding; `NotificationService.requestPermissions()` has zero call sites and onboarding requests only the two location permissions, so on Android 13+ the foreground-service and trip notifications the background design depends on can be silently suppressed. |
| L-017 | release | `ios/` | T039 iOS release configuration entirely unimplemented | Confirmed | No `ios/fastlane`, no Gemfile, no `ITSAppUsesNonExemptEncryption` (every TestFlight build stalls on export compliance), `CFBundleDisplayName` still `Autoride`, `TARGETED_DEVICE_FAMILY = "1,2"`, retired `iPhone Developer` identity, no ipa/dSYM gitignore, and `publish_beta.sh` has an Android section only. |
| L-018 | release | `.github/workflows/ci.yml` | CI never compiles either platform, so Gradle-toolchain bumps merge unverified | Confirmed | The single ubuntu job ends at `flutter test`; dependabot's gradle ecosystem has already landed five AGP/Kotlin bumps (now AGP 9.3.2 / Kotlin 2.4.10 / Gradle 9.7.1), and this exact drift class already broke `flutter build appbundle --release` once during T038. **Closed by the tribly build alignment**: `ci.yml` now runs `build-android` (JDK 21 pinned, SDK platform 37 installed, heap capped for the runner) and `build-ios` (unsigned) after `analyze-and-test`. Neither signs nor uploads. |
| L-019 | docs | `TASKS.md`, `CLAUDE.md` | The audit backlog is invisible to the task tracker | Confirmed | Neither file mentions `AUDIT-FINDINGS.md` or `BLOCKED-pipeline-refactor.md`; `TASKS.md` reads `Blocked: 0` and no task carries ⚠️, so seven confirmed open defects and the three decisions they need have no slot in the documented workflow. |
| L-020 | docs | `TASKS.md:64,117` | T006 and T013 marked ✅ complete while the code they own is inert | Confirmed | "Battery-Optimized Location Strategy — motion-gated GPS" and "Automatic Trip Start Detection" are both ✅ although `gpsControllerProvider`, `tripDetectionCoordinatorProvider` and `AdaptiveLocationSettings` have no consumers; the file declares itself the single source of truth for progress. |
| L-021 | docs | `README.md` | Advertises an ML/HAR product that does not exist in the codebase | Confirmed | Features promise "ML-powered detection", "Adaptive learning", "Confidence scoring"; Tech Stack lists a "Custom HAR model"; FAQ claims ">90 % accuracy" — yet `tflite` is imported nowhere, no model asset exists, T016–T019 are all pending, and the README's own roadmap leaves the box unchecked on the same page. |

### Medium

| ID | Dim | Area | Title | Verdict | Detail |
|---|---|---|---|---|---|
| L-022 | pipeline | `trip_start_detector.dart`, `trip_stop_detector.dart` | Consecutive-detection and hysteresis thresholds are counted per 50 Hz sample | Confirmed | Every `MotionData` sample feeds the detectors, so `minConsecutiveDetections = 3` means ~60 ms, not the ~5 s the neighbouring window constant implies — a bump or hand movement can start a trip; the same arithmetic undercuts June's hysteresis fix, and `shouldResumeTrip` resumes on a single sample. |
| L-023 | pipeline | `motion_data.dart:172,178,222` | `MotionWindow.state` uses gravity-free literals on a gravity-inclusive magnitude | Confirmed | Bare `10.0`/`10.5`/`0.3` thresholds disagree with the fixed stop detector (`\|mag − 9.8\| ≤ 1.0`) and with `AppConstants`, so a resting phone at 10.1 m/s² is "stationary" to one half of the pipeline and "moving" to the other. |
| L-024 | pipeline | `app_constants.dart` | A large block of thresholds has zero consumers; `hasPauseTimedOut` is never called | Confirmed | 12 sampled constants unused, several contradicted by live values (`distanceFilter = 15` vs the 10 m actually used; `minConfidenceForDetection = 0.6` vs a hardcoded 0.6), making CLAUDE.md's "check AppConstants for all thresholds" misleading. |
| L-025 | arch | `trip_tracking_screen.dart` | `locationServiceProvider` is never populated — map marker and re-center are inert | Confirmed | `LocationService.build()` returns null and state is set only inside `getCurrentLocation`/`getLastKnownLocation`, neither of which is called anywhere in `lib/`; the screen binds `.value` for both the marker and the FAB. |
| L-026 | gates | sensor & permission tests | Two more test files never import the service they are named for | Confirmed | `sensor_service_test.dart` (0/37 lines on `SensorService`) and `permission_handler_service_test.dart` (file absent from lcov entirely); with L-011 and L-014 that is 4 of 18 files — 50 of 190 tests — asserting nothing about production code. |
| L-027 | gates · docs | `tasks/TASKS.md` Phase 8 | Test count flat at 190 since June while the release phase overtook its own gate | Confirmed | No commit has touched `test/` since 2026-06-17 despite T036 completing, T038 shipping and a major toolchain bump; T029/T030/T031/T033 are all ☐ while T038 (⏳, work shipped) declares T033 as a dependency. |
| L-028 | platform · docs | manifest vs permission layer & README | `ACTIVITY_RECOGNITION` modelled and advertised but never declared | Confirmed | `AppPermission.activityRecognition` has a display name, rationale and `permission_handler` mapping, and the README tells users to grant "Physical Activity" — the manifest declares no such permission, so a request would return denied with no dialog. |
| L-029 | platform | `platform_config_validator.dart` | Startup validator is a no-op that always reports success | Confirmed | Both platform validators return an empty issue list after printing hardcoded claims, so `printConfigStatus()` always prints "All configuration checks passed" — it would print identically with the manifest emptied, while L-016 goes unnoticed. |
| L-030 | platform | `permission_handler_service.dart:95-107` | Background-location status never re-checked after the Android 11+ settings detour | Confirmed | The service correctly opens app settings and returns the pre-detour status; onboarding treats that as final and advances, and no `AppLifecycleState`/`WidgetsBindingObserver` exists anywhere in `lib/`, so a user who *does* grant "Allow all the time" returns to an app that believes they refused. |
| L-031 | platform · release | `data_management_section.dart:118` | In-app version string hardcoded as `AutoRide v1.0.0 (build 1)` | Confirmed | True today only by coincidence; `publish_beta.sh` bumps the build number on every upload, so it goes stale from the first successful run — exactly when tester bug reports start arriving. `package_info_plus` is not a dependency. |
| L-032 | release | `android/fastlane/Fastfile` | The version-controlled Play changelog is uploaded by no automated lane | Confirmed | Both the `internal` and `metadata` lanes set `skip_upload_changelogs: true`; only the `deploy` lane (documented as called by no script) would push it, so internal testers see an empty "What's new". |
| L-033 | release | `fastlane/metadata/.../images/` | Play listing missing the feature graphic and all phone screenshots | Confirmed | Only `icon.png` exists; the in-repo README marks the 1024×500 graphic and ≥2 phone screenshots as missing. Not a blocker for internal testing, a hard gate for production, and the screenshots need a physical device — real lead time. |
| L-034 | platform · release | `store-metadata/data-safety.md` | The privacy source-of-truth was last verified against a pre-upgrade commit on a dead branch | Confirmed | Header says 2026-07-25 @ `cc1c088` (branch `wip`); since then Flutter 3.47.2 and 51 transitive bumps changed the native plugin set that drives Apple's ITMS-91053 required-reason check. Its §10 also still lists four already-fixed items, so a reader chases resolved work and misses L-016. |
| L-035 | release | `android/fastlane/Fastfile:16-18` | `release_status: "draft"` is a one-time setting with no reminder to flip it | Confirmed | Left as draft after the first upload, every subsequent `./publish_beta.sh` appears to succeed — consuming a build number, committing and tagging — while no internal tester ever receives the build. Failure is visible only in the Play Console. |
| L-036 | docs | `tasks/T038-android-release.md` | Detail doc still reads "Status: ☐ Pending" and describes the shipped work as broken | Confirmed | Its Overview still claims debug-keystore signing, no build number and no distribution mechanism — all three false since `a945fa3`. T036's doc correctly carries "✅ Complete", so the convention exists and only T038 broke it. |
| L-037 | docs | `tasks/TASKS.md:398` | "Last Updated: 2026-04-10" predates events recorded inside the same file | Confirmed | The file itself records T036 completing 2026-07-25 and the full T038 Play Console status written today; git says its last modification is 2026-08-31. The adjacent "in parallel with Phase 7 follow-ups" is also stale — Phase 7 is fully complete. |
| L-038 | docs | `CLAUDE.md` battery table | Wrong distance filters for Low and Critical power modes | Confirmed | Documented 20 m / 100 m; the code computes `distanceFilterMoving + 10` = 30 m and `distanceFilterStationary ~/ 2` = 50 m. Every other cell is right, so the table looks trustworthy and is wrong in the two rows least likely to be checked — and neither value is derivable from `AppConstants` by name. |
| L-039 | docs | `README.md`, `CLAUDE.md` | Documented commands fail or diverge from the CI that actually gates the repo | Confirmed | `flutter format .` no longer exists and hard-errors (README's Code Quality block); the single-file test example points at a path that does not exist; both files prescribe the legacy `flutter pub run build_runner` in five places while CI uses `dart run build_runner`. |
| L-040 | docs | `CLAUDE.md` vs git history | The mandated `T###:` commit format is used by 0 of the last 30 commits | Confirmed | The real convention is gitmoji + conventional commits with the task ID inside the subject (`🚀 feat(release): T038 …`), and README independently tells contributors to use conventional commits — so CLAUDE.md actively steers future sessions to break the established history style. |
| L-041 | docs | `tasks/TASKS.md` Phase 8 | Pending markers mis-describe reality in both directions | Confirmed | T029 (unit tests) and T033 (lint/analyze) are ☐ though 190 tests cover exactly T029's stated scope and the curated 20-rule lint set passes clean; meanwhile T030 is accurately ☐ — so the markers hide that the one genuinely missing layer is UI coverage for T022/T023/T024, all marked complete. |

### Low

| ID | Dim | Area | Title | Verdict | Detail |
|---|---|---|---|---|---|
| L-042 | gates · release | `analysis_options.yaml:14-16` | `strong-mode` keys are dead config on Dart 3 | Confirmed | `implicit-casts`/`implicit-dynamic` were removed from the analyzer and replaced by `language: strict-casts / strict-raw-types`; they are silently ignored, so the project's first mandatory gate is weaker than its config expresses. Cheap fix, may surface real issues. |
| L-043 | pipeline | `trip_recorder_service.dart:439` | Live `routePointCount` reports buffer occupancy, not points recorded | Confirmed | Sawtooths to zero on every flush; harmless only because no widget renders it today. |
| L-044 | arch | `lib/main.dart` | `HomeShell` mutates `_currentIndex` during `build()` | Confirmed | Assignment without `setState` makes build non-idempotent and can leave the NavigationBar's selected index disagreeing with the rendered body; the guard belongs in the tab handler or a `ref.listen`. |
| L-045 | arch | `trip_recorder_service.dart:18-70` | `TripMetrics` domain model lives in the data layer and is imported by presentation | Confirmed | Hand-written class with manual `copyWith` and formatting getters — the sole exception to the freezed/domain convention CLAUDE.md mandates, and two widgets import a data service purely to get the type. |
| L-046 | arch | `sensor_service.dart:79-80` | Stream merge silently swallows sensor errors | Confirmed | `listen(controller.add)` with no `onError`, so an accelerometer/gyroscope failure stops the merged stream without ever reaching the coordinator's error handler — detection goes quiet with no diagnostic. |
| L-047 | platform | iOS backup posture | Trip database still included in iCloud/device backups | Confirmed | Android sets `allowBackup="false"`; nothing on iOS sets `NSURLIsExcludedFromBackupKey`. Knowingly accepted and honestly disclosed in the privacy policy — a disclosed asymmetry, not a misrepresentation. |
| L-048 | release | `android/app/build.gradle.kts:65-71` | Release builds ship unminified and unobfuscated | Confirmed | `isMinifyEnabled`/`isShrinkResources` both false — a deliberate, well-argued T038 D6 deferral pending a physical-device smoke test; worth re-deciding before public release, not before internal beta. |
| L-049 | release | `publish_beta.sh` | Stale toolchain comments and a non-idempotent `git tag` | Confirmed | Comments name "Gradle 8.14 / AGP 9.3.0" against a 9.7.1 / 9.3.2 repo; `git tag "v$NEW_VERSION"` has no existence guard, so the documented keep-the-bump recovery re-run aborts *after* the upload. macOS-only by construction, so releasing is single-machine. |
| L-050 | release | `.github/workflows/ci.yml` | No formatting, coverage, or lockfile-integrity gate | Confirmed | No `dart format --set-exit-if-changed`, no coverage collection, and `flutter pub get` without `--enforce-lockfile` — with dependabot opening up to 5 pub PRs a week, lockfile enforcement is the cheap one to add. **Format gate closed** by the tribly build alignment: the 103-file backlog under `lib/`+`test/` was cleared in its own commit (`834451f`, listed in `.git-blame-ignore-revs`), and `check.sh` now runs `dart format --output=none --set-exit-if-changed lib test` ahead of analyze — so CI and `publish_beta.sh` both enforce it. **Still open**: coverage collection and `flutter pub get --enforce-lockfile`. |
| L-051 | release | `fastlane/Appfile` + `~/.secrets` | Play service account holds account-level Administrator across two apps | Confirmed | Correctly outside git and CI-overridable; the residual risk is blast radius — one leaked key publishes both Pedalons and AutoRide, and the scope exceeds what an internal-track upload needs. A per-app Release Manager account would shrink it. |
| L-052 | release · docs | `README.md` | Claims a closed beta that has never shipped | Confirmed | Tells users to ask for an internal-tester invite, but `git tag` is empty, pubspec is still `1.0.0+1`, and the Play Console prerequisites are listed as outstanding — step 1 of the README yields nothing today. |
| L-053 | docs | `TASKS.md`, T038/T039 docs | Release tasks declare a dependency on still-pending T033 | Confirmed | CLAUDE.md says "never start a task before its dependencies are complete" and TASKS.md repeats it; T038 (shipped) and T039 both list T033 (☐). Either the dependency is wrong or the rule is decorative — neither document acknowledges it. |
| L-054 | docs | `tasks/T037-privacy-policy.md` | Checklist stale: asks for an edit already made and cites a vanished version string | Confirmed | The DoD item "TASKS.md dependency changed from T034 to none" is unchecked though TASKS.md already says exactly that; §5.6's rationale for deferring the README Export claim quotes "Version: 0.1.0 (Early Development)", which the README no longer contains. Its genuinely open items are tracked accurately. |
| L-055 | docs | `README.md` roadmap | Checkboxes contradict the code in both directions | Confirmed | "Automatic trip detection" is checked though its coordinator has no live entry point; "Route visualization on maps" is unchecked though `flutter_map` ships and three map widgets are wired into the trip screens. |
| L-056 | docs | `CLAUDE.md` structure diagram | Lists empty `shared/` subdirectories and omits three live `core/` subtrees | Confirmed | `shared/models` and `shared/providers` hold no code; `core/permissions`, `core/platform` and `core/extensions` exist, are actively used, and are referenced elsewhere in CLAUDE.md but absent from the map a new session builds its mental model from. |

### Informational — including confirmed-healthy state

| ID | Dim | Area | Title | Verdict | Detail |
|---|---|---|---|---|---|
| L-057 | platform | Android manifest `<queries>` | No `<queries>` entry for web `ACTION_VIEW` despite `url_launcher` use | Confirmed | Works today because http/https browser visibility is automatic and the code does not call `canLaunchUrl`; adding such a gate or a non-http scheme would break the store-filed legal URLs silently on Android 11+. |
| L-058 | pipeline · arch · gates | repo-wide | Gates green and every June fix verified intact after the toolchain upgrade | Confirmed | `flutter analyze` clean, 190/190 tests, no deprecated-API fallout; gravity check, hysteresis, cadence span, weighted confidence, disposal fixes, `_disposed` guard, metrics ticker and keepAlive DB owner all still present and correct. |
| L-059 | gates | `ci.yml`, `.gitignore` | No stale build_runner output is possible — CI regenerates before every gate | Confirmed | 0 tracked `.g.dart`/`.freezed.dart` (44 on disk), CI runs `dart run build_runner build --delete-conflicting-outputs` on a pinned Flutter 3.47.2 before analyze and test. June's critical stale-codegen incident is structurally prevented. |
| L-060 | arch | `lib/` | Subscription and timer disposal is healthy across the codebase | Confirmed | Every `StreamSubscription` and `Timer` has a cancel path wired to `ref.onDispose` (or a `finally`); the only uncancelled `Timer.periodic` lives in the background isolate, torn down wholesale by `stopSelf()`. |
| L-061 | arch | `lib/` | Riverpod `Ref` typing, freezed conventions and codegen fully compliant | Confirmed | No generated `XxxRef` types remain; all 12 freezed files follow sealed-class → private ctor → factory → extension exactly; the strict lint set passes clean on the upgraded toolchain. |
| L-062 | gates | detectors / state machine / repository | Where tests reach production code, they are substantive | Confirmed | `trip_stop_detector` 100 % with both June fixes as named regressions plus realistic scenarios; `trip_start_detector` 91.7 %, `trip_repository` 84.7 % (incl. the batched IN-query test), `trip_state_machine` 74.1 %; no flakes, no skips. |
| L-063 | release | repo-wide git history | No secrets committed and no key material in history | Confirmed | Only `key.properties.example` (placeholders) is tracked; no `.jks`/`.keystore`/`.p8`/service-account JSON on any ref; `key.properties` and `local.properties` are ignored; `publish_beta.sh` refuses to build without the keystore. |
| L-064 | release | `pubspec.yaml` / `.lock` | Dependency health is good after the Flutter 3.47.2 upgrade | Confirmed | Direct and dev dependencies all up-to-date, only SDK-pinned transitives lag; `json_annotation` correctly direct; running the gates leaves the tree clean; all ordinary caret constraints, no overrides or git/path sources. |
| L-065 | docs | `docs/` | Legal site content is accurate and internally consistent | Confirmed | `_config.yml` (url + `/autoride` baseurl + relative-links), `index.md`, and the two legal documents agree with each other, with the README's privacy section and with `data-safety.md`; the README's published URLs match the configured base. No drift. |
| L-066 | docs | `tasks/AUDIT-FINDINGS.md`, `tasks/BLOCKED-pipeline-refactor.md` | Both prior-audit documents are still technically accurate | Confirmed | Their gate claims reproduce exactly and every code-level assertion re-verified true today, including the `#5 → #2 → #3 → #4/#11/#7/#8` dependency order. Their weakness is reachability, not accuracy — see L-019. |

---

## 4. Prior-audit reconciliation (2026-06-17 → 2026-08-31)

### 4.1 The blocked cluster — status: **all still open, none regressed**

| June # | Item | Status today | Ledger ID |
|---|---|---|---|
| #5 | Streams consumed via direct provider-function calls | **Still open**, unchanged; all six call sites verbatim. New: the shared-buffer double-loop mechanism (L-003) and the recorder's `onDispose`-in-`build` hazard (L-010) are sharper consequences than June recorded. | L-002 |
| #2 | Session state can be lost (autoDispose vs live trip) | **Still open**, unchanged; the only `keepAlive` in `lib/` remains `databaseProvider`. New: `HomeShell`'s single-child rendering makes the loss reachable by one tab tap. | L-005 |
| #3 | Motion-gated GPS is a no-op | **Still open**, unchanged; `FIXME(T006)` comments intact, `gpsControllerProvider` unreferenced. | L-004 |
| #4 | Adaptive battery settings inert | **Still open**, unchanged; only mention in `lib/` is a FIXME comment. | L-006 |
| #7/#8 | Background isolate disconnected and non-adaptive | **Still open**, unchanged. New: its only consumer (`locationTrackingProvider`) is itself unreferenced, so the isolate's output currently reaches *no* code at all. | L-007 |
| #11 | Automatic detection has no live entry point | **Still open and broader than documented** — not only is auto-detection unstarted, there is no manual start either, so no trip can begin by any route. | L-001 |
| #12/#13/#29 (partial) | Recorder/coordinator/isolate paths untestable | **Still open**; the coverage numbers now quantify it (coordinator 14.3 %, recorder's location handler wholly uncovered). | L-015 |

### 4.2 June's fixed table — status: **all 20 fixes verified intact**

Every entry in `AUDIT-FINDINGS.md`'s "Fixed in this pass" and "Completed in follow-up" tables was re-checked in situ and is still present and correct (#0, #1, #6, #9, #10, #14, #15, #16, #17, #18, #19, #21, #22, #23, #24, #26, #27, #28, plus the #12/#13/#29 test additions). The Flutter 3.47.2 / Dart 3.13 upgrade regressed none of them. **No regressions found.**

One nuance worth recording: fix #9 (loud logging on flush failure) is intact but does not achieve its intent — the final flush still discards the buffer (L-008). And fixes #23/#24 landed in `CyclingPatternDetector`, which no code path executes and no test loads (L-011), so they are correct but unexercised.

### 4.3 Net movement since June

- **Resolved**: nothing from the deferred cluster.
- **Still open**: 7 cluster items + both partial test items.
- **Regressed**: none.
- **Newly found**: 3 pipeline defects (L-008, L-009, L-022), 3 architecture failure modes (L-003, L-010, L-025), the whole quality-gate/phantom-coverage picture (L-011, L-013, L-014, L-026), the notification-permission gap (L-016), and the full release/docs dimensions, which the June audit did not cover at all.

---

## 5. Recommended next actions

Ordered. Steps 1–3 are cheap and unblock everything else; step 4 is the real work and needs a device.

**0 — Maintainer decisions (blocking, ~30 min of thinking).** `BLOCKED-pipeline-refactor.md` still asks for exactly three, unchanged and still correct: (a) what owns a trip session's lifetime (`keepAlive` on the three providers / a scoped `ref.keepAlive()` link / a single session-owner provider); (b) whether `GPSController` owns the position stream or is deleted in favour of gating inside the coordinator; (c) when auto-detection should start (app launch after permissions / a background-tracking setting / tied to the foreground service). Also confirm a physical Android device is available for validation. *Nothing below step 3 can be responsibly landed without these.*

**1 — Make the tracker tell the truth (docs, ~1 h).** ✅ *Done in `b84bc88` — see Remediation log.* Add a ⚠️ Blocked task — suggested **T041: Core tracking-pipeline refactor** — to `TASKS.md`, linking both audit documents and this ledger, and set `Blocked: 1`. Reopen T006 and T013 (or split their unfinished halves into T041). Fix the T038 detail-doc status, the `Last Updated` stamp and the Phase-10 wording. → L-019, L-020, L-036, L-037, L-041, L-053, L-054.

**2 — Correct the documentation that misleads the next session (docs, ~1–2 h).** ✅ *Done in `9fcfd6e` — see Remediation log.* Strip or clearly future-tag the README's ML/HAR claims, the ">90 % accuracy" FAQ line and the "Physical Activity" permission; fix the roadmap checkboxes and the closed-beta section; replace `flutter format .` and the dead test path; align the build_runner invocation with CI; fix CLAUDE.md's battery table, commit format and structure diagram. → L-021, L-028, L-038, L-039, L-040, L-052, L-055, L-056.

**3 — Bounded code fixes that need no device and no decision (~half a day).** ✅ *Done in `11e74b7` (except L-028's manifest side and the L-008 test — see Remediation log).* In rough value order: request `POST_NOTIFICATIONS` at runtime during onboarding (L-016); retry-or-persist the final route-point flush instead of clearing it (L-008); re-subscribe the location stream on error and reconsider the 30 s `timeLimit` (L-009); populate `locationServiceProvider` so the map marker and re-center work (L-025); reconcile `MotionWindow`'s literals with `AppConstants` (L-023); convert the per-sample detection counters to time- or window-based (L-022); forward `onError` in the sensor merge (L-046); move the `HomeShell` index guard out of `build` (L-044); re-read background-permission status on app resume (L-030); replace the `strong-mode` keys with `language: strict-casts/strict-raw-types` and fix whatever it surfaces (L-042); either make `PlatformConfigValidator` assert something real or delete it (L-029); wire `package_info_plus` into the About row (L-031). Then prune the dead constants and the 17 unreferenced providers, or annotate each with the task that will consume it (L-012, L-024).

**4 — The pipeline refactor, one step at a time with on-device validation (T041, depends on step 0).** ✅ *Code complete in `7afb833`/`529db42`/`da3ad62` per the four maintainer decisions of 2026-08-31 — on-device validation outstanding, see `tasks/T041-device-validation.md` and the Remediation log.* Follow the June dependency order, which is still correct: **#5** providerize the six stream call sites (unblocks injection and de-dups subscriptions) → **#2** implement the chosen session ownership → **#3** implement real motion-gated GPS → then **#4** adaptive settings, **#11** a real entry point (and a manual start control on the tracking screen), and **#7/#8** one source of truth for location. Validate after each step: GPS demonstrably stops when stationary, a trip survives backgrounding and a tab switch, background recording continues under OS suspension, drain ≤ ~5 %/hr. This closes L-001 through L-007, L-010 and L-011, and retires T006/T013/T032.

**5 — Rebuild the test surface around what actually ships (T029 recut, T030, T031).** ✅ *Done in `a3dd31c`/`99eae4c` (T030 partially — remaining screens tracked in TASKS.md) — see Remediation log.* Point `database_service_test` at the production `DatabaseService` and delete the duplicated DDL helper (L-014); rewrite or delete the three other phantom test files so a green tick means something (L-011, L-026); once step 4's #5 lands, add the coordinator-routing and recorder-distance/flush tests that overrides finally make possible (L-015); start T030 with the onboarding permission flow and the tracking screen (L-013). Then close T033 honestly or drop it as a dependency of T038/T039.

**6 — Release, after step 4 makes the app worth installing.** ⏳ *Largely done for iOS (rows 6a–6d: T039 shipped and proven with TestFlight builds 3–4, L-049 fixed, store surface cleared to 2 blockers). Still open from this step: L-018 (CI build job), L-050 (lockfile/format gate), L-032 (changelog lane), L-035 (release_status reminder), L-034 (data-safety re-stamp), L-033 (Play feature graphic + screenshots, now joined by the iOS screenshots), L-048 (R8), L-051 (service-account scope).* Add a build job to CI (APK/AAB, plus a macOS/Xcode job once T039 exists) so gradle bumps are verified (L-018); add `--enforce-lockfile` and `dart format --set-exit-if-changed` (L-050). Complete T038's manual Play Console items, un-skip the changelog upload, and set a reminder to flip `release_status` after the first upload (L-032, L-035). Fix `publish_beta.sh`'s stale comments and tag guard (L-049). Re-run `data-safety.md` §8 against `develop` and re-stamp it (L-034). Then **T039** as the single largest remaining release item (L-017), with the Play feature graphic and device-captured screenshots (L-033) in parallel since they have lead time. Re-decide R8 (L-048) and scope down the Play service account (L-051) before the public release, not before the internal one.


**Decision (2026-09-01) — L-075: a timeout is not a false start.**
The 30 s `Detecting` timeout and the 30 s post-false-start cooldown were doing the same job
badly, from opposite ends. Options considered and why the chosen one won:

1. **Drop the cooldown on timeout entirely** (chosen) rather than shorten it to ~5 s. A shorter
   cooldown is still a blind window bought with nothing: the timeout fires precisely because *no
   trip was started*, so there is no false positive to suppress and no evidence about the next
   30 s. Shortening it would only make the bug smaller. The cooldown's stated purpose — "prevents
   immediate restart after false start" — is met exactly once: a trip that started and was
   discarded, which is now the only path that arms it.
2. **Enter `Detecting` on a counted detection, not on any motion** (chosen) rather than making
   `Detecting` purely internal to the detector. Making it internal is the cleaner design but is
   not a minimal change: `TripStateMachine.startTripWithId` transitions out of `detecting` and
   nothing else, the manual start button in `AutoDetectionController` opens the phase by hand
   before starting, `hasDetectionTimedOut` is defined on it, and the tracking screen reads it.
   Gating the *entry* keeps every one of those working while removing the churn — the phase now
   opens on the same event the streak does. `startDetecting()` is idle-only, so the call is
   idempotent and is made on the confirming sample too.
3. **Keep the 30 s timeout.** Without the cooldown and the teardown it is inert bookkeeping: it
   returns the machine to idle and drops an unconfirmed streak. Removing it instead would leave
   `Detecting` latched forever on a single noisy sample.
4. **Drop the timeout's stream restart.** `_suspendListening()` + a 100 ms `startListening()` also
   closed the GPS gate, so a walking user's positions were re-acquired every 30 s. Nothing needed
   restarting: the detectors are reset explicitly and the gate re-evaluates on the next sample.

`wakelock_plus` was removed rather than wired up: both platform implementations are *screen* wake
locks tied to a foregrounded activity (`FLAG_KEEP_SCREEN_ON` / `isIdleTimerDisabled`), verified in
`~/.pub-cache`. Enabling one during a ride would keep the display on — battery cost, no sensor
benefit — and would do nothing at all in the case that matters, the app in the background, where
`flutter_background_service_android`'s `PARTIAL_WAKE_LOCK` is what actually keeps the CPU running.


**Decision (2026-09-01) — L-076: the detection phase is buffered and replayed, not re-derived.**
The gap is structural: confirmation is necessarily *late* (three consecutive detections, and the
GPS gate opens before the detector says anything), so the only way a trip can start where the ride
started is to keep what was seen while deciding. Options considered:

1. **Buffer in the coordinator and replay into the recorder** (chosen) rather than moving the
   location subscription's ownership into the recorder, or having the recorder query the
   repository for recent fixes. The coordinator is already the only owner of a detection-phase GPS
   subscription (audit #3), so the fixes cost nothing extra to keep; nothing else in the app knows
   they exist, and they are never persisted before a trip claims them. Handing them over as an
   argument keeps the recorder's contract explicit — a caller with no trustworthy history passes
   nothing and gets exactly the old behaviour.
2. **Replay through the live path** (chosen) rather than a bespoke prefix accumulator. A second
   implementation of "what counts as a route point" would drift from the first the moment either
   filter changed. `_handleLocationUpdate` is split into its guard half (active trip, not paused)
   and `_recordLocation`, the filter/accumulate half; the replay calls the latter. That also makes
   the replay independent of where `startTripWithId` sits in `_startRecording` — the state-machine
   phase is no longer part of the question.
3. **Skim to the first fix at `cyclingSpeedMin`, keeping the whole tail** (chosen) rather than
   filtering fix-by-fix on speed, or keeping the buffer whole. The gate opens on *any* movement,
   walking included, so the head of the buffer is routinely the approach to the bike: keeping it
   would put the trip's origin at the front door and add the walk to the distance. But filtering
   each fix independently would delete the legitimate slow moments a few seconds into a ride (a
   junction, a red light) and break the route into disconnected jumps. The first fix at cycling
   speed is where the ride demonstrably began; everything from there is the ride. Nothing at all
   above 8 km/h ⇒ nothing is prefixed, and the trip starts at confirmation as before.
4. **Back-date `startTime`, not just the distance.** Carrying the metres without the seconds would
   have made every trip's duration too short and its average speed too high — a worse lie than the
   one being fixed. `Trip.toMap()` writes `start_time`, so the 30 s snapshot and the final write
   carry it anyway; the extra immediate `updateTrip` exists only for the process-death window.
5. **Two bounds, 90 s and 64 points.** 90 s covers the worst case the detection phase can produce
   (30 s of `Detecting` + confirmation + the recorder's first-fix delay) with margin, and is short
   enough that nothing a rider would call "before the trip" can survive in it. 64 points is a
   guard, not the operative limit: at a 15 m distance filter and ~20 km/h a fix lands about every
   3 s, so 90 s is ~30 points. Either bound alone would be enough in normal operation; both are
   there because a stalled clock defeats the first and a chatty plugin defeats the second.

**Interaction with L-068 (sub-60 s trips are deleted).** The rule is unchanged and still applies to
the *whole* trip, prefix included — which is the behaviour that was wanted. A ride confirmed after
40 s of actual riding now arrives at `stopRecording` already carrying those 40 s, so a rider who
sets off, is detected, and stops after 25 more seconds keeps a 65 s trip instead of having a real
65 s ride deleted as a 25 s false start. In the other direction nothing gets easier to keep by
accident: a false start has no fixes above 8 km/h to prefix, so it still measures the few seconds
it really lasted and is still deleted. The cooldown armed on a discarded trip (L-075) is unaffected.

**Decision (2026-09-02) — L-078: the foreground-service provider is `keepAlive`, and the log distinguishes the two platforms.**

Two audit logs exported the same day from a Pixel 6a and an iPhone 14,3 on build 1.0.0+8 said the
iPhone had never started its foreground service — the same error at both session starts, and not one
`fgs` line in 26 000 events.

1. **`keepAlive`, not a `ref.keepAlive()` inside the notifier.** The provider's only consumer reaches
   it through `ref.read(...notifier)` and never watches or listens to it, which is legitimate — a
   foreground service is not a value anyone renders. But an autoDispose element read that way has no
   subscriber, so Riverpod destroys it at the first async gap; `initialize()` awaits
   `notificationServiceProvider.future` (L-072), which guarantees one. Making the *element* live for
   the app's lifetime is the honest statement: there is exactly one OS-level service, and one
   `FlutterBackgroundService()` should mirror it rather than being rebuilt on every read.
   `ref.mounted` guards on the two state writes are belt and braces, in the shape the repository
   already uses in `LocationPermissionService`.
2. **A swallowed exception must still leave a line.** The catch is correct — detection and recording
   go on without the service — but silence made "failed" and "never called" the same observation.
   `fgs a:fail` with the exception text costs one line per session and is what turns a field report
   into a diagnosis.
3. **`plat` on every `fgs` line, because the two platforms are not doing the same thing.** The
   foreground service is Android's mechanism. On iOS `flutter_background_service` starts a second
   FlutterEngine and holds no notification; nothing there keeps the process alive. A reader comparing
   the two logs without that field concludes the iPhone is missing a service it was never going to
   have.
4. **What actually killed the iPhone process is a different question, and the log could not answer
   it.** The heartbeats show the process running normally backgrounded for 2 min 20 (`n` 31, `mn`
   ~3084) and then stopping dead, with the next line a cold start 40 min later — a *termination*, not
   a suspension, since no `hb` ever came back with a large `dt`. On iOS that is the signature of
   "While Using" rather than "Always". The existing `perm` line could not tell them apart: its `loc`
   comes from `LocationPermissionStatus`, which folds both into `granted`. The new `perm k:background`
   reports `backgroundLocationStatusProvider` — already `keepAlive`, already refreshed on resume, and
   already the source of the settings banner — so no new permission code exists; only the journalling
   of a value the app had all along. Emitted unconditionally at each session start as well as on
   change, because a change-only line is written before the user turns the log on.

5. **`BGTaskSchedulerPermittedIdentifiers` declared, while we are in the plist.**
   `flutter_background_service_ios` registers `dev.flutter.background.refresh` from
   `didFinishLaunchingWithOptions` on every launch and submits a `BGAppRefreshTaskRequest` for it when
   the app is backgrounded; with the identifier undeclared the submit throws and the plugin swallows
   it ("Could not schedule app refresh"), so the whole BGAppRefresh path was inert. Nothing crashed
   either way, and this buys **nothing today** — `onIosBackground` is a stub that returns `true` — but
   a declared-and-inert path is honest where an undeclared one is a trap for the next reader. It is
   unrelated to item 8: a 15-minute app-refresh window cannot catch the start of a ride, which is why
   it was never the mechanism being counted on.

Deliberately not done here: the iOS background strategy itself. If the next log says `alw` is true and
the heartbeats still stop, the cause is in CoreLocation configuration (a gate that closes the only
subscription holding the process, `showBackgroundLocationIndicator`) and is a change of behaviour, not
of instrumentation.


## 6. Field findings — 2026-09-02 control run without a ride (build 1.0.0+9)

**Source**: two verbose audit logs exported the same evening — iPhone 14,3 / iOS 26.6.1
(`autoride-audit-20260902-1908.ndjson.gz`, 1 929 lines, 15:50→19:08 CEST) and Pixel 6a / Android 17
(`autoride-audit-20260902-1911.ndjson.gz`, 151 212 lines, 17:05→19:11 CEST). The maintainer went
shopping on foot and by transport, **no bike**. Both phones ran 1.0.0+9, i.e. `07fabee` + `2b0440d`
on top of 1.0.0+8 (the `start` emit is at 1 Hz and `fgs start plat:ios` is present, so both fixes
were in). A run with no ride is the false-positive control the checklist never had: the only correct
outcome is zero trips. The Pixel recorded four, all 0 m; the iPhone saw nothing of the outing.

Diagnoses only. Each row names the task that owns it (T044–T047 in `TASKS.md`, section 11.2); no
solution has been chosen for any of them yet.

### High

| ID | Dim | Where | Finding | Status | Evidence |
|---|---|---|---|---|---|
| L-079 | pipeline | `trip_start_detector.dart` | Walking scores as cycling, and with no GPS the score is 100 % motion | Confirmed (device) | Every `start go:true` and every aborted `detecting` window (9 `dto` in 30 min of walking in a shop, 2 starts) carries `mag` 12–15 m/s² and `gyr` 1.4–2.0 rad/s — inside the single-sample cycling fit. **Correction (T045, 2026-09-02)**: `spk` is present on **2 384** of the 6 389 evaluations, not absent on all of them. What the 2 384 say is stronger than the original claim: not one of them reached the 0.7 threshold (highest 0.53), because a fix reading 0 km/h scores `speedScore` 0 and caps the confidence at `motion × 0.6 = 0.60` — arithmetically below the threshold, not merely damped. Recomputing `motionScore` from each line's `mag`/`gyr` reproduces `c` to within 0.0006 on both groups, so this is the formula, not a correlation. The 4 005 evaluations *without* a fix are where all 21 threshold crossings and both `go:true` live. L-022's fix made the *streak* 1 Hz; the *confidence* is still a one-sample fit, and the three-layer detector (L-011) is still dead. The vehicle ride home (13 gate openings, 18:16–18:38) produced no false start: the failure is specific to walking. → **T044** |
| L-080 | pipeline · arch | coordinator `_analyzeForTripStart` / recorder `startRecording` | Two trips started from one departure (trips 5 and 6, same millisecond) | Confirmed (device) | Two `start go:true` in the same second each reached `startRecording`. The recorder's `_activeTrip != null` guard is only set after the `await saveTrip`, the state machine stays `detecting` until `startTripWithId`, and the detector keeps answering `shouldStart` for every sample inside the evaluation interval. Trip 5 got a database row and nothing else — no `st`, no stop — and is left `active` for `TripRecoveryService` (L-068) to close at the next launch. L-075's cooldown never armed: neither trip is a "false start" by its definition. → **T044**, closed by remediation row 20: both the coordinator and the recorder claim the departure synchronously, before the first `await` on the start path. |
| L-081 | pipeline | recorder stop path / L-068 rule | A trip with zero route points is saved as a ride | Confirmed (device) | Trip 4: 627 s, one fix (accuracy 100 m, dropped by `rpAcc` 50), `dist` 0, saved. Trip 6: 134 s, no fix at all, saved. L-068 deletes only trips shorter than `minTripDurationSeconds`; nothing looks at distance or point count. Both ended through safety nets rather than a decision: trip 4 by the L-074 watchdog after the full 600 s, trip 6 by `maxPause` (`pd` 299). Three pause/resume cycles on trip 4 came from `gps+vib` windows whose network fixes all read 0 km/h. → **T044**. Half closed by remediation row 21: a recording with fewer than `minTripRoutePoints` route points is deleted rather than saved, on the live stop path as it already was on the recovery path. The safety-net ending is untouched and is the detection half — it stays with T044/T045, and the next control run has to count the `trip discard` lines with `n: 0` to see it. |
| L-082 | pipeline | `trip_stop_detector.dart`, resume path | ~~Resume is decided over 5 *samples*, not 5 seconds~~ | **Withdrawn (T045, 2026-09-02) — not a defect** | The original reading was that all three `res go:true` on trip 4 carry `cm:5` while `res` is evaluated per motion sample, i.e. ~100 ms of movement. Wrong on both halves. `shouldResumeTrip` does not read `cm` at all: it decides on `state.movementStartTime` against `resumeMovementThresholdSeconds` (5 s of *continuous* movement), and that code was already in 1.0.0+9 (`git show 03e2b03:…/trip_stop_detector.dart`). `cm` is the `analyzeForTripStop` hysteresis counter, which advances once per `detectionEvaluationInterval` — measured at 1 014 ms a step in this very log — and is zeroed by any stationary reading. So `cm:5` *is* five seconds. All three resumes show cm 1→5 over 4.05 s plus the ~1 s before the first increment: ≥ 5 s of continuous movement, exactly as designed. T041 item 9 is satisfied on this evidence. The `mv` field T047 added to `res` reports the quantity the decision is actually made on and will confirm it directly on the next run. What the three resumes *do* show is a walker's pocket producing five seconds of continuous non-stationary motion — which is L-079's problem, not the resume rule's. |
| L-083 | pipeline · battery | coordinator GPS gate / `MotionStateWindow` | The gate never closes while the phone is carried on foot | Confirmed (device) | Pixel: one continuous open interval 17:16:38→18:13:03 (56 min) for 4 usable fixes; 195 `gate sched` for 15 closes; 4 058 s open in 2 h 05. Every "moving" window verdict re-arms the 30 s timer, so a walker keeps GPS on for nothing. `07fabee`'s window fixes the phone lying still (iPhone at home: 7 min open then one close, against "never" on +8) — not the phone in a pocket. Item 4 cannot be quoted from this run (verbose level). → **T045**, **still open** after T045: the finding stands and the numbers below sharpen it, but the fix is sequenced behind L-079 (see the decision paragraph in §6). Sharper evidence: the longest interval is 17:35:16→18:13:03, 38 min, entirely outside any trip, and it produced **4** fixes — all at 0 km/h and 100–200 m accuracy, i.e. network fixes, so the receiver was not even the cost it looks like. Over the whole file: 31 fixes in 2 h 05, every one of them 0 km/h. |
| L-084 | platform · pipeline | iOS background / GPS gate | iOS suspends the process the moment the gate closes, "Always" or not | **Fixed** (T046) — pending the device runs | `perm {alw:true, acc:precise}`, `fgs start plat:ios`, `app paused` 16:05:32, gate `close inactivityTimeout` 16:04:51. Heartbeats after that: 16:21:01 (`dt` 946 s), 16:36:04 (`dt` 903 s), 19:07:29 (`dt` 9 085 s = 2 h 31). No launch header in between → a **suspension**, not the 1.0.0+8 termination. The 16:36 wake (gate open, one 27 m fix at 12 km/h) lasted one tick. The whole outing is invisible on iOS. This is precisely the case the L-078 decision set aside ("a gate that closes the only subscription holding the process"): T041 item 8's iOS verdict ("While Using") was one of two causes, and this is the other. → **T046** |

### Medium

| ID | Dim | Where | Finding | Status | Evidence |
|---|---|---|---|---|---|
| L-085 | gates · battery | coordinator `_analyzeForTripStop` / `_analyzeForResume` audit emits | Verbose `win`/`stop`/`res` fire per motion sample, and the log purges its own session | Confirmed (device) | Inter-event gaps 1–12 ms; 80 103 `win` + 33 036 `stop` + 23 535 `res` = 90 % of the Pixel file for ~26 min of recording; 12 MB uncompressed for 2 h. The 20 MB byte bound (`auditMaxBytes`) purged everything before 17:05:54 **silently** (a retention purge is not an `aud` event, by the L-077 design): no launch header, no `sess start`, no `fgs`, no `perm`, and trip 4 starts mid-flight — T041 item 8 is unverifiable from this log on Android. Same defect class as the `start` emit throttled in `07fabee`, on the two paths it did not touch. → **T047**, closed by remediation row 19: the three emits are throttled and a purge now leaves an `aud {a:"purge"}` line. |

### Low

| ID | Dim | Where | Finding | Status | Evidence |
|---|---|---|---|---|---|
| L-086 | gates | audit emit sites, sensor pacing | Duplicate and mutually inconsistent emissions | Confirmed (device) | `perm k:background why:change` emitted twice, identical, on every `app resumed` (iOS ×4, Pixel ×1); two `bat` lines in the same second at every session restart; trip 6 reports `pau` 269 (recorder, from the pause transition) while the detector's `pd` reads 299 (from stationary onset) — two clocks for one pause; Pixel `hb.mn` median 1 669 per 30 s = 55.6 Hz against `hzN` 50, and 2 493 (83 Hz) once foregrounded, where `07fabee` claims "the configured rate exactly" (iPhone: 1 542 = 51.4 Hz). → **T047**, closed by remediation row 19 — except the rate itself, which is now *reported* (`hb.hz`) rather than enforced; enforcing it belongs to T045. |

**Confirmed healthy on the same run**: Android background survival (245 heartbeats, `n` 30/31, `mn` > 0, no `app resumed` for 2 h — item 8's Android prerequisite holds); the L-074 watchdog fired at exactly `el` 600 with `ref lastFix`, logged its warning, stopped the trip and restarted the session; the L-076 buffer emptied on every `inactivityTimeout`; no `err` and no `aud overflow` on either phone; Pixel battery 100 → 97 % in 2 h (verbose — indicative only).

**Decision (2026-09-02) — T045: the rate hold ships, the GPS gate waits for L-079.**

The obvious fix for L-083 is to stop letting a "moving" verdict hold the gate open — a
productivity bound (close after N minutes with no fix at `cyclingSpeedMin`), or letting GPS vote
to close as well as motion votes to open. It is not shipped here, and the reason is worth writing
down because the first reason considered was wrong.

*The wrong reason.* A fix reading 0 km/h caps the start confidence at `motion × 0.6 = 0.60`,
below the 0.7 threshold, so no evaluation that had a fix could ever start a trip — 0 of 2 384,
against 21 threshold crossings in the 4 005 without one, both `go:true` among them. It looks
exactly like "the open gate is the only thing holding the false-start rate down". It is not: a
departure is three counted detections inside `tripStartDetectionWindowSeconds`, not one crossing.
Replaying the streak machine over the same log with every `c` replaced by its motion-only value —
the gate closed everywhere — yields **the same single departure, at the same second**. Only 8 of
the 2 384 would have crossed the threshold motion-only, and they never group three-in-five-seconds.
The base rates match too (0.34 % against 0.52 %), so the gate is not selecting calmer periods.
Closing the gate would have cost nothing on this run.

*The right reason.* Closing the gate puts **100 % of evaluations on the motion-only path**, which
is precisely the condition L-079 describes as broken ("with no GPS the score is 100 % motion").
Generalising a condition we already know is the defect, before the single-sample fit is replaced,
is the wrong order — even though this particular run would not have noticed. L-083's fix therefore
follows L-079's, and the counterfactual above is recorded so nobody has to re-derive it.

*A finding on the way, and it belongs in the same queue.* `_lastLocation` is only cleared when the
gate closes or GPS errors — there is **no freshness check** before `analyzeForTripStart`, though
`stationaryGpsMaxAge` (10 s) exists and `TripStopDetector._freshSpeedKmh` applies it. Across the
38-minute interval with 4 fixes, a fix more than ten minutes old kept the start confidence pinned
at zero. So the damping described above is partly an accident of staleness rather than a
measurement. Fixing it in isolation would raise the motion-only share exactly as closing the gate
does, so it waits on L-079 too.

**Recommended order** (as executed): T047, then T044's L-080 half, then its L-081 half, then T045's rate hold. What remains is one cluster, not four tasks: **L-079** (the single-sample fit), and behind it L-083, the `_lastLocation` freshness gap and the safety-net half of L-081 — all of them wait on the detector. Then the T046 decision, which is a trade-off against the battery target and deserves its own decision paragraph here before any code.

**Decision (2026-09-03) — T046: iOS keeps a coarse session while idle, and hands the relaunch job to CoreLocation.**

L-084 is not a bug in the gate. The gate is right, and on Android it is right for the reason
L-067 records: the foreground service holds the process whatever GPS is doing, so closing the
gate costs nothing but a receiver. On iOS there is no such holder. The location session **is**
the process's reason to be scheduled, so `_closeGpsGate` removes the last one, the OS suspends
the app within a minute, and `sensors_plus` stops delivering — which means the motion that was
supposed to re-open the gate never arrives. The state is absorbing, and "Always" does not
help: it was granted on the 2026-09-02 run and the process was still gone for 2 h 31.

*What was traded.* Three ways out were on the table.

1. **Significant-change only while idle.** Costs literally nothing — the motion coprocessor
   serves it — and it also solves the relaunch problem on its own. But it wakes the process
   about every 500 m, so a departure is noticed several minutes and up to half a kilometre
   late. That is the same failure T048 has just spent a task removing from the other end of
   the pipeline, and it would make the iPhone's "three minutes and 1.3 km late" the *designed*
   behaviour rather than a defect.
2. **A coarse session, permanently, while the gate is closed.** `kCLLocationAccuracyThree`
   `Kilometers` with a 3 km distance filter is served from cell and Wi-Fi; the GNSS receiver
   never runs. Against the < 5 %/h target the cost is not zero but it is not GPS either, and
   the process staying alive is what keeps the *sensors* — which are the actual detector —
   delivering. This is what `whereiwas` calls `keepCoarseUpdatesWhileStationary`, for the same
   reason and after the same reasoning.
3. **A time-of-day or recent-motion heuristic** switching between the two. Declined: it adds a
   rule that has to be validated on a device before it can be trusted, to save a fraction of a
   cost that is already small, on a task whose whole point is that the current behaviour is
   unpredictable.

(2) ships. The number that decides it is not battery, it is that under (1) the sensors are off
between wakes, so nothing else in the pipeline runs either — the gate is not the only thing
suspension breaks.

*What it does not buy, and where the Swift is unavoidable.* Keeping the process alive says
nothing about a process that is already dead. The only three APIs that relaunch a terminated
iOS app are `startMonitoringSignificantLocationChanges`, region monitoring and
`startMonitoringVisits`, and **geolocator exposes none of them** — so this is the one place
where the "Flutter only" constraint could not hold. Significant-change and visits are armed
for exactly as long as automatic detection is enabled, and re-armed **synchronously** in
`didFinishLaunchingWithOptions` from a `UserDefaults` flag: the event that relaunched the
process is delivered only to a manager already monitoring by the time launch returns, so
re-arming from Dart, after Riverpod has built, is too late. Region monitoring is not used —
it needs a centre to monitor, which is a decision the app has no basis to make.

*The separation that keeps T048 safe.* The native manager's fixes — coarse, significant-change
and visits alike — are **never** forwarded as positions. A 3 km fix reaching `_lastLocation`,
the pre-trip buffer or `GpsSpeedEstimator` would cap the start confidence exactly the way
L-087's bogus 0 km/h did, on a much bigger scale. They cross the channel as audit lines and
stop there, and the two managers are mutually exclusive by construction: the coordinator hands
the native session the *complement* of the gate.

*Assumed limits, stated because they are iOS's and not ours.* A user force-quitting from the
app switcher stops all background delivery until they open the app again — there is no API for
that. After a reboot nothing runs until the first unlock (data protection), and then nothing
runs until the first significant change, so a ride begun immediately after a reboot loses its
first ~500 m. Both are documented in `tasks/T046-ios-background-survival.md` rather than
worked around.

*Unvalidated.* Everything above is arithmetic and API contract. What a permanently-held coarse
session costs over a day, and whether a relaunch actually fires on this phone, are device
questions — T041 item 4 and the five-run protocol in the T046 task file. Nothing here is
closed until those run.

**Decision (2026-09-03) — T048 and T049 ship on one build, and the attribution is traded away
knowingly.**

T049 §5 puts the choice to the rider: T048's three fixes move evaluations *onto* the motion-only
path and T049's four tighten what that path may conclude, so running them on one build costs one
device session and confounds which change owns which outcome, while separate builds cost two and
separate it.

**One build.** Two reasons, and the first one is decisive: T048 is already shipped — 1.0.0+10 is
the build §8 was recorded on — so "separate builds" is not a sequencing choice at all, it is a
revert of shipped code onto a throwaway build. The second is that the two acceptance runs already
cover both tasks as they stand: T049's run 1 (an hour of indoor activity, zero trips) *is* the
control run T048 §5 asks for, and T049's run 2 (a real ride, one trip per phone within a minute
of departure, route matching a parallel Strava recording) *is* T048's acceptance run.

What is given up, stated so it is not rediscovered as a surprise: if run 2 fails to start a trip,
the log cannot say on its own whether the streak rule (L-093) is now too tight or T048's speed
trust never fired. The `start` lines carry `n`, `c` and `vt`, which is what would have to be read
to tell them apart — a streak that reaches 2 and dies is L-093's cost; one that never reaches 1 is
the confidence, i.e. T048's half.


---

## 7. Field findings — 2026-09-03 first ride with the log on (build 1.0.0+9)

**Source**: two verbose audit logs exported the same evening, both phones in a pocket on the same
7.4 km ride, 17:19→17:47 CEST — iPhone 14,3 / iOS 26.6.1
(`autoride-audit-20260903-1756.ndjson.gz`, 164 031 lines) and Pixel 6a / Android 17
(`autoride-audit-20260903-1759.ndjson.gz`, 166 955 lines). Both on 1.0.0+9, i.e. **before** the
T044/T045/T047 remediations — the `win`/`stop` flood of L-085 is present as expected and is not a
new finding.

This is the mirror image of the 2026-09-02 control run: a real ride, where the only correct outcome
is one trip on each phone. The iPhone recorded one, **three minutes and ~1.3 km late**. The Pixel
recorded **none at all**. Both failures come from the same arithmetic §6 already described from the
other side.

### High

| ID | Dim | Where | Finding | Status | Evidence |
|---|---|---|---|---|---|
| L-087 | pipeline | `trip_start_detector.dart:151-169` | A fix that reports a bogus 0 km/h is strictly worse than no fix at all — the same cap that fails to reject walking also vetoes a real ride | **Fixed** (T048) — pending the device runs | `_calculateStartConfidence` returns `motionScore` alone when `location == null` (up to 1.0), but `motion × 0.6 + speed × 0.4` when a fix is present — so a fix scoring `speedScore` 0 caps the confidence at **0.60**, below the 0.7 threshold, whatever the sensors say. §6's L-079 correction derived this cap from a walking run, where suppressing a start was the *desired* outcome and it read as damping. On a real ride it is a veto. **Pixel**: 1 942 of 2 092 evaluations during the ride carried a fix, every one reading 0 km/h; the highest confidence of the whole outing is **0.586** — 98 % of the 0.6 motion weight, i.e. the sensors had recognised the pedalling perfectly — and the trip could not start, arithmetically. **iPhone**: 192 of 219 fixes read `sp` 0 during a 19 km/h ride; the departure fired only on a single isolated fix reporting 23.1 km/h at 17:22:03, the fix after it reading 0 again. The asymmetry is visible in the log itself: at 17:52:55, vélo à l'arrêt, one jolt (`mag` 17.3, `gyr` 1.8) with `_lastLocation` null produced `c` **0.754** and a `detecting` window — the only threshold crossing of the Pixel's day was a false positive at a standstill, on the motion-only path. → **T048** |
| L-088 | platform · pipeline | `location_data.dart` ← geolocator Android | **`Position.speed` is 0 on every fix this Pixel produces**, whatever the fix is worth — and nothing can tell that from a rider standing still | **Handled** (T048); reframed 2026-09-03 | **The first wording was too narrow and is corrected here.** It read "the Pixel never obtained a GNSS fix — only network fixes", inferred from the 17:13 ride where 30 of 40 fixes exceeded 50 m accuracy on the round 100/200/300/500/600/700/800 m of the fused provider's cell ladder. The **morning** log of the same day refutes that cause while confirming the effect: on the 08:27→08:46 commute the receiver was excellent — 19 fixes at 14–43 m, a **median 11 m from the Strava track**, clocks agreeing to **+1.5 s** — and `sp` was still exactly 0 on all 23 of them, where Strava measured 12.7–34 km/h at those very points. Across four Pixel logs over two days: **159 fixes, not one with `sp > 0`**. `hd` says it from the other side — 0 on 100 % of Pixel fixes (Android's unset default) against `-1` on 207 of the iPhone's 237 (iOS's explicit invalid marker), and the 30 iPhone fixes carrying a real heading are exactly the 30 carrying a real speed. The defect is therefore neither the receiver nor the provider tier: `Location.hasSpeed()` is never consulted, the app is handed 0 for both "stationary" and "unknown", and through L-087 that zero vetoes the ride. → **T048** |

### Medium

| ID | Dim | Where | Finding | Status | Evidence |
|---|---|---|---|---|---|
| L-089 | pipeline | coordinator `trip_detection_coordinator.dart:847` | The start path reads `_lastLocation` at any age; the 10 s freshness rule exists but only the stop detector applies it | **Fixed** (T048) — pending the device runs | The finding §6 recorded in prose from the walking run ("no freshness check before `analyzeForTripStart`, though `stationaryGpsMaxAge` (10 s) exists and `TripStopDetector._freshSpeedKmh` applies it", `trip_stop_detector.dart:279`) now has a ride's numbers. On the Pixel, with fixes 30.7 s apart, **80 % of the 1 942 evaluations that carried a fix were scored against one older than the 10 s bound**, mean age 33.6 s. On the iPhone the fixes were fresh (mean 4.1 s, 7 % stale), which is what makes the two arms separable — see the note below. → **T048** |
| L-090 | pipeline · platform | `gps_speed_estimator.dart` / `app_constants.dart` | T048's own derived-speed bound was fixed at 30 s against a 30 s Android update interval, so it could never fire on that platform | **Fixed** (same day) | Found by replaying the shipped estimator over the two Pixel logs. 0 derivations across both rides; 14 pairs of the morning commute, accurate to 14–43 m, refused for 30.7 s against a 30 s bound. `locationUpdateNormal` is exactly 30 s and `intervalDuration` is served with jitter; the other modes (40/60/90 s) are further above it still. §3.1 of T048 was an iOS-only fix by accident. Bound now scaled from the mode's own interval (`derivedSpeedMaxGapFactor` 1.5); after the fix the morning ride derives 14 speeds, 14/14 in the cycling band. Full account and the before/after decision replay in the remediation prose below. |

### Low

| ID | Dim | Where | Finding | Status | Evidence |
|---|---|---|---|---|---|
| L-091 | gates | recorder stop path audit emit | `trip stop` and `trip discard` are each written twice | Confirmed (device) | Pixel 2026-09-03: `trip {a:"stop", id:7}` at 08:59:55.976 and .991, identical payloads 15 ms apart; `trip {a:"discard", id:8}` at 11:13:28.072 and .091, 19 ms apart. Same class as the duplicate `perm`/`bat` lines L-086 raised, on a site T047's de-duplication did not cover — and worse to read, because a reader counting trips in a log counts two. → open, unassigned |
| L-092 | pipeline | location stream / GPS gate | A 7 min 48 s hole in the fix stream with the gate open, covering the end of a ride | Confirmed (device) | Pixel 2026-09-03: `gate open motion` 08:26:45 → `close inactivityTimeout` 08:48:56, so the gate was open throughout; fixes stop at 08:40:42 and resume at 08:48:30, swallowing the last six minutes of a commute that ended 08:46:42. No `gps resub`, no `err`. Harmless on this run because no trip was active — but at 468 s it is within 2 minutes of `k.gpsLoss` (600), so the same hole during a ride would have come close to ending it through the L-074 watchdog. → open, unassigned |

**Confirmed healthy on the same run**: iPhone background survival with the screen off (the trip started at 17:22 with the app `paused` since 17:15:08; heartbeats `n` 31, `mn` ≈ 1 542 = 49.7 Hz measured against 50 configured, no gap); the L-074 watchdog armed on `lastFix` at the start and disarmed at the stop; the three pauses of the iPhone trip are legitimate (`sd` 0.05–0.13 against `sdMax` 0.8, `src` `gps+vib`) and total 82 s, so 7 372 m over 1 385 s of movement = 19.2 km/h, consistent with `avg` 18.1; the FIT export wrote 164 points; no `aud overflow` on either phone.

**Note — the three fixes of T048 compose; they are not one per device.**
This note first said the opposite ("neither device is saved by the other's fix"), reasoning from
the evening logs alone: the iPhone's lost fixes were accurate and fresh, so only a derived speed
could save it, and the Pixel's evening positions walk backwards, so only the accuracy and age arms
could save that one. The morning log supports the sharper statement. **Replayed over the 08:27
commute, 16 consecutive pairs of accurate fixes out of 16 yield a derived speed in the cycling
band** — 15.2 to 31.8 km/h, against Strava's own 12.7 to 34 at the same points. What matters is the
order. Derivation alone would still have been vetoed, because the network fixes interleaved among
the good ones give 93.5, 121.3 and 124.2 km/h, above `cycMax` and therefore `speedScore` 0 again;
the accuracy arm alone puts every evaluation on the motion-only path L-079 describes as broken.
Accuracy first, derivation on what survives: 16 of 16.

**Consequence for §6's ordering decision.** §6 sequenced L-083 and the freshness gap *behind* L-079
on the grounds that both would push 100 % of evaluations onto the motion-only path, which L-079
describes as broken. That argument is unchanged for L-083 (the gate). It no longer holds as stated
for the freshness gap: the 2026-09-03 run shows the same cap suppressing a **genuine** ride, so
"leave the stale fix in place, it damps false starts" is now known to cost real departures as well.
The trade-off is two-sided, not one-sided. T048 therefore ships ahead of L-079 rather than behind
it — but it inherits L-079's risk in full, and its acceptance test must be *both* runs: the
2026-09-02 shopping run (expect zero trips) and this ride (expect one trip, starting within a
minute of 17:19). Fixing the veto without replacing the single-sample fit trades a missed ride for
a false one, and only the pair of runs can show which way it went.

**Fixed 2026-09-03, same day.** All three landed together, as §7 said they had to: one predicate
(`LocationData.speedIsTrustworthyAt`) for L-088's accuracy arm and L-089's age arm, and one
`GpsSpeedEstimator` applied at *ingestion* — before `_lastLocation` and before the pre-trip buffer —
for L-087's derived speed, so the confidence and the riding-tail cut cannot disagree about how fast
the rider is going. The accuracy threshold became its own constant (`speedTrustMaxAccuracyMeters`)
rather than the `rpAcc` §7 proposed borrowing: same 50 m today, different question, free to move
apart when a run says so. Two new log fields make the next pair of runs judgeable on the arithmetic
instead of the outcome — `fix.dsp` (a speed was derived here) and `start.vt` (the fix was allowed to
vote, so `c` is weighted rather than motion-only).

**L-088's cause is untouched**, though the reframed row above narrows what that cause can be: the
morning commute proves the receiver works, so what survives this task is not "why does the GNSS
never engage" but why `speed` is never populated on Android — `Location.hasSpeed()`, and the
accuracy actually requested in `normal` mode (`adaptive_location_settings.dart`). T048 only stops
such a fix from casting the deciding vote.

**L-090 — a fixed gap bound could never fire on Android, and the first build of T048 shipped one.**
Found the same evening by replaying the shipped estimator over the two Pixel logs rather than by
reading it: `derivedSpeedMaxGap` was a constant 30 s, against an `AppConstants.locationUpdateNormal`
of exactly 30 s. `intervalDuration` is a request the OS serves with jitter, so every Android gap
lands just above it — 30.7 and 30.8 s in these files — and the estimator derived a speed **0 times
across both rides**. Fourteen pairs of the morning ride, accurate to 14–43 m and a median 11 m from
the Strava track, were refused for **0.7 seconds**. The other modes are worse: 40, 60 and 90 s are
all above a 30 s bound. §3.1 of T048 was therefore, as shipped, an **iOS-only fix by accident** —
iOS ignores `intervalDuration` and delivers on the distance filter, 6 to 15 s apart, which is why
the same replay derives 7 speeds in the iPhone's three lost minutes and 97 during its trip. The
unit test pinning `maxGap + 1` passed throughout: it encoded the bound faithfully, and the bound was
the defect. Fixed by scaling it from the mode's own interval
(`PowerModeConfig.derivedSpeedMaxGap` = `locationUpdateInterval × derivedSpeedMaxGapFactor`, 1.5),
which is what makes it a bound rather than a coincidence; the header carries `k.dspFac` and the
effective value is `pwr.ui × k.dspFac`. Re-replayed after the fix: the Pixel morning ride derives
**14 speeds, 14 of 14 in the cycling band**, the evening ride still derives essentially nothing
(1 — the accuracy arm keeps the cell ladder out, as intended), and the iPhone is unchanged at 7 and
97. Tests 701 → 702.

**What the replay settles in advance, and what it cannot.** Replaying the whole start decision —
motion score recomputed from each `start` line's `mag`/`gyr`, threshold 0.7, one detection per
second, three inside five — over the Pixel's morning commute:

| | departure |
|---|---|
| before T048 (every present fix votes) | **none**, 0 of 1 302 evaluations reach 0.7 |
| T048 as first shipped (fixed 30 s bound) | 08:31:48, 68 crossings — the derived speed contributing nothing |
| T048 with the scaled bound | **08:31:05**, 95 crossings |

So T048 turns "never detected" into "detected", which is the point, and the corrected bound buys 43
seconds and 27 more crossings on this ride — a smaller gain than the headline, because the freshness
arm alone already carries Android. It matters more than 43 seconds suggests: without a derived
speed no buffered Android fix ever reaches `cycMin`, so the riding-tail cut has nothing to find and
the back-date stays at 0 on that platform for ever.

**The 4-minute lateness is L-079's, not T048's.** Mean `mag` over the commute is 10.49 m/s² against
a cycling band centred on 15 (`cyclingAccelerationMin`/`Max` = 10/20), giving `accelScore` ≈ 0.10: a
phone in a pocket on a bike lives near 1 g, and the band was calibrated for something else. The
threshold is crossed only on outlying samples. And the replay confirms the phantom survives — the
walk after arrival still fires at **08:52:52** — which is the same finding from the other side and
exactly what §6 keeps for L-079.

**Nothing here is closed until the two runs of T048 §5.** The risk §7 inherited from L-079 is
unchanged: every one of the three fixes moves evaluations onto the motion-only path, and the unit
tests can only pin the arithmetic (a walk carrying an untrusted fix still does not start a trip).
Whether a pocket on a bus produces three seconds of cycling-shaped motion is a question for the
2026-09-02 shopping run repeated, not for a test.

---

## 8. Field findings — 2026-09-03 evening, a meal cooked at home (build 1.0.0+10)

**Source**: two verbose audit logs exported the same evening, both phones lying in the kitchen,
19:38→21:27 CEST, 109 minutes — Pixel 6a / Android 17 (`autoride-audit-20260903-2125.ndjson.gz`,
104 796 lines) and iPhone 14,3 / iOS 26.6.1 (`autoride-audit-20260903-2127.ndjson.gz`,
93 556 lines). Both on **1.0.0+10**, i.e. after T044/T045/T047 and after T048's shipped fixes —
so unlike §7 this is a post-remediation run and the flood it still shows (L-096) is a *new*
finding, not L-085 unremediated.

The rider cooked a meal and did nothing else. The only correct outcome is zero trips on each
phone. The Pixel started **4** and persisted **2** as cycling rides; the iPhone started **6** and
discarded all six. This is the mirror image of §7 — there, a real ride that could not start; here,
a kitchen that did — and the two share a cause, in that every fix §7 made moves evaluations onto
the motion-only path that §8 shows firing on gestures. → **T049**

### High

| ID | Dim | Where | Finding | Status | Evidence |
|---|---|---|---|---|---|
| L-093 | pipeline | `trip_start_detector.dart:97` / `trip_start_state.dart:46` | The detection window **slides on every hit**, so `consecutiveDetections` counts neither consecutive detections nor detections within a fixed window | **Fixed** (T049) — pending the device runs | `lastDetectionTime = now` is reassigned on each positive detection and `isWithinDetectionWindow` compares `.inSeconds <= 5` (truncating, so the real bound is 5.99 s). The streak therefore survives any number of near-zero samples provided a spike lands within 6 s of the previous one — up to 18 s of wall clock for a 3-detection threshold documented at `trip_start_detector.dart:28` as "seconds of sustained cycling". **All ten false starts across both phones are this signature**, with no other cause present. Pixel trip 3 is the clearest: `c=0.834 n=2` at 21:33:22, then 0.203 / 0 / 0 / 0.273 / 0.156 across five consecutive seconds with `n` **unchanged at 2**, then `c=0.803 n=3 go` at 21:33:27 — 5.35 s later. iPhone trip 4: a 4.68 s gap. Intervals between the streaks' own positive detections, all ten starts: **1.03–5.35 s**, mean 2.1 s; not one start has three detections in three consecutive seconds. Three firm gestures in twelve seconds of cooking clear it. → **T049 §3.1** |
| L-094 | pipeline | `trip_recorder_service.dart:706` + `:722` | GPS drift becomes recorded distance: the accuracy filter (50 m) and the route-point distance threshold (15 m) are independent, and one is three times the other in the wrong direction | **Fixed** (T049) — pending the device runs | A fix whose own uncertainty is 19–35 m clears a 15 m displacement gate on noise alone, and nothing compares the displacement to the confidence in it. Pixel trip 2 is **182.99 m over 930 s from 9 points that all sit inside a ~40 m square** around the house (47.22965–47.22988, −1.61437 −1.61387): `rp keep d=18.2 ac=33.5`, `d=62.8 ac=28.7`, `d=117.6 ac=35.1`, `d=182.9 ac=19.3`. Trip 3 is 68.47 m from 4 points on the same square. This is what separates the two phones on this run — the iPhone made the same false starts but received no fix at all during them, so the L-074 watchdog discarded each for having nothing in it. **The iPhone passes by accident, and the Pixel's two rides are in the database.** → **T049 §3.2** |

### Medium

| ID | Dim | Where | Finding | Status | Evidence |
|---|---|---|---|---|---|
| L-095 | pipeline · gates | `trip.dart:172` `isRideWorthKeeping` | The last line of defence tests duration and point count, and never asks whether the ride went anywhere | **Fixed** (T049) — pending the device runs | `duration >= 60 && routePointCount >= 2`, nothing else — no speed arm, no net-displacement arm, though `cyclingSpeedMinKmh` (8) exists. Pixel trip 2 clears it at 930 s / 9 points with **avg 0.708 m/s = 2.5 km/h**; trip 3 at 617 s / 4 points with **0.4 m/s = 1.4 km/h**. Both are written as `act: "cycling"`. A 183 m trip whose endpoints are 20 m apart is kept because it lasted a quarter of an hour. On this run it was the only defence that could still have fired after L-093 and L-094; it did not. Note the asymmetry with the cooldown, which *did* work — two `cool {a:"arm", why:"falseStart"}` on the iPhone's 31–32 s trips — because it is armed by the duration floor and so never sees a 930 s false trip. → **T049 §3.3** |
| L-097 | pipeline · arch | coordinator `_finalizeAndStopTrip` / recorder `stopRecording` | One ride ended **twice**: the stop path is re-entrant for as long as the recorder is finalizing | **Fixed** (T049) — pending the device runs | Pixel trip 4, 21:31:03 — outside the window §8's first export covers, and read from the 22:24 export of the same session. Three `stop d:"pauseTrip"` lines 17 ms apart, then **two** `stop d:"stopTrip"` at `.265` and `.281`, each of which ran the whole teardown: two identical `trip {a:"discard", id:4, dur:124, n:1}` lines, two `Discarding trip 4` logs, and then `err {tag:"TripRecorderService", m:"Failed to delete discarded trip 4", ex:"TripRepositoryException: Trip not found: 4"}` — the second pass deleting a row the first had already deleted. The cause is L-096's other half: the paused branch runs `analyzeForTripStop` on **every motion sample**, the state machine stays `paused` until the recorder has finished, and `stopRecording`'s only guard is `_activeTrip == null` — cleared at the *end* of `_stopRecording`, after the final flush, the audit line and the delete. This is **L-080 exactly, on the other end of the ride**, and T049 §3.4 did not touch it: throttling the audit line leaves the evaluation at 50 Hz. Benign on this trip (the row was already gone and the exception is caught) but not in general — on a *kept* ride the second pass writes `updateTrip` twice, emits a second `trip stop`, and calls `TripStateMachine.stopTrip` again, i.e. a second "trip recorded" notification. → **T049 §3.5** |
| L-096 | audit | `trip_detection_coordinator.dart:1119` | The `stop` throttle exempts every decision that is not `continueTrip`, so a **paused** trip re-emits `pauseTrip` at the sample rate | **Fixed** (T049) — pending the device runs | **32.3 `stop` lines per second** against `evalMs` 1000: Pixel 88 208 lines (83 % of the file), iPhone 77 401 (83 %), every one of them `pauseTrip`. Decision counts — Pixel 1 693 `continueTrip` / 88 208 `pauseTrip` / 1 `stopTrip`; iPhone 881 / 77 401 / 4. The docstring's reasoning ("a decision other than `continue` is what the reader is looking for") holds for an *active* trip, where a non-continue decision is a transition; once the trip is paused the repeated decision is `pauseTrip`, never `continueTrip`, and the exemption lets every motion sample through for the length of the pause. **L-085 closed this class for the active case and left the paused one** — same defect, same file, one build later. Fix is to key the exemption on the previous decision rather than a hardcoded one. → **T049 §3.4** |

### Confirmed, not new

**L-088 at rest.** `vt: false` on **100 %** of evaluations on both phones; every fix carries
`sp: 0` (29/29 Pixel), and `dsp` is derived 5 times in 109 minutes because the fixes are 30–120 s
apart. So `c` was **motion-only on every single evaluation of this run**, the `wSpd` weight (0.4)
was inert throughout, and a 0.7 threshold was crossed by wrist movement — `mag` 12.8–16.2 m/s²,
`gyr` 1.4–2.0 rad/s, against a standing baseline of 9.82 / 0.005. No `pwr` event appears in either
log, so `pwr.ui` could not be checked against the fix cadence and the `dsp` scarcity is stated as
spacing, **not** as L-090 regressing.

This is the tension T049 §5 has to resolve and the reason it cannot be judged apart from T048:
T048's remedy moves *more* evaluations onto the motion-only path, and §8 is that path producing
false starts. Tightening the streak (L-093) is what buys the room T048 spent.

### The blue indicator, quantified

The rider's report — *« heure très souvent bleue »* — is L-093's cost, not a gate defect. The
iPhone held the GPS gate open **42.8 of 109 minutes (39 %)**, and the `why` on each close says
where it went: five `inactivityTimeout` closes totalling 3.8 min — the gate working exactly as
designed — and **five `session` closes totalling 39.0 min**, each one a false trip holding the
gate open from its start to its discard, 5.5 to 12.8 minutes at a time. A trip legitimately holds
the gate; the finding is that the gate was told a ride was in progress. Fixing L-093 removes 91 %
of the open time on this run without touching the gate.

**Battery is not measurable from this run and must not be quoted**: iPhone 55 % → 50 % over the
period is one 5 % step of iOS's own reporting resolution, on a verbose log. T041 item 4 is
unaffected.

### What this run does *not* find

`fgs {a:"start"}` on both (`plat: android` / `plat: ios`), `perm {k:"background"}` with
`alw: true, acc: precise` on both, **no `err` line in either file**, heartbeats unbroken, and
T046's keepAlive cycle visible working across both gate closes of the idle period
(`gate close inactivityTimeout` → `ios keepAlive on:true` → `ios coarse` → `gate open motion` →
`keepAlive on:false`). Nothing here is a permissions, foreground-service or process-survival
failure. The Pixel's trip 1, which has no `trip stop`/`discard` line, was **not** lost:
`TripRecoveryService` finalised it on the next launch (`Deleted interrupted trip 1: 0 point(s),
0s — below the minimum`). Recovery worked; the gap is that a recovery deletion writes a `log`
line and no `trip` event, so a reader counting trips in a log misses it — noted, unassigned.

### Remediation (2026-09-03, T049) — what shipped, and what it cannot settle

Four fixes, on the one build that also carries T048 (decision paragraph in §6). Tests 772.

1. **The streak is now literally consecutive (L-093).** `TripStartDetector` breaks the streak on
   the first evaluation interval that has gone by without a positive detection, instead of on the
   window expiring: a positive sample is required in *every* second of it, and sub-threshold
   samples inside the current second still only refresh the confidence, because at 50 Hz an
   instantaneous single-sample fit dips below 0.7 constantly. `tripStartDetectionWindowSeconds`
   keeps one job — refusing to resume a streak across a gap in which *nothing was evaluated*
   (a suspended process, a stalled sensor stream) — and its comparison is now on `Duration`s, so
   a 5 s window no longer means 5.99 s. Pixel trip 3 is replayed as a test and no longer starts a
   trip; three consecutive seconds of cycling still do.

   *The option not taken.* §3.1's fixed-window alternative (stamp the window on the first
   detection, never move it) tolerates one dropped sample mid-pedal-stroke; the strict rule does
   not, and that is the risk this fix carries into run 2. The discriminant chosen is continuity,
   because §7's real ride shows sustained confidence and §8's false starts show isolated spikes.

2. **A displacement must beat its own accuracy (L-094).** A fix further than `rpDist` from the
   last kept point but not further than its own `ac` × `rpRatio` (1.0) is dropped as `drift`, a
   reason of its own beside `dist` — a stationary rider and a coarse one are different failures
   and the next log has to tell them apart. Neither `minRoutePointDistanceMeters` nor
   `maxLocationAccuracyMeters` moved.

3. **A ride is kept only if it went somewhere (L-095).** `Trip.discardReason` replaces the
   boolean and names the arm that fired — `dur` / `pts` / `still` — which the `trip {a:"discard"}`
   line now carries alongside `net`, the straight-line distance from the first kept point to the
   last. The third arm is an **OR**: `net >= minTripNet` (100 m, twice the worst accepted fix
   accuracy) **or** `avg >= minTripKmh` (4 km/h, half of `cyclingSpeedMin`). It has to be an OR —
   a loop ride comes home with a net displacement of zero, and a ride recorded through a long
   stop averages low. Total distance is deliberately not consulted: drift accumulates into it,
   which is how the 183 m was reached.

4. **The `stop` throttle keys on the previous decision (L-096).** Not on `continueTrip`. A
   repeated `pauseTrip` is now one line per evaluation interval; a decision the reader has not
   seen is still never dropped. `_emitResumeEval` was checked and does **not** have the hole: its
   repeated decision is `shouldResume: false`, which its throttle already keys on.

5. **One decision, one ending (L-097).** Added after the fact, from a log exported an hour later
   on the same session. `_finalizeAndStopTrip` claims the ending synchronously before its first
   `await`, the way `_startInFlight` claims a departure, and `stopRecording` does the same with a
   `_stopInFlight` flag — because `_activeTrip` cannot answer the question: it is cleared at the
   *end* of the teardown, so every caller arriving during the final write passed the null check.
   Both claims are needed: the coordinator's keeps the ending a single decision (one detector
   reset, one session restart), the recorder's covers the Stop button and the notification action,
   which do not go through the coordinator at all. `startListening` clears both, so a claim cannot
   outlive its session.

**What the tests cannot settle.** The same limit as §7, inverted. The unit tests pin the
arithmetic — a broken streak does not start a trip, drift does not become distance, a 22 m
"ride" is discarded as `still` — but whether three *consecutive* seconds of cycling-shaped motion
are produced by a pocket on a bike is a device question, and it is exactly the question run 2
asks. Run 1 answers the kitchen; neither run is evidence without the other.

### The 2026-09-03 22:24 export — the same session, read again on 1.0.0+11

Two logs exported at 22:24 (Pixel, 125 682 lines) and 22:27 (iPhone, 108 576 lines), both spanning
**19:38→22:27** — so they re-contain the kitchen run above and extend it. The T049 build launched
at **22:14:10** / **22:14:18** (identified by `k.minTripNet` and `k.rpRatio` appearing in the
launch header's thresholds), which leaves **10.4 min** and **13.1 min** on the fixed build.

| | Pixel 6a | iPhone 14,3 |
|---|---|---|
| Slice on 1.0.0+11 | 10.4 min | 13.1 min |
| Trips started | **0** | **0** |
| `start` evaluations | 612 | 783 |
| `c` max | 0.718 | 0.332 |
| Crossings ≥ `k.conf` | 1 | 0 |
| Streak `n` reached | **1** (611 lines at 0) | 0 |

The Pixel crossed the threshold once, entered `detecting`, and the streak died on the next second:
`n` never leaves 1. That is L-093 working — the same isolated spike held the streak for six seconds
before. Every gate close in the slice is an `inactivityTimeout`.

**It is not run 1 of T049 §5 and must not be quoted as one.** Ten minutes with the phone in hand
during the export is not an hour of ordinary indoor activity, and the slice contains no trip at
all, so L-096's throttle has no `stop` line to be measured on (0 in the slice, against 88 208 in
the file's 1.0.0+10 portion) and L-094's `drift` reason never fired. What the slice does settle is
that the build runs, journals, and does not start a ride on gestures for as long as it was watched.

L-097 is the one *new* finding, and it comes from the 1.0.0+10 tail these exports added
(21:24→21:31), not from the fixed build.

---

## 9. Field findings — 2026-09-06 evening, a real ride home (build 1.0.0+12)

**Source**: one verbose audit log, `autoride-audit-20260906-2345.ndjson.gz`, iPhone 14,3 /
iOS 26.6.1, **1.0.0+12** — i.e. after T048 and after all five T049 fixes. 202 764 lines spanning
**2026-09-06 00:03 → 23:45 CEST**. The rider cycled home from an evening out; the only correct
outcome is one trip covering the whole ride.

One trip was started, and it is **9 min 50 s and ≈ 2.9 km short at the front**.

| | |
|---|---|
| Real departure | ~23:20:50 (first fixes in motion, `dsp` 4.5 m/s at 23:20:56) |
| `trip {a:"start", id:13}` | **23:30:38**, `conf` 0.721 |
| `bdate` reached back to | 23:29:12 — 86 s, 595 m, 13 fixes |
| Distance ridden before the start | **3 459 m** (summed between fixes), of which 595 m recovered |
| `start` evaluations in between | **751** |
| Streak `n` distribution | 0 × 501, 1 × 222, 2 × 27, **3 × 1** |

This is §7's failure again — a real ride that could not start — on the build that was supposed to
have fixed §7. The three findings below are one causal chain: an unusable score (L-079), an
unnecessary veto on top of it (L-098), and a safety net too short to absorb the delay (L-099).
→ **T050**

### High

| ID | Dim | Where | Finding | Status | Evidence |
|---|---|---|---|---|---|
| L-079 | pipeline | `trip_start_detector.dart` `_getMotionScore` | **Confirmed on a ride, and quantified.** The motion score is one 20 ms sample, so which side of the threshold an evaluation interval lands on is decided by a coin toss | **Fixed** (T050) — pending the device run | Open since 2026-09-02 as "walking scores as cycling"; the ride shows the other half of the same defect. Of the 751 evaluations while the rider was demonstrably cycling, **250 cleared `k.conf` and 501 did not** (mean `c` 0.489), and the unbiased estimate is worse still: the `start` lines are emitted preferentially on streak changes, while the 1 Hz `sens` series over the same window puts only **6.5 %** of sampled instants above 0.7. The streak distribution is the geometric law that follows — 501/222/27/**1** — and L-093's "three consecutive intervals" turns a low per-sample probability into a **590 s** wait. The instantaneous bands are the reason: `cyclingAccelerationMin/Max` = [10, 20] with a peak at 15 scores a *level*, and on a bike \|a\| swings 4→24 m/s² sample to sample while the mean barely leaves gravity (9.81 still, **10.2 pedalling**). What separates the two is the **spread**, and spread is a property of a window. Measured per phase from `sens`, std(\|a\|) / mean\|gyro\|: **phone still 0.56 / 0.16; carried, walking 1.86 / 0.65; the missed ride 3.90 / 1.32; the ride once started 3.39 / 1.08.** → **T050 §3.1** |

### Medium

| ID | Dim | Where | Finding | Status | Evidence |
|---|---|---|---|---|---|
| L-098 | pipeline · platform | `location_data.dart:64` `speedIsTrustworthyAt` | A fix carrying **no speed measurement** is trusted as a fix measuring 0 km/h, and vetoes the departure | **Fixed** (T050) — pending the device run | T048's predicate tests accuracy and age, never `hasReportedSpeed` — which exists, two getters above it, and is consulted only by `GpsSpeedEstimator`. Where the estimator can derive a speed the substitution hides the hole; where it cannot, what reaches the detector is a **fresh, accurate** fix reading exactly 0, `vt: true`, `speedScore` 0, and a confidence capped at `k.wMot` = 0.60 under a 0.7 threshold. **155 of the 751 evaluations** (21 %) are in that state, at 20 km/h, and 16 of them would have cleared the threshold motion-only. This is L-088's Android finding arriving on iOS one derivation short, and L-087's arithmetic surviving its own fix. Secondary to L-079 in magnitude — the ride would still not have started on the other 596 — which is why it is Medium. → **T050 §3.2** |
| L-099 | pipeline | `app_constants.dart:70` `preTripLocationBufferDuration` | The back-date window is sized on the *intended* confirmation delay, so a late detection cannot be repaired even in principle | **Fixed** (T050) — pending the device run | 90 s, justified in the constant's own comment by `detectionTimeoutSeconds` (30 s) plus the streak plus the recorder's first fix. L-076 built the buffer to absorb "10-40 s and 50-200 m"; this ride needed 590 s and 2 900 m. `bdate` fired correctly and reached back **86 s / 595 m / 13 fixes** — the rest had aged out before the departure was confirmed. Bound raised to **10 min / 256 points**, which is safe because the buffer is cleared on every `gate close` (30 s stationary), so its span is always one continuous stretch of movement and `ridingTailOf` still cuts the walk off the front. Note this is a *net* rather than a fix: with L-079 repaired it should never be reached. → **T050 §3.3** |

### Confirmed, not new

- **L-093 is working, and is not the cause.** The streak dies on the first sub-threshold interval
  exactly as designed; the 501 zeros are what it is being fed, not what it does. Reading this run
  as "the streak rule is too tight" is the trap ledger §6 set up in advance — the discriminator it
  named is `n` reaching 2 and dying (L-093's cost) versus never reaching 1 (the confidence), and
  here `n` reaches 2 twenty-seven times out of 751. That is the confidence.
- **L-011** (`CyclingPatternDetector` unwired) is untouched. T050 gives the *start* path a windowed
  fit; it does not add the frequency layer, and the dead three-layer detector stays dead.
- **T048's derived speed works when its preconditions hold** — `dsp` is present on roughly half the
  ride's fixes, 3.2–15.5 m/s, all in the cycling band. L-098 is about the other half.

### Remediation (2026-09-06, T050) — what shipped

1. **The fit is windowed (L-079).** `TripStartDetector` scores the standard deviation of \|a\| and
   the mean \|gyro\| over the last `detectionEvaluationInterval`, on ramps
   `cyclingAccelStd{Min,Ideal,Max}` = 2.0 / 3.0 / 12.0 and `cyclingGyroMean{Min,Ideal,Max}` =
   0.4 / 0.9 / 3.0, half each, and 0 while the window holds fewer than
   `tripStartMotionWindowMinSamples` (5). The ramp is **asymmetric** where the old bands were
   triangular: there is no "too much vibration for a bicycle" short of something that is not one,
   so a rough road must not score below a smooth one. On the measured figures a ride scores 1.0 on
   both arms, a walk 0 on the acceleration arm and ~0.5 on the gyroscope arm — 0.25 total, well
   under `k.conf`, which is what keeps T049's answer to the kitchen intact. The window is a
   `StationaryWindow` built over the evaluation interval rather than a second implementation of a
   standard deviation; the class now takes its bounds as constructor parameters.
2. **A fix with no speed is no fix (L-098).** `speedIsTrustworthyAt` gains its third arm,
   `hasReportedSpeed`. The predicate now answers one question — may this fix's speed vote — with
   the three reasons it might not: absent, too coarse, too old.
3. **The back-date window covers the worst case (L-099).** 90 s → 10 min, 64 → 256 points.

**Numbers the thresholds are provisional against.** They are read off a **1 Hz** `sens` series,
and the fit runs on the 20–50 Hz stream where the within-second spread is at least as large. The
device run is what settles them, and it is the same pair T049 §5 already asks for — an ordinary
indoor hour (pass: zero trips) and a real ride (pass: one trip within a minute of the departure,
route matching a parallel Strava recording). **Run 2's pass criterion is now the whole point**:
this ride would have failed it by ten minutes, and the log to read it on is `start`'s new
`asd`/`gav`/`wn`.

**Schema 3.** `start.c` keeps its name, range and weights, and changes what its motion half *is*.
Reconstructing it from `mag`/`gyr` — the recipe every earlier reading of these logs used — now
silently reproduces the old arithmetic, so the version is bumped and the skill's procedure branches
on it.

---

## 10. Field findings — 2026-09-07 midday, a drive to the shops (build 1.0.0+13)

**Source**: one verbose audit log, `autoride-audit-20260907-1337.ndjson.gz`, iPhone 14,3 /
iOS 26.6.1, **1.0.0+13** — the first build carrying T050. 200 491 lines; the T050 process launches
at **11:12:48**, so the last 2 h 25 of the file are the ones that count. The rider drove to the
shops. The only correct outcome is no trip at all.

**T050 works, and the run says so twice.**

| | |
|---|---|
| Phone at rest, 11:12→12:45 (93 min) | 4 370 evaluations, `asd` median **0.01**, **0 false starts**, streak max 2, 3 `idle→detecting` |
| Departure | `gate open motion` 12:45:41, `trip start` **12:45:58**, `conf` 0.764 |
| Back-date | none needed — `pre: 0`, no `bdate` |

Three seconds from a phone reading `asd` 0.1 to a confirmed departure, and not one false start in
an hour and a half of lying still. §9's defect is closed.

**And the trip is a car.** `trip {a:"stop", id:14}`: 3 137 m, 1 629 s, `pau` 336, `avg` **6.9 km/h**,
`max` 39.3, `n` 74, `net` 16 m, written as `act: "cycling"`. → **T051**

### High

| ID | Dim | Where | Finding | Status | Evidence |
|---|---|---|---|---|---|
| L-100 | pipeline | `trip_start_detector.dart` / nothing at all | **A car and a bicycle are indistinguishable to the motion fit, and nothing else was asking.** No accelerometer threshold can refuse one without refusing the other | **Fixed** (T051) — pending the device run | Replaying the T050 score over the `win` statistics of the drive and of the 2026-09-06 ride: mean motion **0.298 vs 0.331**, windows above `k.conf` **22.6 % vs 23.0 %**, and the underlying percentiles match to two digits (std\|a\| p50 0.81 / 0.81, p75 2.15 / 2.33; mean\|gyro\| p50 0.27 / 0.51). The one axis that *does* separate them was measured and ignored: the drive produced **37 provider-measured speeds, max 39.3 km/h, with an 11-fix run above 30**, against the ride's **11 measured, max 31.6, longest run 1**. The GPS said "car" from **+243 s** — 57.0, 54.5, 51.4, 55.0, 49.3 km/h — and nothing in the app reads a speed after the start decision: `cyclingSpeedMax` (40) only feeds `speedScore` during *start* evaluation, and `maxCyclingSpeedKmh` (60) only rejects route points, which a 57 km/h peak passes under. Neither could have refused the departure anyway: at 12:45:58 the car was stationary. → **T051 §3.1** |

### Medium

| ID | Dim | Where | Finding | Status | Evidence |
|---|---|---|---|---|---|
| L-101 | pipeline · method | `app_constants.dart` `cyclingAccelStd*` / `cyclingGyroMean*` | T050's ramps were calibrated on a series of *instants*, which overstates the within-second spread by roughly 2x | **Assessed, values unchanged** (T051) | §9 read std(\|a\|) off the 1 Hz `sens` series — one instantaneous sample a second — and treated 3.4-3.9 as "the spread of a riding window". The true 50 Hz figure, from `win.sd` on the same ride, is a **median of 0.81 and a p90 of 5.34**; a phone lying still reads a median 0.01 and a p99 0.34, not the 0.56 the proxy suggested. So the published justification was wrong even though the numbers happened to land well. **Re-derived on the true scale, the shipped values are the best of the candidates**: replaying five ramps over 93 minutes of a phone at rest and over a real ride gives 0 false starts / 23.0 % ride coverage at **2.0-3.0 / 0.4-0.9**, against 2 false starts / 36.0 % at 1.2-2.0 / 0.3-0.7 and 3 / 42.5 % at 0.8-1.5 / 0.25-0.6. Loosening buys coverage a ride does not need — one three-second streak starts it, and 12:45:58 took three seconds — and pays in the currency §8 was opened over. **Correction recorded rather than a change made**, because the reasoning in §9 would otherwise be re-used on the next log. |

### Confirmed, not new

- **L-098 works, and cost nothing here.** `vt` is absent throughout the departure window (`sp: 0`),
  so the score was motion-only exactly as designed. Note what that means for §9's trade-off: the
  speed veto it removed would, at 12:45:58, have had nothing to veto with — the car had not moved.
- **L-099 was not exercised.** `pre: 0` and no `bdate`: with a detector that fires on time there is
  nothing to back-date, which is what §9 predicted for its own fix ("a net, not a fix").
- **L-011** untouched, again.

### Remediation (2026-09-07, T051) — what shipped

1. **A vehicle veto, on measured speed only (L-100).** `VehicleSpeedWatch` accumulates the speeds
   of a recording and answers two questions with one statistic: a **live** arm — four of the last
   six pieces of evidence at or above `vehicleSpeedKmh` (35), spanning at least
   `vehicleSustainSeconds` (5 s) — which ends the ride, and an **end-of-ride** arm — four fast
   fixes and at least a quarter of the evidence — which catches a drive whose bursts arrived too
   far apart. `Trip.discardReason` gains a fourth arm, `vehicle`, between `pts` and `still`.

   On the drive the live arm fires at **+339 s**, on the fourth of 38.0 / 38.0 / 37.9 / 39.3 —
   five and a half minutes into a twenty-seven minute recording. On the 2026-09-06 ride it never
   fires, and the end-of-ride arm answers false.

   **Only provider-measured speeds are evidence**, and this is the load-bearing decision: every
   reading above 40 km/h during the *bicycle* ride is a `dsp` derived from a fix accurate to
   23-38 m — 55.7, 54.6, 52.4 km/h on a night ride that averaged 16.8. A watch fed those would
   discard real rides on GPS noise, which is worse than recording a drive. The recorder subscribes
   to `locationStreamProvider` directly, so what it sees *is* the provider's own number;
   `GpsSpeedEstimator` lives in the coordinator's ingestion path and never touches it. **If that
   ever changes, this rule silently starts eating inferences.**

2. **A longer cooldown after a vehicle discard.** `vehicleCooldownPeriodSeconds` (300) against the
   false start's 30. A car's motion *is* a bicycle's, so the detector starts again within seconds
   of the veto and would keep doing so for the length of the drive — a string of discarded trips,
   each with its own "trip started" notification. `TripStartState` carries the armed period so one
   cooldown mechanism serves both, and the coordinator asks the recorder for the reason rather than
   re-deriving it: `vehicle` and `still` leave no trace in a `Trip`'s own fields.

3. **The calibration correction (L-101)**, in the constants' own comment, with the replay table
   that justifies leaving the values alone.

**What this costs, stated plainly.** A cyclist holding 35 km/h across four measured fixes spanning
five seconds loses the ride. That is a fast descent or a paceline, and it is a real cost —
`vehicleSpeedKmh` is the knob, `veh` in the log is what says it fired, and `vfx`/`vmf` now ride on
**every** ending so a ride that was nearly refused is visible before the threshold is next moved.
There is no threshold on this axis that separates a town car from a fast cyclist; 35 sits between
*this* drive and *this* ride, and one of each is what the evidence amounts to.

**Not settled.** Whether a real ride ever trips the veto — no ride on 1.0.0+13 exists yet. That is
now the second thing run 2 of T048 §5 / T049 §5 has to show, alongside the departure timing:
**one trip, and no `veh` line in it.**

---

## 11. Field findings — 2026-09-09, two commutes and a working day (build 1.0.0+14)

**Source**: two verbose audit logs, `autoride-audit-20260909-0928.ndjson.gz` and
`autoride-audit-20260909-1802.ndjson.gz`, iPhone 14,3 / iOS 26.6.1, **1.0.0+14** — the first build
carrying T051. The second covers 09-08 12:46 → 09-09 16:02 UTC and contains everything the first
does; all times below are **local (CEST, `hdr.tz` +02:00)**. The rider commuted by bicycle in the
morning and in the evening and spent the day between them at a desk.

**This is the run §10 asked for**, and it answers its "Not settled" question in the negative:
*"Whether a real ride ever trips the veto — no ride on 1.0.0+13 exists yet. **One trip, and no
`veh` line in it.**"* There is a `veh` line in it, and it is in the morning commute.

**What works, and it is most of the build.** T050's departure timing holds on both commutes —
four seconds from the first shaken second to `trip start` on the evening ride, three streak
evaluations, no `dto`. T048's back-dating fired three times. The evening commute is clean end to
end: one trip, 8 803 m, 26.8 min moving, `avg` 19.7, `max` 28.1, 159 points, one pause, an
automatic stop on `maxPause`, `vfx: 0 / vmf: 38`. The GPS-loss watchdog fired once, correctly, on
a recording that never got a fix. Pauses on the morning commute (11 s, 12 s, 88 s) are traffic
lights and read as such.

| | morning | evening |
|---|---|---|
| recorded | **two trips** — 30 (1 561 m, discarded `vehicle`) then 31 (6 238 m) | one trip — 44 (8 803 m) |
| what it was | one commute, 7.8 km | one commute, 8.8 km |
| moving avg / max | 12.7 / 39.1 then 17.2 / 39.9 | 19.7 / 28.1 |

### High

| ID | Dim | Where | Finding | Status | Evidence |
|---|---|---|---|---|---|
| L-102 | pipeline | `vehicle_speed_watch.dart` / `app_constants.dart` `vehicleSpeedKmh` | **The vehicle veto discarded a real bicycle commute.** A fast descent and a town car are the same measurement on the axis the live arm reads, and no value of `vehicleSpeedKmh` × `vehicleSustainSeconds` separates the two the evidence now holds | **Fixed** (T052) — pending the device run | `veh {a:"fire", spk:39.096, lim:35, n:4, m:11}` at 08:40:03, then `trip {a:"discard", why:"vehicle", id:30}` — **1 561 m and 7 min 21 s of a real commute deleted**. The speeds are not inferences: 35.6 / 37.6 / 39.1 / 39.1 / 39.5 / 39.9 / 34.5 km/h, `sp > 0` throughout, `ac` 4.3–14 m. Six measured fixes at or above 35 spanning **10 s**. Against §10's drive, on the same statistic: burst 1 **5 fixes / 8 s / max 39.3 / `ac` 3.5–14**, burst 2 **5 fixes / 8 s / max 37.7 / `ac` 3.5–4.7**. The car never exceeded 39.3 and the cyclist reached 39.9 — **the peak is worthless and the sustain is worthless**. The 2026-09-06 ride reached 38.4 measured and escaped only on `vehMin` (2 fast fixes, not 4). What *does* separate them is the **share of measured fixes that are fast**, over the whole recording: **0 % (n=38, evening), 4.7 % (n=43, 09-06), 14.3 % (n=42, the morning commute recombined)** against the drive's **27.0 % (n=37)** — with `vehShare` 0.25 already sitting between them. The morning ride only reads 30 % as `vfx 4 / vmf 11` because the live arm truncated it before the slow part could be counted: **the live arm destroys the evidence the end-of-ride arm needs.** → **T052 §3.1** |
| L-103 | pipeline | `trip.dart` `discardReason` / `app_constants.dart` `minTripAvgSpeedKmh` | **Walking starts trips, and the discard rule's speed arm lets two of them through as cycling rides.** The `net` OR `avg` arm has no distance proof on the `avg` side, so a short walk that comes back near its start is kept | **Fixed** (T052) — pending the device run | **13 false starts** between 07:36 and 16:43 on top of the two commutes, every one of them with `spk 0` and `vt` absent — the gate has only just opened, no fix has arrived, so `c` is motion-only and motion does not separate walking from cycling any better than it separates driving (L-100). `asd` 2.4–7.2 and `gav` 1.4–3.8 on the false starts, against `gav` 0.77–1.84 on the morning commute: **the gyro is *higher* on foot.** Eleven were caught by `still` / `dur` / `pts`; **two were persisted as cycling trips** — trip 39 (545 m, 5 min, `avg` 6.51, **`net` 52 m**) and trip 43 (219 m, 3.3 min, `avg` 4.01, **`net` 45 m**), the second clearing `minTripAvgSpeedKmh` by 0.01. Both fail the `net` arm by half and are saved by `avg` alone. The arm is an OR for the loop ride that comes home (§L-095) — but a loop ride has *distance*: every genuine ride on record is ≥ 2 750 m (5 520 / 2 750 / 11 567 / 7 621 / 5 501 / 3 494 / 6 238 / 8 803) and the largest false trip of the day is **597 m**. → **T052 §3.2** |

### Medium

| ID | Dim | Where | Finding | Status | Evidence |
|---|---|---|---|---|---|
| L-104 | pipeline · method | nothing reads it | **The motion duty cycle over a whole recording separates a commute from a walk cleanly, and no arm consults it.** Not the peak, not the mean — the *fraction of the recording spent being shaken* | **Measured, not implemented** → T052 §5 | Median `win.sd` over each recording of 09-09: the three real rides read **0.86 / 1.38 / 2.28**, and **all thirteen** false trips read **0.01–0.22** — a 4× gap with nothing in it. As a duty cycle, the fraction of `win` samples with `sd ≥ 1`: rides **47.2 % / 54.8 % / 70.4 %**, false trips **3.4 %–35.1 %**, gap between 35.1 % and 47.2 %. This is *why* the phone is different on a bicycle: not that the peaks are bigger — the false trips reach `sd` p90 5.31, higher than the morning commute's 4.92 — but that a bicycle shakes it **continuously**. It is a candidate second arm and deliberately not the first one: it needs the `win` statistics plumbed into the recorder, and a ride held at a level crossing would lower it. |
| L-105 | battery | — | Thirteen false starts cost roughly **2 h 30 of GPS held open** across the working day | **Mitigated** (T052 §3.3) — ~62 min of the ~148 recovered over the corpus | Summing each false recording's own span: ~148 min of a session with the gate open and a `gpsw` armed, none of it a ride. The day's battery reads 100 % at 03:37 → 65 % at 17:38 (**3.5 %/h**), but the log ran **verbose** and wrote 219 376 lines, so this number is not a T041 item-4 measurement and must not be quoted as one. |

### Confirmed, not new

* **L-100 holds in the other direction.** Motion cannot separate walking from cycling any more than
  it separates driving from cycling. Three activities, one statistic, no threshold.
* **L-095's OR is still the right shape** — the fix in T052 §3.2 tightens the `avg` side rather than
  removing it, because the loop ride it was written for is real.
* **T051's stated cost was accurate and arrived on the second ride.** §10 wrote it down in advance:
  *"A cyclist holding 35 km/h across four measured fixes spanning five seconds loses the ride. That
  is a fast descent or a paceline, and it is a real cost."* It was a fast descent, and it was two
  days later. The `vfx`/`vmf` fields §10 added to every ending are what made this readable — they
  did their job on the first run that needed them.

### Remediation (2026-09-09, T052) — what shipped

1. **Two vehicle thresholds where there was one (L-102).** `vehicleLiveSpeedKmh` (50) feeds
   `VehicleSpeedWatch.isVehicleNow` alone; `vehicleSpeedKmh` (35) keeps the end-of-ride share arm.
   The live arm decides on a handful of fixes and deletes a ride in progress, so it may not be
   wrong cheaply — and at town speeds it *is* wrong, because a descent (39.9 km/h, 10 s) and a town
   car (39.3, 8 s) are the same measurement. At 50 neither fires; the drive is still refused, at
   the end, on its 27.0 % share, and the morning commute survives at 14.3 %.

   **50 is a guard, not a calibration**, and the constant's comment says so: no measured speed
   above 39.9 exists anywhere in the corpus, so it separates nothing that has been observed. It is
   sized above what a cyclist holds on a public road and below a car that is actually travelling,
   and it is untested until a log fires it.

2. **A distance proof on the speed branch of the discard rule (L-103).**
   `minTripLoopDistanceMeters` (1 000), ANDed onto the `avg` arm and nowhere else. That arm exists
   for the loop ride that comes home, and a loop ride has distance; a walk that ends near where it
   began has neither. Total distance is still not a general test — drift accumulates into it — but
   it is consulted only where displacement has *already* failed, which is precisely where drift is
   the hypothesis under test. Replayed over the 40 recordings of the corpus, exactly two verdicts
   change, and both are walks.

3. **A no-progress deadline (`noProgressStopTimeout`, 420 s), with two terms.** The start stays
   permissive — requiring a fix to have voted before a trip may begin reverses T048 and T050 — and
   the *recording* carries the deadline instead: no **measured** cycling speed ever seen, and less
   than `minTripNetDisplacementMeters` travelled. It ends the recording and nothing more;
   `Trip.discardReason` then answers what it would have answered at any other ending.

   **The calibration is the finding here.** "No fix has voted" is the wrong test — a genuine
   commute went 256 s before one did, another 204 s. Restricting to a measured cycling speed makes
   the *discriminant* excellent (19 of 21 false recordings never see one; all nine genuine rides
   eventually do) but not the *timing* — the slowest real ride waits **423 s**, because the iPhone
   reports `sp` 0 through the start. The displacement term is what removes the dependence on how
   generous the provider is being: at 420 s that ride had covered 271 m, and the nine genuine rides
   read 271 / 964 / 1 277 / 1 536 / 1 943 / 2 146 / 2 426 / 2 462 / 2 810 m against the false
   recordings' **0-63 m**. Over the corpus: 11 recordings cut, ~62 min of GPS recovered, both walks
   of item 2 caught a second time, no genuine ride touched.

4. **`prog` in the log**, and `k.vehLiveKmh` / `k.minTripLoop` / `k.noProg` in its header, so the
   next log can be read against the build that wrote it.

**What this costs, stated plainly.** A town drive is now recorded for its full length and refused
at the end — the `veh` line moves from +339 s to the ending, and the "trip started" notification
stands for the duration of the drive. That is the price of not deleting a real ride in the middle,
and it is the right way round.

`gpsLossStopTimeout` (600 s) and the deadline (420 s) both cover a recording that never receives a
fix, and the shorter now wins. That branch of the GPS-loss watchdog is unreachable in practice,
deliberately: 600 s of a phone left indoors is what L-105 is about. The watchdog still owns the
ride that *had* fixes and lost them, which the deadline disarms itself for.

**Not settled.** The share arm's margin is **14.3 % against 27.0 %**, on *one* drive and four
rides. A cyclist who spends more than a quarter of their measured fixes above 35 km/h — a long
descent, a paceline — still loses the ride, at the end instead of in the middle. And the deadline's
displacement margin (271 m against a 100 m line) rests on a single slow-GPS commute. Both want a
second observation before either number moves again.

Gates: `flutter analyze` clean, **806 tests** (779 → 806).

---

## 12. Field findings — 2026-09-09 evening, three sporting rides (build 1.0.0+15)

**Source**: one verbose audit log, `autoride-audit-20260910-0329.ndjson.gz`, iPhone 14,3 /
iOS 26.6.1, **1.0.0+15** — the first build carrying T052 — **and three Karoo FIT files recorded in
parallel**, which is what makes this section's verdict ground truth rather than inference. The T052
process launches at **19:38:04** local; trips 29-47 are the previous build re-exported and duplicate
§11. Times local (CEST). Clock offset against GPS time: **32 ms** median over 5 210 fixes, so the
two traces sit on one timescale.

**T052's second and third changes hold.** `prog` armed 25 times and fired **four** — trips 50, 59,
60, 61 — each on a recording that was going to be discarded anyway (1 point, 0 points, 168 m at
0.85 km/h). No genuine ride was cut, and no short walk reached History. The tightest case is the
one that reads best: trip 50 was killed at 20:04:38, **two seconds before the first FIT started** —
the detector had opened a recording seven minutes before the rider rolled out, the deadline cleared
it, and the real ride took over immediately.

**T052's first change is refuted, and the FIT files are why there is no argument left.**

| FIT | duration | distance | AutoRide | mean | max | share ≥ 35 |
|---|---|---|---|---|---|---|
| Sortie le soir 20:04 | 15 min | 6.80 km | trip 51 — 6.92 km | 29.4 | 47.2 | 23.5 % |
| Sortie le soir 20:40 | 1 h 50 | **64.48 km** | trips 52-58 — 64.88 km | **35.5** | **59.6** | **56.1 %** |
| Sortie la nuit 02:54 | 15 min | 6.82 km | trip 66 — 7.11 km | 26.5 | 46.7 | 7.4 % |

Distances agree to 0.6-4 %, peak speeds to 0.3 km/h. **The app measured these rides correctly and
then deleted two of them.**

### High

| ID | Dim | Where | Finding | Status | Evidence |
|---|---|---|---|---|---|
| L-106 | pipeline | `vehicle_speed_watch.dart` / `trip.dart` `discardReason` | **The vehicle veto is not calibratable and must stop discarding. It deleted 71.8 km of real rides in one evening** | **Open** → T053 | Eight recordings ended `discard vehicle`: trips 51-58, 6.9 / 10.8 / 6.7 / 5.5 / 9.3 / 11.6 / 10.7 / 10.3 km, shares 25.9-73.7 %. Cross-referenced against the Karoo, trips 52-58 are **one continuous 64.5 km ride** cut into seven fragments, every one refused. T052 raised the live arm to 50 km/h on the basis that no cyclist holds it; **1.8 % of that ride is above 50 and its peak is 59.6**. The end-of-ride share arm is worse, not better: the ride reads **55.5 %** aggregated (1 554 of 2 800 measured fixes) against `vehShare` 0.25. And the axis is not merely mis-thresholded, it is **inverted** — the 2026-09-07 town drive peaks at **39.3 km/h, the lowest maximum of any recording in the corpus**, and its 27.0 % share is indistinguishable from sporting ride #1's 27.7 %. There is no ordering of these recordings by measured speed that puts the car on one side. → **T053** |

### Medium

| ID | Dim | Where | Finding | Status | Evidence |
|---|---|---|---|---|---|
| L-107 | pipeline | `trip_recorder_service.dart:807` vs `trip_detection_coordinator.dart:1453` | **The vehicle cooldown is armed only when the *end-of-ride* arm fires, never when the live arm does** — the exact inverse of T051 §3.2's intent | **Open** → T053 (moot once the veto stops discarding) | `_watchForVehicle` calls `stopRecording()` on the recorder directly, bypassing the coordinator's `_finalizeAndStopTrip`, which is where `vehicleCooldownPeriodSeconds` is armed. So a live fire backs off for `tripStartCooldownPeriodSeconds` at most — in practice not at all. This is why one ride became seven fragments: trips 53, 54 and 55 each started **21-26 s** after the previous discard, with no `cool` line between them. Only trips 51 and 58, refused by the end-of-ride arm through the ordinary stop path, carry `cool {a:"arm", why:"vehicle"}`. **The signature was already in §11's log and was read past**: trip 30 discarded 08:40:03, trip 31 started 08:40:15, no `cool` line — twelve seconds, not five minutes. |

### Confirmed, not new

* **L-100 in its final form.** Motion cannot separate a car from a bicycle; §11 added that it cannot
  separate walking either; this section closes the other half — **speed cannot separate them
  either**, and the three logs together leave the pair with no discriminating axis in the app at
  all. Which is the maintainer's own conclusion, recorded here as the project's direction: the
  thing that will eventually tell these modes apart is **the inertial unit** (the T034 capture
  feeding a classifier), not a speed threshold. **Do not recalibrate `vehicleSpeedKmh` or
  `vehicleSpeedMinShare` again** — that avenue is closed by evidence and by decision.
* **T052 §3.2 and §3.3 need no change.** Ten days of corpus and one sporting evening have not
  produced a false keep or a wrongly-cut ride from either.

### Remediation (2026-09-10, T053) — what shipped

1. **The veto records; it never decides (L-106).** `Trip.suspectedVehicle`, persisted as
   `trips.suspected_vehicle` (schema **v4**, default 0 so a pre-migration row reads back unflagged
   rather than null). `Trip.discardReason` loses its `vehicle` arm and its `vehicleEvidence`
   parameter; `_watchForVehicle` is one line that feeds the watch and returns. History paints a
   second badge beside the activity one, and the detail screen spells it out.

2. **The live arm and everything that existed only for it are deleted** rather than left as dead
   weight: `isVehicleNow`, `hasFired`, the rolling window, `vehicleLiveSpeedKmh` (added the day
   before and refuted the day after), `vehicleSpeedWindowFixes`, `vehicleSustainSeconds`, and
   `vehicleCooldownPeriodSeconds` with its arming — **L-107's subject goes with its defect**.
   `vehicleSpeedKmh` (35) and `vehicleSpeedMinShare` (0.25) survive as what raises the flag.

3. **The `veh` log line becomes `{a:"flag"}` at the ending.** A reader of an older log needs to know
   the difference, so the skill now says it: on a pre-T053 build a live fire *truncated the
   recording*, which means `vfx`/`vmf` on a `vehicle` discard describe the fragment the veto cut and
   not the ride.

**What this costs, stated plainly.** A drive is recorded in full, kept, and appears in History with
a badge for the rider to delete. That is strictly better than the alternative the evidence
actually offers: on 2026-09-09 the previous behaviour spent 71.8 km of real rides to refuse one
trip to the shops.

**And the flag itself will be wrong often.** It fires on any sporting ride — 55.5 % of the 64.5 km
ride's measured fixes are above 35 km/h. That is accepted: the cost of a badge is not the cost of a
ride. **It is not a reason to move the thresholds**, which is the one thing §12 asks the next
maintainer not to do.

**Not settled.** Nothing here classifies anything. A car and a bicycle remain indistinguishable to
this app on every axis it reads — motion (L-100), speed (L-106) — and the flag is a hint, not a
verdict. The classification work is the **inertial unit**: T034's capture, a model, and a task that
does not exist yet.

Gates: `flutter analyze` clean, **810 tests** (806 → 810).

---

## 13. Field findings — 2026-09-12/13, a 41 km ride and an evening at rest (build 1.0.0+16)

**Source**: one verbose audit log, `autoride-audit-20260913-1805.ndjson.gz`, iPhone 14,3 /
iOS 26.6.1, **1.0.0+16** — the first build carrying T053 — 201 145 lines covering
**12/09 16:08:44 → 13/09 18:05:40** local (CEST), **and two Karoo FIT files**. Times local.
Clock offset against GPS time: **36 ms** median over 2 170 fixes, so the two traces sit on one
timescale and every cross-reference below is measurement, not inference.

The log is bounded by rows, not by time: **seven `aud {a:"purge"}` lines**, 20 k rows each. In
verbose it holds about 26 h, which is why the earlier of the two FIT files (12:07→12:19, 4.6 km)
has no log left to read against it, and why the *start* of the long ride is gone.

### The ride, against the Karoo

| | Karoo FIT `…-1528` | AutoRide `trip 123` |
|---|---|---|
| Start | **15:28:25** | **15:50:59** (reconstructed from `dur`+`pau`) |
| End | **17:41:18** | **17:52:44** |
| Distance | 41 195 m | 35 735 m |

The Karoo's cumulative distance at 15:50:59 is **5 526 m**; 41 195 − 5 526 = **35 669 m**, against
AutoRide's 35 735 m — **66 m apart over 35 km**. The two traces are the same ride and the
arithmetic closes: **the app missed the first 22 min 34 s and 5 526 m**, then ran **11 min 26 s**
past the end. The last AutoRide fix (47.2157 / −1.5444) and the last Karoo point
(47.21595 / −1.54415) are the same place.

**T053 holds.** No `veh` line anywhere in 26 h, no `vehicle` discard, and the 35.7 km ride — mean
25.7 km/h over 1 253 measured fixes — was kept. The behaviour §12 shipped is what the log shows.

**T046 holds, completely.** 2 565 heartbeats, **not one with `dt > 35 s`**, `keepAlive` armed after
every `gate close`, zero `err`, zero relaunch. iOS background survival is no longer a question this
corpus can raise.

**T052's deadline holds.** `prog` fired **19 times** and every fire landed on a recording that had
gone nowhere. Without it the evening below would be a string of open recordings instead of a string
of closed ones.

### The evening: 22 phantom rides in eleven hours

26 `trip {a:"start"}`, 27 endings (one trip opened before the window): **4 kept, 23 discarded** —
11 `still`, 11 `pts` (nine of them `n:0`), 1 `dur`. Cumulative phantom recording time: **3 h 44**.
Between **18:33 and 03:16** the app opened 22 recordings at a near-fixed cadence of seven minutes —
`noProg` (420 s), which is what ended most of them. `st idle→detecting` fired **91 times**, 65 of
which timed out without even reaching a start.

The GPS gate was **open 8.1 h of the 26** (100 openings; 74 closed on `inactivityTimeout`, 27 on
`session`), against roughly 3.2 h of actual riding. Battery: **55 % at 20:16 → 1 % at 11:06**, with
no ride at all between 03:16 and 16:47 — 4.2 %/h across the phantom evening and **3.5 %/h across a
night of doing nothing**. The file is verbose, so that number is not a clean drain measurement
(T041 item 4 requires `lvl: "normal"`); it is an upper bound with the log's own cost inside it, and
it is the number under which the phone died.

### High

| ID | Dim | Where | Finding | Status | Evidence |
|---|---|---|---|---|---|
| L-108 | detection | `trip_start_detector.dart`, `AppConstants.detectionConsecutiveReadings` (3) / `detectionWindowSeconds` (5) | **The windowed fit is a max-statistic over hours of rest: three seconds of handling a phone is a start, and eleven hours of an evening supplies them 22 times** | **Open** → T054 | Every false start has the same shape — ~18 s of `asd ≈ 0.03–0.4`, then a five-second burst. 22:12:28→33 reads `asd` 2.667 / 2.415 / 2.454 / 2.599 / **3.512** with `gav` 1.538 / 2.902 / 2.862 / 2.850 / 1.306, `c` 0.834 → 1.000, `n` 3, start. The distributions say why this is not fixable by a threshold: over the evening at rest `win.sd` runs **p50 0.47 / p90 2.13 / p99 5.22** and `win.gy` **p50 0.59 / p90 1.40 / p99 2.15**, against the real 7.5 km ride's `sd` p50 **1.71** and the 35.7 km ride's **3.46**. The medians separate cleanly; the **tails of rest cover the median of riding**. 31 700 s of evening puts >300 s above the p99 — three *consecutive* seconds there is not a rare event, it is a certainty several times an hour. T050 fixed the per-sample coin toss (L-079); it did not fix the corroboration length, and 3-in-5 s is the same coin toss at a lower frequency. |
| L-109 | detection | `trip_start_detector.dart` / `trip_detection_coordinator.dart` — the GPS gate vs. the start decision | **The speed half of the start confidence never votes. `vt` is false on 26 of 26 starts and on 97.8 % of all evaluations, so `k.wSpd` 0.4 is dead weight and `k.conf` 0.7 is in truth a motion-only threshold** | **Open** → T054 | 247 of the file's **55 269** `start` lines carry `vt:true` — **0.45 %** — and not one of them is a line that started a trip. Of the 11 209 that had a fix at all, 2.2 %. The cause is structural, not a freshness constant: at the instant of decision the gate is *closed* — at 22:12:22, eleven seconds before trip 133 opened, the log reads `gate {a:"sched", why:"stationary"}` — so there is no fix for `k.spAge` (10 s) to judge. Through the whole 420 s of that phantom trip **no `fix` arrived at all**; the first one after it, at 22:19:37, carries `ac` 14.246 — the same frozen value repeated since 19:15, a cached location. This is not a GPS fault: on the ride itself `sp` is healthy (1 253 fixes > 0 at 25.7 km/h mean on trip 123; 361 at 20.3 km/h on trip 148). **The one axis that separates a pocket from a bicycle is unavailable at exactly the moment it would decide, and is fully available five minutes later.** Chicken and egg: no GPS until motion is detected, and motion alone cannot tell the two apart (L-100). |

### Medium

| ID | Dim | Where | Finding | Status | Evidence |
|---|---|---|---|---|---|
| L-110 | detection | the pre-trip buffer's riding-tail cut (T050 §3) | **The back-date is dead on iOS: no `bdate` in 26 h and 26 starts, because the tail cut tests `sp` and iOS reports `sp:0` right through a departure** | **Corrected 2026-10-11** — the mechanism is wrong: since T048 (`74dbb10`, in 1.0.0+16) the buffer holds fixes *after* `GpsSpeedEstimator.refine`, so the cut already reads a `dsp`. The empty prefix is a buffer in which no fix had any speed, measured or derivable, because the trip started before the rider moved — see T054 §3.3. No code change | Trip 148's start reads `buf {a:"tail", n:3, kp:0}` — the cut kept **none** of the three buffered fixes. Every fix from 16:40:20 to 16:51:05 carries `sp:0`; the first non-zero speed of that ride is a **`dsp`** at 16:51:05, four minutes after the trip opened. No buffered fix reaches `k.cycMin` (8 km/h) because none reports any speed, so the prefix is always empty and the trip always starts where the detector fired rather than where the riding did. This is the same provider behaviour §11 recorded (an iPhone reporting `sp` 0 through a start, one commute waiting 423 s), now shown to disable a whole feature. It is the most likely explanation of trip 123's missing 22 min — unprovable here, the fixes were purged. T041 **item 11 fails on this build**. |
| L-111 | detection | `TripStateMachine` resume path, `k.resume` (5 s) | **A ride's end trails by 11 minutes because the pause flaps: five seconds of motion is a resume, and a rider standing over a bike supplies them** | **Open** → T054 | The Karoo stopped at 17:41:18; AutoRide kept trip 123 alive until 17:52:44 at the same coordinates. In between: pause 17:41:49 → resume 17:42:12 (23 s), pause 17:45:36 → resume 17:45:48 (**12 s**), pause 17:46:20 → resume 17:47:02 (42 s), then pause 17:48:14 and finally `maxPause` (300 s) at 17:52:44. Four resumes in seven minutes, none of them a rider riding. **This is L-108 seen from the other end** — the same 5 s of motion-only corroboration, applied to resume instead of start — and it is why the fix belongs in one place. |
| L-113 | diagnostics | `AppConstants.auditMaxEvents` / `auditMaxBytes`, `sqlite_audit_sink.dart` `_purgeJournal` | **The journal's byte bound has never once fired. A line is 87 bytes, not the ~130 the comment assumed, so 200 000 rows was 17.4 MB and the row bound always bit first** | **Fixed 2026-09-13** (this change) | All seven `aud {a:"purge"}` lines in the 26 h file read `why: "rows"`, `n` ≈ 20 007 each — the row bound deleting exactly one `auditPurgeWriteInterval` of backlog every time. The file measures **17 475 707 bytes over 201 146 lines = 87 B/line**, and `_classBytes` sums `LENGTH(line)`, so that is directly the quantity `auditMaxBytes` bounds: 200 000 × 87 = **17.4 MB against a 20 MB budget**, i.e. unreachable. The code comment claiming the byte bound "is not implied by the row bound" had it exactly backwards, and the consequence is that **raising `auditMaxBytes` alone would have changed nothing at all**. Both bounds are now set so the byte one governs: **1 200 000 rows / 100 MB**. At the observed verbose rate (~7 700 lines/h) that is ~5.5 days of coverage, so the 7-day age bound and the size bound now roughly coincide instead of the row bound cutting at ~26 h. `docs/legal/privacy-policy.md`, `store-metadata/data-safety.md` and the Settings description carried the old figure and are updated with it. |

### Low

| ID | Dim | Where | Finding | Status | Evidence |
|---|---|---|---|---|---|
| L-112 | sensors | `AppConstants.sensorSamplingRateMedium` (40 Hz) vs iOS | **The medium power mode asks for 40 Hz and receives 24** | **Open** (note, not a defect to chase) | Measured over 2 565 heartbeats, `(mn+dr)/(dt/1000)` by requested rate: `hz` 50 → **49**, 25 → **24**, 20 → **19**, and `hz` **40 → 24** on 1 138 heartbeats, the mode in force for most of the log. iOS quantises the sampling period and 1/40 = 25 ms falls badly; the other three do not. The consequence is visible in the start lines — `wn` is 25 where 40 was asked for — which is a **40 % shorter window than the fit believes it has** while the battery is between 20 and 50 %. L-086 said to read the measured rate and never `k.hzN`; this is the first mode where the gap is large enough to matter to a decision. |

### Confirmed, not new

* **L-100 again, and from a new direction.** §10 said motion cannot separate a car from a bicycle;
  §11 added walking; §12 closed the speed axis. This section adds that motion cannot separate a
  bicycle from **a phone being picked up**, on the two scalars the detector actually reads. The
  direction stands and is reinforced: the classifier is the **inertial unit** (T034's capture), and
  no amount of threshold work on `asd`/`gav` will substitute for it.
* **L-104 held in reserve is now measured twice.** §11 offered the motion **duty cycle** — the
  fraction of a window above a floor, not its peak — as the discriminant that separates the corpus
  cleanly. The distributions in L-108 are the same statement on a second corpus: `sd` p50 0.47 at
  rest against 1.71 and 3.46 riding. It is the cheapest thing in the backlog that would work.
* **T053 §12's stated cost did not arrive.** No `veh` flag on a 35.7 km ride at 25.7 km/h mean.
  That is not evidence the flag is well-calibrated — §12 says it will over-fire on a sporting
  ride — only that this ride did not reach it.

### Remediation (2026-09-13) — the log's own budget (L-113)

`auditMaxEvents` 200 000 → **1 200 000** and `auditMaxBytes` 20 MB → **100 MB**, in that order of
importance: the byte bound was the one the maintainer meant to raise and the one that had never
fired, so raising it alone would have been inert. The row bound is now a backstop set above the
budget rather than the thing that silently governs. The stale ~130 B/line claim is corrected in
both comments that carried it, and the figure is updated in `docs/legal/privacy-policy.md`,
`store-metadata/data-safety.md` and the Settings description — all three had published the old
number as a promise.

What it buys, on this corpus's numbers: ~5.5 days of verbose coverage instead of ~26 h, so the
7-day age bound becomes the bound that normally bites. **It would have made §13's first finding
answerable** — trip 123's missing 22 minutes sit just outside the purge line.

Gates: `flutter analyze` clean, **810 tests** (unchanged — no test pinned either bound; both are
injected in the retention tests so they can run on kilobytes).

### Replay (2026-09-13) — L-108 is priced, and L-104 is the only axis left

T054 §4 asked for an offline replay before any device time. Run over **seven pooled `sv:3`
corpora** (2026-09-07 → 09-13, builds +13 → +16, every start-path constant identical across
them — verified, which is what makes pooling legitimate): **299 890 evaluations, 83.6 h of
evaluated time, 21 real journeys, 72 phantom recordings**, 27× the corpus §4 imagined. Harness
in `scripts/t054-replay/`, ground truth mechanical (`net` ≥ 100 m or `dist` ≥ 500 m = the
recording went somewhere), so a re-run needs no hand labelling.

**The first answer was an artefact, and the shape of the artefact is worth recording.** A log
written by a 3-second rule truncates every positive run at 3 seconds: the trip opens and the
detector stops being evaluated, so seconds 4..N were never written. Scored naively, `streak 5s`
read **0.6 false starts per 24 h against 15.6** — a 97 % cut which is simply the absence of the
evidence against it. Followed into the recording each truncated run opened — `win` is emitted at
1 Hz throughout, and its `sd`/`gy` are the same statistics over 1.5 s instead of 1 s, validated
at the seam at median 2.97 against the `asd` 2.92 that fired it — the same rule reads **42 against
52**, a 19 % cut. *Any* replay of a detector against a log its own thresholds produced has this
hazard; the continuation is the fix.

| ID | Dim | Where | Finding | Status | Evidence |
|---|---|---|---|---|---|
| L-114 | detection | `trip_start_detector.dart` — the premise of T054 §3.1 | **A bicycle does not hold the motion threshold either. Riding is a 23 % duty cycle whose median burst is two seconds — the same shape as standing still, three times as dense — so no corroboration *length* separates them** | **Open** → T054 §3.1, rewritten | Over 7.6 h of real journeys against 10.3 h of phantom recordings: duty above 0.7 **23.4 % vs 7.0 %**; burst length median **2 s vs 2 s**, p90 **11 s vs 9 s**, p99 46 s vs 25 s, max 85 s vs 37 s. The length distributions barely separate; only the density does. Consequently `streak 30s` starts **11 of 21** real journeys, `streak 15s` 16 of 21 — requiring ten consecutive seconds discards 96 % of genuine riding seconds. The best rules that keep all 21 journeys (`duty ≥ 28 %/60 s`, `duty ≥ 18 %/120 s`) cut false starts by **38-45 %** for **1-2 minutes of median added latency**. **L-108 is therefore not fixable at this layer** — it is reducible by about 40 %, which on the §13 corpus is ~1.5 h of GPS a day and worth taking, and is not a fix. |

**What this does to the queue.** The latency the duty cycle costs is only acceptable if the
pre-trip back-date pays it back, and the back-date is dead on iOS (**L-110**). So L-110 stops
being a companion fix and becomes the **prerequisite**: ship the derived-speed tail cut, verify a
`bdate` on a device, then take the duty cycle. Nothing should be written for L-108 before that.

**And L-100 gains its fourth face.** Motion cannot separate a bicycle from a car (§10), from a
walk (§11), from a phone being picked up (§13), and now — measured rather than argued — **not from
anything at all by how long the motion lasts**. The separation that exists in `asd`/`gav` is a 3.3×
difference in density between whole recordings, and it degrades to 40 % at the instant a decision
has to be taken. The classifier is the inertial unit, T034's capture, and this is the strongest
evidence yet that it is not optional.

## 14. Field findings — 2026-09-27 → 10-03, six days on 1.0.0+18

**Source**: one verbose audit log, `autoride-audit-20261003-1626.ndjson.gz`, iPhone 14,3 / iOS 27.0,
**1.0.0+18**, 1 197 017 lines covering **27/09 10:59 → 03/10 16:26** local (CEST), cross-referenced
against a `WhereIWas` audit export from the same phone (CoreMotion activity, visits, its own state
machine) from 30/09 00:43. Times local. Only L-115 is recorded here so far; the detection findings
of this log (103 starts / 12 kept, six car journeys kept as rides, charging as car evidence) are
not yet written up.

### High

| ID | Dim | Where | Finding | Status | Evidence |
|---|---|---|---|---|---|
| L-115 | platform | `ios/Runner/AppDelegate.swift` → `AutoRideBackgroundSession.bootstrap` (T046) | **`bootstrap {lr:"location"}` — T046's only proof that a kill or a reboot was survived — could never be written. The reason was read from `launchOptions[.location]`, and UIKit passes `launchOptions = nil` to an app that supports scenes, which this one has since 2026-04-10** | **Fixed 2026-10-03** (this change), awaiting T046 run 0 and run 3 | Apple, `application(_:didFinishLaunchingWithOptions:)`: *"If the app supports scenes, this is `nil`."* (`UIApplication.LaunchOptionsKey.location` is moreover deprecated.) `UIApplicationSceneManifest` + `FlutterSceneDelegate` came in with `b8dbba4` (2026-04-10); T046 (`5e2ff58`, 2026-09-03) was written five months later against a key that was already dead. **The survival itself works** — re-arming reads `UserDefaults[armedKey]`, not `launchOptions` — and this log holds what is very probably its first observed success, mislabelled: the process went quiet at 01/10 19:39:51 (battery 10 %), and a launch header appears at **20:06:27 with `lr:"normal"`**, one second after WhereIWas journalled a **visit departure** (automotive/high) at 20:06:26, with `sess start`, a 2.6 m `coarse` delivery and `fgs start` in the same second and **no `app` foreground transition at all** until the user opened the app for the export on 03/10 16:26. A hand launch would have produced `resumed`/`paused`. The `else if launchedForLocation { stopMonitoring() }` branch was dead code for the same reason. **Fix**: the reason is decided when Dart asks for it, from the scenes — `user` if one is (or comes) in the foreground within 3 s, `background` otherwise — and the raw `st` (application state), `sc` (connected scenes) and `w` (ms waited) are journalled beside it so the first device run checks the verdict instead of trusting it. `background` is not `location`: `UIBackgroundModes` also declares `fetch`, so a background refresh reads the same; the `visit`/`coarse` lines around it say which. On a log from ≤ 1.0.0+18, `lr:"normal"` means *unknown*; read a relaunch off the absence of foreground transitions (skill §5). |

## 15. Field findings — 2026-10-14 → 10-20, six days on 1.0.0+20

**Source**: one verbose audit log, `autoride-audit-20261020-1434.ndjson.gz`, iPhone 14,3 / iOS 27.0.1,
**1.0.0+20** — the first build carrying T054 §3.1 (the duty cycle, schema 4) and T055 (the `act`
journal) — 1 132 998 lines covering **14/10 14:37 → 20/10 14:34** local (CEST). Times local. The
`WhereIWas` export of the same day was not needed: the log now carries CoreMotion's verdicts itself
(25 800 `act` lines from 15/10 10:06, when the Motion & Fitness permission was granted).

| | |
|---|---|
| Trips started | **30** (673 → 702) |
| Real rides, kept | **7** — 680, 681, 683, 684, 692, 694, 695 |
| Drives, kept | **4** — 689, 696, 697 badged; **690 not** (L-116) |
| Discarded | **19** — 8 `still`, 9 `pts`, 2 `dur` — **3.2 a day**, 3 h 08 of recording |
| Rides missed | none found: no `bike` episode outside a recording looks like a ride |

### What held

**T054 §3.1 holds on the road.** 3.2 phantoms a day against 12.3 on 1.0.0+19 (§1 of T055) and the
6.0 the replay predicted (T054 §3.1). Every real ride started **24-117 s** after `idle→detecting`,
and where a fix already existed the back-date paid the latency back (684 −100 s, 694, 695 −116 s
and 575 m). The `conf` a start carries is the last second's `c`, not the decision: 674 opened at
0.171 and 701 at **0** on `n/nw` 22/120. Cosmetic, but a reader must not take it for the vote.

**T055 step 2 passes on iOS, and the separation repeats.** The settings row prompted once
(`act {a:"start", st:"notDetermined"}` 10:06:36, `granted` 10:06:47), every later session start
reads `granted`, no `fail`. Over the eleven kept recordings, the OS classifier separates again
without an exception:

| CoreMotion over the recording | Trips |
|---|---|
| `bike` 11-33 % of the time, `car` 0 | the 7 rides (683 and later; 680/681 predate the grant) |
| `car` 37-66 %, `bike` 0 | 689, 690, 696, 697 |

Two limits for step 3. **Latency**: the first `bike` comes +11 s to +230 s into a ride. **False
`bike` at rest**: 15/10 13:17:18-25, three `bike`/`high` updates at a standstill (`fix` `sp` 1.65,
`dto` five seconds later) — a confirmation rule cannot rest on one `upd`.

**L-115's fix holds, twice — the first positive proof of T046 in a log.**

| Process went quiet | Came back | How |
|---|---|---|
| 17/10 12:07:02, trip 690 paused (`so` 290) | 12:16:28 | `bootstrap {lr:"background", st:"background", sc:1}`, a visit departure 12:16:45 |
| 18/10 01:06:04, gate closed after trip 694 | 02:29:25 | `bootstrap {lr:"background"}`, a visit departure — **and the relaunch caught a real ride**: 695, back-dated 116 s and 575 m |

No `app detached` before either: both are terminations, not suspensions. Coverage lost: 9 min and
83 min. Neither cause is in the log.

### High

| ID | Dim | Where | Finding | Status | Evidence |
|---|---|---|---|---|---|
| L-116 | recording | `trip_recovery_service.dart` `recoverInterruptedTrips` / `rebuildFromRoutePoints` | **A trip finalized by recovery after a process death never got the suspected-vehicle flag and left no `trip` line in the journal. A drive killed mid-recording reached History as an unbadged ride, visible in the log only as a `log` string** | **Fixed 2026-10-20** (this change) | Trip 690 (17/10 10:44): CoreMotion `car` 37 % / `walk` 28 %, measured speeds to 59 km/h, process dead at 12:07 while paused. The relaunch at 12:16:28 logged `Recovered trip 690: 10709 m over 3813s from 565 point(s)` — and nothing else: no `trip {a:"stop"}`, no `veh`. Recovery applied `discardReason` and never read `VehicleSpeedWatch`. Replaying the watch over the **kept route points** (`rp {a:"keep"}`) reproduces the live flag on all three badged drives — 134/202, 106/132, 124/150 measured points ≥ 35 km/h — and flags 690 at **141/547 = 25.8 %** against `k.vehShare` 0.25. **Fix**: recovery reruns the watch over the persisted points (points with no stored accuracy are skipped rather than read as 0 m) and sets `suspectedVehicle`; every recovered ending is journalled like a live one, `trip` + `veh`, with `rec: true` because its figures come from points, not from the recorder's totals. Deletions are journalled as `discard` with their reason (`pts` when nothing could be rebuilt). |
| L-117 | detection | `trip_detection_coordinator.dart` `_feedNoProgressDeadline` (T052) | **One measured cycling-speed fix stood the no-progress deadline aside for the rest of a recording, and a phone carried around a house supplies one. Two phantoms ran 41 and 23 minutes instead of 7** | **Fixed 2026-10-20** (this change) | Trip 676 (14/10 15:23): a fix at `sp` 3.267 m/s = **11.8 km/h**, `ac` 5.7 m, at +305 s; net displacement at the end **8.9 m**, 31 points jittering inside 20 m; `prog` never fired, `prog {a:"disarm", cyc:true}` at the ending, **2 499 s**. Trip 677: same shape, one fix at 12.5 km/h at +2 s, 1 360 s, net 33 m. Together most of the afternoon's 10 %/h battery curve. Counted over **three iPhone logs** (§14's, T055's and this one, 220 recordings): **ten phantoms carry exactly one measured fix ≥ `k.cycMin`, one carries two, every real ride carries 73 or more**. **Fix**: the speed term needs `AppConstants.noProgressMinCyclingFixes` = **2** such fixes (`k.noProgFx`); `prog` lines carry `cfx`, the count. **Cost, measured on the same corpus**: three rides get their second fix after 420 s. Two had travelled 285 and 370 m by then, so the displacement term disarms the deadline as before. The third — 2026-10-08, trip 599 — is not a ride at 420 s: one 8.03 km/h fix at +23 s, then **35 min within 46 m**, then 4 min and 1.1 km of riding. It now ends at 420 s as the phantom it then was, and the ride is left to a fresh start and its back-date. |

### Medium

| ID | Dim | Where | Finding | Status | Evidence |
|---|---|---|---|---|---|
| L-118 | battery | `trip_detection_coordinator.dart` — the motion-gated GPS outside a recording | **The GPS gate is open 16.8 h of 144 outside any recording — twice the time spent recording — in 832 motion wake-ups** | **Open** | 832 `gate open` → `close {why:"inactivityTimeout"}` spans that no trip covers, **139 a day**, median 46 s, p90 134 s, max 20 min; 4 305 fixes delivered outside recordings. Recording time over the same six days: 8.2 h. Battery between charges: 1.7-4.2 %/h on ordinary days — but the file is verbose, so that is an upper bound, not T041 item 4. This is the half of the drain the duty cycle did not touch: it gates the *start*, not the *gate*. |

### Low

| ID | Dim | Where | Finding | Status | Evidence |
|---|---|---|---|---|---|
| L-119 | diagnostics | `trip {a:"start"}.conf` / `Trip.confidenceScore` under schema 4 | **A trip's confidence is the last second's `c`, which no longer decides anything: 674 started at 0.171, 678 at 0.488, 701 at 0** | **Open** (note) | All three are the first second the duty window could fire after a discard emptied it (`k.dutyS` 120 s after the ending), on `n/nw` 22/120. The duty ratio is what voted; the row stores something else. |

### Remediation (2026-10-20) — L-116 and L-117

- `TripRecoveryService`: `_vehicleEvidence` replays `VehicleSpeedWatch` over the persisted
  points; `rebuildFromRoutePoints` sets `suspectedVehicle`; `_auditEnding` writes the `trip` line
  (stop or discard, `rec: true`) and, on a flagged kept trip, `veh`.
- `AppConstants.noProgressMinCyclingFixes` = 2, in the header as `k.noProgFx`; the coordinator
  counts measured cycling fixes instead of latching on the first; `prog` lines carry `cfx`.
- `autoride-audit-log` skill: `rec` on `trip`, `cfx` on `prog`, and how to read both on an older
  log.

Gates: `./check.sh` green — analyze clean, **835 tests** (+4: a drive recovered with its badge, a
ride recovered without one, a recovered deletion journalled, a single measured fix no longer
disarming the deadline). One existing GPS-loss test pushed one fix to keep the deadline out of its
way; it now pushes two. Device verification outstanding: the next kill mid-drive should produce a
`trip {rec:true}` and a `veh`, and the next pocketed afternoon should show `prog fire` with
`cfx:1`.

## 16. Field findings — 2026-10-20 → 10-22, two phones on 1.0.0+21

**Source**: two verbose audit logs exported on 22/10 — `autoride-audit-20261022-1537.ndjson.gz`
(iPhone 14,3 / iOS 27.0.1, 1 131 733 lines) and `autoride-audit-20261022-1538.ndjson.gz` (Pixel 6a
/ Android 17, 1 136 864 lines), both **1.0.0+21**. The Pixel was installed at 21/10 08:19 and
carried in a pocket alongside the iPhone until 18:05, through both commutes. Times local (CEST).

| | iPhone | Pixel |
|---|---|---|
| Trips started (20/10 14:34 →) | 19 (703 → 721) | 10 (5 → 14), all on 21/10 |
| Kept | 6 — 704, 715, 720, 721 rides; 717, 719 badged | **0** |
| Discarded | 13 — `still` / `pts` / `dur`, every one by `prog` or the floors | **10, all `pts`** |
| Morning commute 08:39 → 09:13 | 704, 7.2 km | 5-8: four starts, four discards, 0 m |
| Evening commute 17:29 → 18:05 | 715, 8.2 km | 11-14: four starts, four discards, 0 m |

### What held

Detection and survival on Android. `fgs start` at 08:19, no heartbeat gap all day, no `err`. Starts
within seconds of the iPhone's (08:30:27 vs 08:30:01, 17:29:49 vs 17:29:41). Play services Activity
Recognition (T055, first Android run with the permission granted) reads `bike`/`high` across both
commutes — 08:38:46 → 08:54, 17:33 → 17:55 — and `foot` on the walk to the bike before each.
L-117 holds on the iPhone: nine pocketed phantoms on 21/10 10:07 → 15:09, none kept.

### High

| ID | Dim | Where | Finding | Status | Evidence |
|---|---|---|---|---|---|
| L-120 | platform · recording | `battery_optimizer.dart` `PowerModeConfig` → `adaptive_location_settings.dart` `AndroidSettings` | **No power mode ever asked Android for GNSS. `normal`/`medium` request `LocationAccuracy.medium`, which geolocator maps to `PRIORITY_BALANCED_POWER_ACCURACY`; `low`/`critical` request `low`, i.e. `PRIORITY_LOW_POWER`. The fused provider served Wi-Fi/cell fixes only, the recorder rejected every one, and both commutes recorded nothing** | **Fixed 2026-10-22** (this change) | `pwr {la:"medium"}` throughout. During the two rides the Pixel received fixes every ~30 s at **100-1 100 m** (the 100/200/300… cell ladder), `sp` 0 on all of them, none ≤ `k.rpAcc` 50 m → `n` 0, `net` 0, `prog fire` at 420 s with `cfx` 0, a new start 120 s later: four starts per commute. Mapping read in `geolocator_android` 5.1.1 `FusedLocationClient.java:142`. The good Pixel fixes of §7 (2026-09-03, 14-43 m on the same config) are consistent with balanced priority piggy-backing on another app's GNSS request, which is not something to rely on. iOS was unaffected in practice (`medium` = hundred-metre accuracy, but `fitness` activity gets GNSS fixes; 364 measured cycling fixes on 704), which is why this survived since `529db42` (2026-08-31). **Fix**: every mode requests `LocationAccuracy.high`; battery is saved by the interval, distance filter and sampling rate, and by the motion gate deciding whether GPS runs at all (L-118 is that cost). |

### Remediation (2026-10-22) — L-120

- `PowerModeConfig.{normal,medium,low,critical}.locationAccuracy` = `LocationAccuracy.high`, with
  the reason on the field; a test asserts it for every mode.

Device verification outstanding: the next pocketed commute on the Pixel should show `pwr {la:"high"}`,
fixes at ≤ 50 m during the ride, and a kept trip. Watch the Pixel's drain against §15's L-118: the
gate's open time now costs GNSS on Android too.

## 17. Field findings — 2026-10-25 → 10-30, five days on 1.0.0+22, no bicycle

**Source**: one verbose audit log, `autoride-audit-20261030-1200.ndjson.gz`, iPhone 14,3 / iOS 27.0.1,
**1.0.0+22**, 1 152 569 lines covering **25/10 00:14 → 30/10 12:00** local (CET; the start is cut by
retention, 54 `aud purge` on `bytes`). A week of driving and walking: CoreMotion reads `bike` on
none of the recordings.

| | |
|---|---|
| Trips started | **47** (745 → 791) |
| Drives, kept | **11** — nine badged (756, 758, 762, 763, 764, 767, 769, 774, 791), **770 and 771 not** (L-122) |
| Walks, kept as rides | **11** — 757, 761, 776, 777, 778, 780, 781, 784, 785, 786, 787 (L-121) |
| Discarded | **25** — `still` / `pts` / `dur`, 21 of them ended by `prog` at 420 s |

### What held

**L-117 holds.** 21 `prog fire`, `cfx` 0 on twenty and 1 on one; no phantom was kept.

**T046 relaunch, and it caught a drive.** The process went quiet after 16:32 on 28/10;
`bootstrap {lr:"background"}` at 18:04:42 on a visit departure, and trip 770 was back-dated to
18:04:41 — the departure itself. No `app detached` before it.

**The badge, on every live ending**: the six long drives (37, 82, 89, 70, 88, 179 km) and three
town drives, share 38-98 %. The 89 `ios err` are all `kCLErrorDomain error 0`
(`kCLErrorLocationUnknown`, transient). No `err`.

### High

| ID | Dim | Where | Finding | Status | Evidence |
|---|---|---|---|---|---|
| L-121 | pipeline | `trip.dart` `discardReason` — the displacement branch | **A walk that ends 100 m from where it began is kept as a ride. The displacement branch keeps anything with `net` ≥ `k.minTripNet`, whatever its pace, and the same displacement disarms `prog` — so these walks ran 3-43 min and reached History** | **Fixed 2026-10-30** (this change) | Eleven on 27-29/10: `net` 116-886 m, `avg` 1.0-3.5 km/h, CoreMotion `walk` 21-50 %, `bike` ≤ 3 %. Measured fixes (`sp` > 0, `ac` ≤ `k.spAcc`) at or above `k.cycMin`: **0 on seven, 1-8 on four** (778 and 787 hold a short car hop, max 55-56 km/h). L-103 closed the speed branch; this is the other one. Replayed over the seven exported logs (361 recordings, 90 kept, 2026-09-29 → 10-30, iPhone and Pixel): the rule "at least 5 measured fixes, fewer than half at `k.cycMin`" — i.e. a measured **median** under 8 km/h — flips **20 kept recordings, every one a walk** (median 1.6-4.7 km/h; nine from 1.0.0+19/20 predate CoreMotion and match the same shape), and no ride: the lowest share on a kept ride is **0.65** (439, 85/130, median 20.2 km/h). It abstains where no speed is measured, so a provider reporting 0 throughout (L-088) cannot lose a ride to it. |

### Medium

| ID | Dim | Where | Finding | Status | Evidence |
|---|---|---|---|---|---|
| L-122 | recording | `trip_recorder_service.dart` `_replayPriorLocations` | **The back-dated prefix never reached `VehicleSpeedWatch`. A drive confirmed only once the car had parked carries all its speed evidence in the prefix, and reached History unbadged** | **Fixed 2026-10-30** (this change) | Trip 770 (28/10 18:11:58, back-dated to 18:04:41): the whole 2 805 m drive is the prefix (`bdate.m` 2 804.952 = `dist`), 30 of its 82 measured fixes at or above 35 km/h, and the ending reads `vfx`/`vmf` **0/0**; after it `prog` fired with `net` 0. Trip 771: 552 of 618 m in the prefix, 10 of 18 fast, `vfx`/`vmf` 0/1. Both would be flagged at `k.vehShare`. The replay called `_recordLocation` and not `_watchForVehicle`. **Fix**: the replay feeds the watch. The prefix went through the coordinator's `GpsSpeedEstimator`, so `LocationData` now carries `speedDerived` (set by the estimator) and the watch ignores a derived speed, which it had been protected from only by the recorder's own subscription seeing raw fixes. |
| L-118 | battery | (§15) | **Unchanged**: the GPS gate is open **15.9 h outside any recording** over 5.5 days, 89 wake-ups a day, median 55 s, p90 233 s, max 22 min — 2.9 h a day, as in §15 | **Open** | Battery between charges: 1.6-3.0 %/h on quiet days, ~6 %/h on 29/10 (the eleven walks), 11-12 %/h during drive 767. Verbose file: an upper bound. |

### Low

| ID | Dim | Where | Finding | Status | Evidence |
|---|---|---|---|---|---|
| L-123 | platform | iOS launch | **Two relaunches that are neither a user open nor a background relaunch as T046 defines one** | **Open** (note) | 25/10 20:53:20 and 26/10 02:03:07: heartbeats intact to within a minute, no `app detached`, a launch `hdr` with `bootstrap {lr:"user", st:"inactive", sc:1}`, then `resumed → inactive → hidden → paused` inside 2 s. Not the user (02:03, phone at rest). Consistent with an iOS prewarm, not provable from the log. No coverage lost. |

### Remediation (2026-10-30) — L-122

- `LocationData.speedDerived` (`@Default(false)`), set by `GpsSpeedEstimator.refine` on a
  substituted speed; `VehicleSpeedWatch.add` ignores it.
- `TripRecorderService._replayPriorLocations` feeds every prefixed fix to the watch before the
  recording filters, as `_handleLocationUpdate` does for a live one.

Gates: `./check.sh` green — analyze clean, **840 tests** (+4: a drive confirmed after it parked is
flagged from its prefix, a derived prefix speed is not evidence, the watch ignores a derived speed,
the estimator marks only the speed it derived). The prefix test fails without the replay line.

### Remediation (2026-10-30) — L-121

Maintainer decision, the same day: a recording at walking pace is **deleted**, as `still` is. This
is not the vehicle avenue T053 closed (L-106) — a town car and a sporting rider overlap on every
speed statistic, while walking pace is a third of the slowest ride's measured median.

- `Trip.discardReason` gains a fifth arm, `slow`, asked before displacement: at least
  `AppConstants.minTripMeasuredFixes` (5) measured fixes, and fewer than
  `AppConstants.minTripCyclingShare` (0.5) of them at `cyclingSpeedMin`. Both counts are required
  parameters, like `netDisplacementMeters`.
- `VehicleSpeedWatch.cyclingFixes` supplies the count, over the whole recording — prefix included
  since L-122 — and recovery reads it off the persisted points, so a walk killed mid-recording is
  judged the same way.
- `trip` endings carry `cfx`; the header carries `k.minTripMf` and `k.minTripCyc`; the stop
  snackbar says "walking pace" on a `slow` discard (from `recorder.lastDiscardReason`).
- **`prog` is deliberately unchanged.** The same test at 420 s, replayed over the corpus, fires on
  six real rides (562, 599, 609, 630, 633, 680) whose first seven minutes were walked or slow, and
  a fire there would hand the truncated ride to the `slow` arm. So the walks are deleted at their
  ending but still run to it: the battery cost of a long walk (29/10, ~6 %/h) is not recovered.

Gates: `./check.sh` green — analyze clean, **844 tests** (+4: a walk that went somewhere is deleted
as `slow`, a walk with no measured speed is left to displacement, the arm's minimum and its half
boundary, a walk killed mid-recording is deleted as `slow` by recovery). Device verification
outstanding: the next walk on 1.0.0+23 should end `trip {a:"discard", why:"slow"}` with `cfx` well
under half of `vmf`, and no ride should.
