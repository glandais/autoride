---
name: autoride-audit-log
description: Read, filter and cross-reference an AutoRide audit log (.ndjson.gz) exported from a device — event schema reference, jq recipes, clock alignment against a Strava FIT/GPX recorded in parallel on a second device, and a per-item verdict procedure for the T041 device-validation checklist. Use when a maintainer supplies an audit log file, asks why a trip did not start / pause / stop / end, or wants to close a T041 checklist item.
---

# Reading an AutoRide audit log

A user turned on **Settings → Diagnostic log**, rode, and exported
`autoride-audit-YYYYMMDD-HHMM.ndjson.gz`. One JSON object per line, gzipped.

## 1. Always read the header first

```bash
gzcat log.ndjson.gz | head -1 | jq .        # zcat on Linux
```

The header's **`k` holds the thresholds of the build that wrote the log**. Read
those, never today's `lib/core/constants/app_constants.dart` — explaining a
decision an older build took with the current constants is how you conclude the
opposite of what happened.

`sv` is the schema, and it decides how `start.c` is read — see
**Reconstructing `start.c`** below. 2 and 3 differ in what the motion half of a
confidence *is*, not merely in a field name.

Also in that first line: `lvl` (normal or verbose — several verdicts below
depend on which), `cap` (whether this file is the **training capture** rather
than the journal — see §2b), `app`, `os`, `dev`, `tz` (offset to apply to every
`t`), `tzn`, `n`, `from`/`to` and `exp` (when the file was written).

A file with `lvl: "off"` and `cap: true` is a capture exported while the
diagnostic log was off. It is not an empty file, and it is not a bug: capture
and the journal are two independent axes (T034), and the export writes one or
the other, never both.

There are **two kinds of `hdr` line** and they carry different fields:

| | Written by | Fields |
|---|---|---|
| File header | the exporter, once, always the first line | `sv` `lvl` `app` `os` `dev` `tz` `tzn` `n` `from` `to` `exp` `k` |
| Launch header | the app, once per process, at the off→on transition and after "Clear log" | `sv` `lvl` `clk` = `{wall,mono}` `k` |

Counting launch headers is how the number of process launches is bounded (item
8 below): one per process, so a second one mid-file means either a relaunch or
the user toggling the log off and on again. `set {k:"auditLog"}` tells the two
apart. Early T043 builds emitted a launch header on *every* settings change, so
if the `hdr` lines outnumber what the `app` lifecycle events can account for,
suspect that rather than a string of process deaths.

## 2. The line format

Every line is `{"t":<epoch ms UTC>,"e":"<type>",…}`. **`t` is the moment the
event was *emitted*, not necessarily the moment it describes.** Field names are
short; the table below is the whole vocabulary.

| `e` | Meaning | Key fields |
|---|---|---|
| `hdr` | Header — file or launch, see above | `sv` `lvl` `k` (+ the columns above) |
| `app` | Lifecycle | `st` = resumed/inactive/paused/hidden/detached |
| `perm` | Permission / auto-detection inputs | `k` = autoDetection: `en` `loc` `onb` `go`. `k` = background (L-078): `why` = session/change, `alw` (OS granted "Always" / "Allow all the time"), `acc` = precise/reduced, `issue` = alwaysMissing/preciseMissing (absent when all is well) |
| `set` | A setting changed | `k` = automaticDetection/batteryMode/backgroundLocation/auditLog/auditLogLevel, `o` (old) `n` (new) |
| `clk` | Wall/monotonic pair, re-emitted when they drift > 2 s apart | `wall` ms, `mono` ms since launch, `drift` ms |
| `aud` | The log about itself | `a` = overflow (`n` lines dropped by the buffer backstop) / purge (`n` rows deleted by retention, `why` = age/rows/bytes — L-085) |
| `sess` | Coordinator session | `a` = start/stop/suspend; `trip` (active trip) on a start, `why` = deferredUntilTripEnds on a deferred stop |
| `st` | Trip state transition | `f` (from) `to` |
| `gate` | Motion-gated GPS | `a` = open/sched/close; `why` = trip/motion (open), stationary (sched), inactivityTimeout/stop/session/dispose (close); `in` (s) on a sched |
| `fix` | GPS fix | `lat` `lon` `ac` m `sp` **m/s** `al` `hd` `gt` (provider time). `sp` is always what the OS said; `dsp` **m/s** appears only where T048 derived a speed from the displacement since the previous fix and the pipeline used *that* — so `dsp` present means `sp` was 0 or invalid |
| `hb` | Heartbeat, every 30 s | `n` ticks, `mn` motion samples the pipeline processed, `dr` samples the rate hold dropped, `fn` fixes, `dt` ms, `hz` configured sampling rate. `mn / (dt / 1000)` is what the pipeline ran at; `(mn + dr) / (dt / 1000)` is what the OS delivered, and that is the figure to compare with `hz` (L-086, T045) |
| `start` | Trip-start evaluation | `c` confidence, `n` positive seconds in the start window (a consecutive streak before `sv` 4), `nw` seconds the window holds (`sv` 4+), `go`, `asd` `gav` `wn`, `mag` `gyr` `spk`, `vt`. **`asd`/`gav`/`wn` are what `c`'s motion half is computed from** since schema 3 (T050): the standard deviation of \|a\| and the mean \|gyro\| over the last `k.evalMs`, and the samples the window held. `mag`/`gyr` are the *instantaneous* sample the line was emitted on and no longer feed any decision. `vt` false means the fix reported no speed at all, or was too coarse (`k.spAcc`) or too old (`k.spAge`) for its speed to be believed, so `c` is motion-only and `spk` did **not** enter it (T048, T050); absent when there was no fix at all |
| `dto` | `Detecting` ended without a start | `el` s spent in `Detecting`, `n`. From `sv` 4 it fires when the window's last positive second ages out (`n` 0, `el` measured); before, it was a fixed `k.detTo` (30 s) and `n` the streak dropped |
| `cool` | Start cooldown | `a` = arm (`d` s, `why` = falseStart) / expire (`d` s). Armed only by a recording discarded for being **too short** — a long one discarded for want of route points is a GPS failure, not a false start (L-081) |
| `win` | Stationary window (**verbose**) | `n` `sd` m/s² `gy` rad/s `sta` `src` = gps/gps+vib/sensors `spk` km/h. Throttled to 1 Hz; every change of `sta` or `src` is kept (L-085) |
| `sens` | 1 Hz sensor aggregate (**verbose**) | `am` `gm` `ms` (MotionState) |
| `raw` | One second of raw motion (**capture**, T034) | `sess` the capture session, `hz` requested rate, `n` samples kept, `ax`/`ay`/`az` m·s⁻², `gx`/`gy`/`gz` rad·s⁻¹ — six arrays of length `n`, in sample order. `t` is the **end** of the window |
| `lbl` | Capture ground truth (**capture**, T034) | `a` = start/stop, `act` = bike/car/walk/still/other, `sess` the session id (its start, in epoch ms) |
| `stop` | Stop decision | `d` = continueTrip/pauseTrip/stopTrip, `sta` `cs` `cm` `so` s. Throttled to `k.evalMs`; every decision and counter change is kept (L-085). While the trip is *paused* only the decisions appear here — the once-a-second `continue` is `res`'s job |
| `res` | Resume evaluation | `go` `cm` `mv` ms of continuous movement (what the decision is made on, against `k.resume`) `so`. Throttled like `stop`, keyed on `mv` restarting |
| `veh` | Suspected-vehicle flag (T053, L-106) | `a` = flag; `lim` = `k.vehKmh`, `n` fast fixes of `m` measured ones. Emitted **at the ending**, and it means a badge was painted — the ride is kept. There is no `{a:"fire"}` and no `vehicle` discard any more: T051's live arm ended recordings mid-ride and deleted 71.8 km of real sporting rides on 2026-09-09. On an older log, `a:"fire"` and `trip {why:"vehicle"}` are that build's destructive behaviour |
| `trip` | Trip lifecycle | `a` = start/pause/resume/stop/discard, `id`; start: `conf` `act` `pre` (or `man` on a manual start); pause: `dist`; resume: `pau`; stop/discard: `dist` m `dur` s `pau` s `avg` `max` `n` `net` `why` `pts`. `n` is every route point the ride kept, and it is what the point arm of the discard decision turns on against `k.minTripPts` (L-081); `net` is the straight-line distance from the first kept point to the last, against `k.minTripNet` OR `avg` against `k.minTripKmh` (L-095); `why` on a discard names the arm that fired — `dur` / `pts` / `slow` / `still` (`vehicle` on a pre-T053 log); `still` is the one the other fields cannot be read off. `slow` (L-121, from 1.0.0+23) is a recording at walking pace: `cfx` measured fixes at `k.cycMin` or above, out of `vmf`, under `k.minTripCyc` of them with at least `k.minTripMf` measured — it abstains below that, so a provider that measures nothing cannot lose a ride to it. `cfx` is on every ending from that build. There is no `vehicle` reason since T053 (L-106); `vfx`/`vmf` (fast and measured fixes) are present on **every** ending and now describe only the suspected-vehicle **flag**; up to 1.0.0+22 they **omit the back-dated prefix** (L-122), so a drive confirmed after it parked reads `0/0` with all its speed in the `fix` lines before `bdate`; `pts` is present **only** when the final flush failed, and counts the points still stuck in the buffer. `rec:true` marks an ending written by `TripRecoveryService` at the next launch for a trip a process death left open — its figures come from the persisted route points and `vfx`/`vmf` count points, not fixes. Before 1.0.0+21 a recovered trip wrote **no** `trip` line and never got the vehicle flag (L-116): look for `log {tag:"TripRecoveryService"}` instead |
| `bdate` | Start back-dated (L-076) | `id` `k` fixes `m` metres `ts` new start `was` old start |
| `buf` | Pre-trip buffer (**verbose**) | `a` = add/tail/clear, `n` fixes, `sp` span ms, `kp` kept by the riding-tail cut (tail), `why` = inactivityTimeout/stop/session/dispose/gpsError/recording/tripEnd (clear) |
| `gpsw` | GPS-loss watchdog (L-074) | `a` = arm/fire/disarm, `el` s `lim` s `ref` = lastFix/tripStart |
| `prog` | No-progress deadline (T052, L-103) | `a` = arm/fire/disarm, `el` s `lim` s, `net` m (displacement so far), `cyc` (had the speed term been answered), `cfx` fixes that reported a **measured** cycling speed. From 1.0.0+21 `cyc` needs `cfx ≥ k.noProgFx` (2); before, one such fix latched it for good, which is how a 41 min phantom survived on one 11.8 km/h fix (L-117) — so on an older log `cyc:true` with a tiny `net` is that, not a ride. A `fire` ends a recording that has run `k.noProg` seconds with `cyc` false *and* `net` under `k.minTripNet`; the ordinary ending follows, so `trip`'s `why` is whatever `discardReason` would have answered anyway. A `disarm` carrying `el`/`net` is the displacement term answering — the ride went somewhere, and the deadline steps aside for the rest of it. Distinct from `gpsw`: that one asks whether fixes arrive, this one whether they say anything |
| `gps` | Location stream trouble | `a` = resub (`n` failures, `in` ms backoff) / error (`ex`) |
| `rp` | Route point | `a` = keep (normal) / drop (**verbose**), `why` = acc/speed/dist/drift, `d` `ac` `spk`. `dist` is closer than `k.rpDist` to the last kept point (a stationary rider); `drift` is further than that but not further than the fix's own `ac` × `k.rpRatio` (a coarse one) — the two were one reason until L-094 |
| `flush` | Database write | `a` = points, `n` `ms` `ok` |
| `pwr` | Power mode | `m` `b` % `hz` `df` `ui` `la` |
| `bat` | Battery sample (5 min, and on every OS battery-state change) | `b` % `ch`. A reading identical to the previous one inside the same 5-minute tick is not written (L-086) |
| `fgs` | Foreground service | `a` = start/stop/fail, `plat` = android/ios (L-078), `ex` on a fail |
| `ios` | iOS process survival (T046), **iOS only** | `a` = bootstrap (`lr` = user/background — the launch reason, decided from whether a scene came to the foreground; `background` means iOS launched a *terminated* process without the user, for a significant-change / visit event or a `fetch` refresh; `st` `sc` `w` are the raw application state, connected scenes and ms waited it was decided from. **Up to 1.0.0+18 `lr` is location/normal and always reads `normal`**, background relaunches included — L-115) / arm / disarm (significant-change + visit monitoring, the only APIs that bring a killed app back) / keepAlive (`on` — the coarse 3 km session that runs while the GPS gate is closed, L-084) / coarse (`n` `ac`) / visit (`arr` `dep`) / err (`ex`) / fail (`m` the method, `ex`). A `coarse` line is **never a position**: it is evidence the process is alive, and a 3 km fix is deliberately kept out of the detection pipeline |
| `act` | OS activity classifier (T055) — CoreMotion on iOS, Play services Activity Recognition on Android | `a` = upd (`k` = bike/car/run/walk/foot/still/tilt/unknown, `o` the other kinds raised with it, `cf` = low/medium/high, `pc` Android's raw %, `at` when the OS says the activity began, ms — on iOS often well before `t`) / start (`st` = granted, or notDetermined/denied/restricted/unavailable: why no `upd` will follow) / stop / fail (`m` `ex`). Only a change of `k`/`cf`/`o` is written. **Evidence, read by nothing**: no detector consumes it. It lags a real departure by 30 s–8 min, so it says what a recording *was*, not when it started. On Android, silence while still is Play services pausing, not a dead subscription. Absent from 1.0.0+19 and earlier |
| `noti` | Notification | `a` = show/cancel/action; `k` = fg/start/stop on a show or cancel, the action id (pause/resume/stop) on an action. Never the text. `show k:"fg"` is **verbose** |
| `log` | Bridged from `Logger` | `lv` = d/i/w/e, `tag` `m` |
| `err` | Error | `tag` `m` `ex` `st` (top 3 frames) |

### 2b. Capture files (T034)

A capture export holds only `hdr`, `raw` and `lbl`. Its unit is the **session**:
one `lbl a:"start"` opens it, one `lbl a:"stop"` closes it, and every `raw` line
between them belongs to the `sess` both labels name. A session with no closing
`lbl` was interrupted (a kill, a crash, a "delete training data" while it ran) —
its data is still labelled, and still usable.

`n` is what the second actually held, and is **not** `hz`. The OS rounds the
requested sampling period and the T045 rate hold drops the surplus, so a healthy
file has `n` a little under `hz`; a run of lines with a much smaller `n` is the
device throttling the sensors, not the rider standing still. Use `n`, never the
array index, to reconstruct a timeline.

Turning a session into fixed windows, from the shell:

```bash
# Sessions in the file, with their labels and how long each recorded.
zcat autoride-capture-*.ndjson.gz \
  | jq -rc 'select(.e=="lbl") | [.sess, .a, .act, .t] | @tsv'

# Every accelerometer sample of one session, flattened to one row per sample
# (t is interpolated inside the window: the line's t is its END).
zcat autoride-capture-*.ndjson.gz \
  | jq -rc --argjson s 1756900000000 '
      select(.e=="raw" and .sess==$s)
      | . as $l
      | range(0; $l.n) as $i
      | [$l.t - 1000 + ($i * 1000 / $l.n) | floor,
         $l.ax[$i], $l.ay[$i], $l.az[$i],
         $l.gx[$i], $l.gy[$i], $l.gz[$i]] | @csv'

# Sanity check before training on it: the rate each line really carried.
zcat autoride-capture-*.ndjson.gz \
  | jq -rc 'select(.e=="raw") | .n' | sort -n | uniq -c
```

Every capture line carries `sess`, so a session can be selected without
reasoning about what the `lbl` lines bracket. The database keeps the same id in
a column of its own, which is what retention deletes on.

Speeds: `fix.sp` and `fix.dsp` are **m/s**; `win.spk`, `start.spk`, `rp.spk` are
**km/h**.

**Reconstructing `start.c`.** The motion half is `mot`, the speed half votes
only when `vt` is true: `c` is `mot` alone when `vt` is false or absent, and
`mot × k.wMot + speed × k.wSpd` when it is true. Reading every line the second
way — as was natural before T048 put `vt` in the file — attributes a motion-only
score to a speed that never voted, and is how a fix that vetoed a whole ride
(L-087) can be made to look like corroboration.

**What `mot` is depends on the schema, and getting this wrong reverses the
verdict.** Check `hdr.sv` first:

* **`sv` ≤ 2** — `mot` is the single sample on the line: `mag` scored
  triangularly inside `[10, 20]` m/s² and `gyr` inside `[0.5, 3.0]` rad/s, half
  each. Wildly noisy from one line to the next; that is L-079, not the rider.
* **`sv` ≥ 3** — `mot` is the *window*: `asd` on the ramp
  `k.asdMin → k.asdIdeal` (0 below `k.asdMin`, 1 from `k.asdIdeal` to
  `k.asdMax`, 0 above) and `gav` likewise on `k.gavMin → k.gavIdeal → k.gavMax`,
  half each, and 0 outright while `wn < k.wnMin`. `mag`/`gyr` are along for the
  ride and reproduce nothing.

So on a `sv` 3 file a refusal to start is read off `asd` and `gav`: `asd` under
`k.asdMin` is a phone that is not being shaken by a road, whatever `mag` says.

**What `go` requires depends on the schema too.**

* **`sv` ≤ 3** — `n` consecutive seconds with `c ≥ k.conf`, `n` reaching `k.nDet` (3). Rest
  supplies three seconds (L-108).
* **`sv` ≥ 4** (T054 §3.1) — a **duty cycle**: once the window spans `k.dutyS` seconds of
  continuous evaluation, `n / nw ≥ k.dutyMin`. `n` is not a streak and climbs and falls with the
  seconds entering and leaving the window; an `n` of 20 is not "a start long overdue", it is 20 of
  `nw`. A gap over `k.detWin` seconds between evaluations empties the window, and so does every
  trip ending — so no automatic start can come less than `k.dutyS` after one. Expect a real start
  ~2 min after the old rule would have fired, paid back by `bdate` when the rider was already
  rolling.

**The speed axis is closed (T053, L-106).** `k.vehKmh` (35) and `k.vehShare` (0.25) still produce
`vfx`/`vmf` and the flag, and they are **not to be recalibrated** — three logs and three Karoo FIT
files have shown measured speed cannot separate the modes at all:

| recording | measured | ≥ 35 | share | max |
|---|---|---|---|---|
| 2026-09-07 town drive | 37 | 10 | 27.0 % | **39.3** ← lowest in the corpus |
| 2026-09-09 morning commute | 42 | 6 | 14.3 % | 39.9 |
| sporting ride #1 | 354 | 98 | **27.7 %** | 46.7 |
| sporting ride #2 (64.5 km) | 2 800 | 1 554 | **55.5 %** | **59.9** |

The car is slower than every ride on both axes, and its share is indistinguishable from a real
ride's. **So `vfx`/`vmf` and a `veh` line are evidence about a badge, never proof of a car.** A high
share on a fast rider is expected over-flagging, not a finding. The mode of travel is to be
classified from the **inertial unit** (the T034 capture), not from these numbers.

**Reading a pre-T053 log**: a live fire truncated the recording, so `vfx`/`vmf` on a `vehicle`
discard describe the fragment the veto cut, not the ride — the 2026-09-09 morning commute reads
36 % as `4/11` truncated and **14.3 %** recombined with the trip that resumed 12 s later. And a
`vehicle` discard there armed no cooldown unless it came from the end-of-ride arm (L-107), which is
why one ride can appear as a string of fragments 21-26 s apart.

**A car is not readable off the motion.** Do not try to explain a `vehicle`
discard — or argue against one — from `asd`/`gav`, `win.sd`/`win.gy` or `sens`.
Replaying the T050 fit over a real ride and over a drive to the shops
(2026-09-07) gives mean motion scores of **0.331 and 0.298**, 23.0 % and 22.6 %
of windows above the threshold, and matching percentiles throughout. The only
line that separates them is `veh`, and the only number in it that means anything
is a **provider-measured** speed: on that same log every reading above 40 km/h
during the *bicycle* ride is a `dsp` derived from a fix accurate to 23–38 m.
When reading speed evidence, `fix.sp > 0` is a measurement and `fix.dsp` is an
inference.

**Two clocks, one pause.** `stop.so` / `res.so` count from the *stationary
onset*; `trip.pau` counts from the state machine's *pause transition*, which
happens `k.minPause` seconds later. `so` ≈ `pau + minPause` for the same pause,
and that is agreement, not a discrepancy (L-086). Files written by a build
older than schema 2 (`hdr.sv`) carry the same number under `pd`.

**Sampling rate.** `hb.hz` is what the power mode *asks* the OS for;
`mn / (dt / 1000)` is what arrived. They differ — 55.6 Hz backgrounded and
83 Hz foregrounded for a configured 50 on a Pixel 6a, 51.4 Hz on an iPhone
(L-086) — because a sampling period is a request. Read the measured rate,
never `k.hzN`.

**Retention is no longer silent.** An `aud {a:"purge"}` line says how many rows
a bound deleted and which bound bit. A file whose first lines are mid-session
*and* carries no `purge` line was truncated by the export's `since` filter, not
by retention.

## 3. Recipes

```bash
# The decision timeline — usually start here.
gzcat log.ndjson.gz | jq -c 'select(.e|IN("sess","st","trip","gate","gpsw","app","bdate"))'

# Gaps, correlated with the heartbeat. n well below 30, or dt well above 30000,
# means the OS froze the process; n intact with mn == 0 means the process ran
# but sensors_plus delivered nothing.
gzcat log.ndjson.gz | jq -r 'select(.e=="hb")|[.t,.n,.mn,.fn,.dt]|@tsv' \
  | awk '$2<25 || $5>35000'

# The rate the pipeline really ran at, against the one the power mode asked for.
gzcat log.ndjson.gz | jq -r 'select(.e=="hb")|[.t,(.mn/(.dt/1000)),.hz]|@tsv'

# Battery profile → %/hour.
gzcat log.ndjson.gz | jq -r 'select(.e=="bat")|[.t,.b]|@tsv'

# Time the GPS gate spent open (the first suspect for drain). `why` on a close
# separates a real stationary timeout from a session teardown, which is not the
# rider standing still.
gzcat log.ndjson.gz | jq -r 'select(.e=="gate")|[.t,.a,.why]|@tsv'

# Session health, first thing on any "it did not work" report: what the OS
# granted, whether the foreground service started, and every error.
gzcat log.ndjson.gz | jq -c 'select(.e|IN("sess","perm","fgs","ios","err"))'

# Where a heartbeat series stops, and what came back. A large dt on the line
# AFTER a gap means a suspension; a gap with no hb after it at all means the
# process was killed — look for the next launch `hdr` to confirm.
gzcat log.ndjson.gz | jq -r 'select(.e|IN("hb","hdr","app"))|[.t,.e,.n,.dt,.st]|@tsv'

# Everything around one instant.
gzcat log.ndjson.gz | jq -c --argjson a 1756800000000 --argjson b 1756800120000 \
  'select(.t>$a and .t<$b)'

# Clock offset against GPS time: the median of t - gt.
gzcat log.ndjson.gz | jq -r 'select(.e=="fix" and .gt)|.t-.gt' \
  | sort -n | awk '{a[NR]=$1} END{print a[int(NR/2)]}'

# The log as a GPX track, to overlay on the Strava ride.
gzcat log.ndjson.gz | jq -r 'select(.e=="fix")|
  "<trkpt lat=\"\(.lat)\" lon=\"\(.lon)\"><time>\(.t/1000|todate)</time></trkpt>"'
```

## 4. Aligning against a Strava FIT/GPX

Two devices, two clocks. Each `fix` carries **both** `t` (this phone's wall
clock at reception) and `gt` (`location.timestamp` — on a real GNSS fix,
disciplined by the satellites).

1. **Clock estimate**: the median of `t - gt` is the device's offset plus
   delivery latency. Subtract it and every other event — which carries only `t`
   — lands on the GPS timescale, which is the FIT's timescale.
   Compute it **per segment between two `clk` events**: an NTP correction
   mid-session poisons a single global median.
2. **Geometric estimate**: decode the FIT (`fit_dart_sdk` is already in
   `pubspec.yaml`, or use `fitdecode`/`gpsbabel`), then match points spatially
   and look at the distribution of Δt.

Agreement within ±2 s means the cross-reference is solid. Disagreement means one
of the two traces has a problem — say so instead of picking one.

`gt == t` exactly happens on a fix served from a network/cache provider
(Android); those fixes are useless for the clock estimate — filter them out.

## 5. Verdicts for `tasks/T041-device-validation.md`

**Item 1 — GPS stops when stationary.** Expect `win`/`sens` stationary →
`gate {a:"sched",why:"stationary",in:30}` → 30 s with no `fix` →
`gate {a:"close",why:"inactivityTimeout"}` → **no `fix` after that**. A later
`fix` proves a leak. Any other `why` on the close (`stop`, `session`,
`dispose`) means the session was torn down and the item was not exercised.
*Limit*: the OS location indicator is not observable from Dart. The log proves
the app stopped *asking*, not that the OS turned the chip off. It gives the
exact instant the indicator should go dark, which makes the visual check
verifiable rather than approximate.

**Item 4 — battery drain.** `bat` every 5 min gives %/hour; `pwr` says which
mode was in force; the summed `gate open`→`close` time is the denominator.
*Require `lvl: "normal"` in the file header* — the log itself consumes, and a verbose run is not a
neutral observer. Ask for a control run with the log off before quoting a
number.

**Item 8 — detection with the screen off.** Expect `app {st:"paused"}`, then a
continuous `hb` series with `mn > 0` and **no** `app {st:"resumed"}`, then
`start`, `st idle→detecting`, `trip {a:"start"}`. Conclusive because of `hb`.
On iOS this item is run as run 2 of `tasks/T046-ios-background-survival.md` §5,
which also covers the kill, the reboot and the disarm — read that protocol
rather than judging item 8 alone from a log that was not produced for it.

**The two platforms fail this item for different reasons, and the log says
which.** Check the prerequisites *before* reading the heartbeats:

- `fgs` must show `{a:"start"}` and never `{a:"fail"}`. A `fail` carries the
  exception in `ex`; before L-078 the failure was swallowed and left **no `fgs`
  line at all**, so an old log with no `fgs` is a failed start, not an absent
  call.
- **On iOS, read `ios` where you would read `fgs` on Android.** `ios {a:"arm"}`
  is the iOS counterpart of a foreground service starting, and
  `ios {a:"keepAlive", on:true}` right after a `gate close` is what stops the
  process being suspended (L-084). A `gate close` with no `keepAlive` after it,
  followed by a heartbeat with a large `dt`, is that suspension happening.
  `ios {a:"bootstrap", lr:"background"}` with a launch header above it and no
  `app detached` before it is the signature of a **background relaunch** — the
  only positive evidence that a kill or a reboot was survived. **On a build up
  to 1.0.0+18 that line cannot exist** (L-115: `launchOptions` is `nil` in a
  scene app, so every launch reads `lr:"normal"`). There, read a background
  relaunch off its shape instead: a launch `hdr` with **no** `app` foreground
  transition (`inactive`/`resumed`/`paused`) anywhere after it until the user
  next opens the app — 2026-10-01 20:06:27 is the worked example, one second
  after a visit departure.
- **`plat` decides what an `fgs start` is worth.** The foreground service is
  Android's mechanism. On iOS `flutter_background_service` starts a second
  FlutterEngine and holds no notification, so `fgs {a:"start",plat:"ios"}`
  promises nothing about the process surviving. Do not read one platform's
  evidence into the other.
- On **iOS**, the line that matters is `perm {k:"background"}`: `alw` false
  means "While Using" was granted, under which iOS terminates the process a few
  minutes after `app paused` no matter what else is configured. That is the
  verdict, and no amount of heartbeat reading substitutes for it.

**Then separate a suspension from a termination — they are different verdicts
and look identical if you only read the gap.** After the `hb` series stops:

| What comes back | Reading |
|---|---|
| An `hb` with a large `dt` (and `n` far below `dt/1000`) | The OS **suspended** the process and let it resume. The 1 Hz timer was frozen; the process is the same one. |
| Nothing, then a fresh **launch `hdr`** and a `sess {a:"start"}`, with `ios {a:"bootstrap", lr:"user"}` | The OS **terminated** the process and it stayed dead until the user opened the app. The next lines are a cold start, not a resume. |
| Nothing, then a fresh **launch `hdr`** carrying `ios {a:"bootstrap", lr:"background"}` | The OS terminated the process **and the app brought itself back** on a significant-change or visit event (T046). Since T046 this is a *pass*, not a failure — it is the only positive evidence that a kill or a reboot was survived. Read the gap as lost coverage, not as a defect. |
| `hb` intact (`n` ≈ 30) with `mn == 0` | The process ran and `sensors_plus` delivered nothing — a different failure again, and the one item 3 is about. |

Worked example (2026-09-02, iPhone 14,3, build 1.0.0+8): seven clean heartbeats
after `app paused` (`n` 31, `mn` ~3084, `fn` 0), then silence for 40 min 17 s,
then a launch header — a **termination**, and the signature of "While Using".
The `fn` 0 on every one of those is not itself a fault: the gate was open but
the rider was stationary, so with a 15 m distance filter no fix was due.

**Item 9 — auto-pause/stop with the phone carried.** Needs `lvl: "verbose"`
(`win` is verbose-only).
- Red light: watch `win.sta` flip and `stop.cs` climb to `k.nSta`. Both are
  throttled to one line a second, so count the *transitions*, not the lines.
- Basket case: `win {src:"gps",spk:22,sta:false}` — GPS speed beat calm sensors.
- False pause on a slow climb: `win {src:"sensors",spk:4.2,sta:true}` — the
  speed sits in the dead band between `k.staKmh` (3) and `k.movKmh` (6), where
  neither GPS arm applies and the sensors decide alone. That band is the knob.

**Item 10 — trip ends on GPS loss.** Expect `gpsw {a:"arm",ref:…}` (the `ref`
says what the countdown runs from — a slow first fix must not end a ride), then
`k.gpsLoss` seconds with no `fix`, then `gpsw {a:"fire"}`, the `log` warning,
`trip {a:"stop"}` and `st active→idle`. A tunnel is a `fix` gap with **no**
`gpsw fire`.

**Item 11 — the trip starts where the riding started.** Take `bdate` and the
`fix` lines before it. The prefix should open at the first fix with
`(dsp ?? sp)*3.6 ≥ k.cycMin` — on a build before T048, or a provider that
reports its own speed, that is just `sp`; check `ts` matches it and that the walk to the bike (fixes
below that speed) is *before* `ts`. After a long stop, expect `gate close` then
a `trip start` with no `bdate` (or `k:0`). This is the item where the Strava
cross-reference is worth the most.

## 6. Traps

- `t` is emission, not occurrence.
- `aud {a:"overflow"}` is a **declared** gap (the buffer was trimmed) and the
  only `aud` action there is. Do not read it as an OS suspension — that is what
  `hb` is for. A retention purge is silent, and a clock jump is a `clk`, not an
  `aud`.
- A missing verbose event may just mean the log ran at normal level. Check the
  file header's `lvl` before concluding anything is absent.
- A `sess {a:"stop"}` is not followed by a `suspend` for the same stop: one stop
  is one `sess` line, and only a session that actually started produces one.
- Timestamps are UTC ms; apply `hdr.tz` before quoting a time to the user.
- **Never re-`echo` a line through the shell.** A loop like
  `… | while read -r l; do echo "$l" | jq …; done` makes `echo` expand the `\n`
  inside an `err`'s `ex` into a real newline, and jq then reports *"Invalid
  string: control characters from U+0000 through U+001F must be escaped"* on a
  line that is perfectly valid. The log is not corrupt; the pipeline is. Feed
  the stream straight to jq, or use `printf '%s'` if a loop is unavoidable.
- A `select()` filter written with `test()` on `.e` matches substrings: a
  `test("hb|acc")` exclusion also swallows unrelated types. Use
  `IN("hb","acc")` (or `==`) whenever the point is the event type.
- **No `fgs` line at all is not "the service was never asked for".** Before
  L-078 a failed start threw inside a swallowed catch and produced nothing;
  since L-078 it produces `fgs {a:"fail"}`. Which build wrote the log decides
  how to read the silence — the header's `app` says.
- **No `perm {k:"background"}` in a pre-L-078 log is not evidence either**, and
  neither is a missing `perm {k:"autoDetection"}`: the latter was emitted only
  on a *change*, and its comparison against an uninitialised provider state
  threw on the first build of a cold start — precisely the launches worth
  explaining.
- **`dsp` absent across a whole run is a finding, not a formatting detail.** The
  derived speed only fires between two fixes that are accurate (`k.spAcc`),
  displaced further than their own accuracy, and **between `k.dspMin` and
  `pwr.ui × k.dspFac` apart**. That last bound is a multiple of the update
  interval the power mode requests, and not a fixed duration, because T048's
  first build used a fixed 30 s against an Android `locationUpdateNormal` of
  exactly 30 s: fixes arriving 30.7 s apart were all refused, and two Pixel
  rides derived nothing at all. So on a run with no `dsp`, check `pwr.ui`
  against the real fix cadence before concluding the provider was healthy.
