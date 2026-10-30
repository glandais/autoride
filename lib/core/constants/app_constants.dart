/// App-wide constants for AutoRide
class AppConstants {
  // Prevent instantiation
  AppConstants._();

  // Detection thresholds
  static const double cyclingSpeedMin = 8.0; // km/h
  static const double cyclingSpeedMax = 40.0; // km/h

  // Acceleration convention
  // Accelerometer data from sensors_plus includes gravity, so a stationary
  // device reads a magnitude of ~`standardGravity`. All raw-magnitude
  // thresholds in this file assume gravity is INCLUDED.
  static const double standardGravity = 9.8; // m/s²

  // Location settings
  // The live position stream is configured per power mode; see
  // `locationSettingsForPowerMode` and the distance filters below.

  // Timeout for a SINGLE position fix (Geolocator.getCurrentPosition).
  // Deliberately NOT applied to the continuous position stream: a timeLimit
  // there terminates the stream in a tunnel or at a long red light.
  static const int locationTimeLimit = 30; // seconds

  // Continuous location stream resubscription (see `locationStream`).
  // The position stream can end or error (GPS loss, plugin error). Recording
  // must survive that, so the stream provider resubscribes with a capped
  // backoff instead of going permanently silent.
  static const Duration locationStreamRetryDelay = Duration(seconds: 2);
  static const Duration locationStreamMaxRetryDelay = Duration(seconds: 30);

  // ML settings
  // Nominal sampling rate the buffer sizes below are expressed in. The LIVE
  // rate is per power mode (`sensorSamplingRateNormal`…`Critical`), applied by
  // the sensor stream providers.
  static const int sensorSamplingRate = 50; // Hz
  // TODO(T016-T019): unused until the TensorFlow Lite activity classifier lands.
  static const int mlInferenceInterval = 10; // seconds
  static const double confidenceThreshold = 0.85;

  // Battery optimization
  static const int batteryCheckIntervalMinutes = 5;
  static const int criticalBatteryThreshold = 10; // %
  static const int lowBatteryThreshold = 20; // %
  static const int mediumBatteryThreshold = 50; // %
  static const int sensorBufferSize = 3000; // samples (60s at 50Hz)

  // GPS Inactivity Timeout
  // How long the rider must stay stationary (outside a trip) before the
  // coordinator cancels its GPS subscription. See TripDetectionCoordinator.
  static const Duration gpsInactivityTimeout = Duration(seconds: 30);

  // Pre-trip location buffer (L-076)
  //
  // While the GPS gate is open but no trip is recording, the coordinator keeps
  // the fixes it receives so the ride that is confirmed a few seconds later can
  // be back-filled with the metres already covered. Two independent bounds, so
  // neither a stalled clock nor an unexpectedly chatty location plugin can grow
  // it without limit:
  //
  // - 10 minutes of history. It was 90 s until T050, sized on the detection
  //   phase alone — `detectionTimeoutSeconds` (30 s) plus the seconds the
  //   consecutive-detection rule needs plus the recorder's first fix. That is
  //   the *nominal* delay, and the 2026-09-06 ride is what happens when the
  //   detector is late instead: departure at 23:20:50, confirmation at 23:30:38,
  //   and a back-date that could only reach back 86 s and 595 m of the 2.9 km
  //   already ridden, because the rest had aged out of this buffer. The window
  //   has to cover the *worst* confirmation delay, not the intended one.
  //
  //   Nothing older can be prefixed by accident: the buffer is cleared whenever
  //   the GPS gate closes (`gpsInactivityTimeout`, 30 s stationary), so its span
  //   is always one continuous stretch of movement, and `ridingTailOf` then cuts
  //   it back to the first fix at cycling speed.
  // - 256 points. At `minRoutePointDistanceMeters` (15 m) and ~20 km/h a fix
  //   arrives roughly every 3 s, so 10 minutes is about 200; 256 is a guard
  //   against a faster rider or a denser stream, not the operative limit. ~40 kB
  //   of `LocationData` at the bound.
  static const Duration preTripLocationBufferDuration = Duration(minutes: 10);
  static const int preTripLocationBufferMaxPoints = 256;

  /// How long a recording trip may go without a single GPS fix before the
  /// coordinator stops it (L-074). Counted from the last fix, or from the start
  /// of the trip while no fix has arrived yet.
  ///
  /// 10 minutes is chosen against the two failure modes it has to separate:
  /// - a *recoverable* outage — a tunnel, an underground car park, a dense
  ///   urban canyon, a cold restart of the location stream — where fixes come
  ///   back within a couple of minutes and the ride must survive intact. The
  ///   longest realistic road tunnel a cyclist rides through is well under
  ///   5 minutes, so a threshold at 10 minutes leaves a 2x margin;
  /// - a *terminal* one — the phone left in a building, location services
  ///   switched off mid-ride, the GPS chip wedged — where the trip would
  ///   otherwise stay "active" for hours on stray gyroscope noise.
  ///
  /// The cost of the false negative (waiting 10 min) is bounded and cheap: the
  /// tail of the trip carries no route points anyway, and the moving time is
  /// only over-counted by the outage. The cost of stopping too early is losing
  /// the second half of a real ride, so the threshold is deliberately generous.
  /// Note that `maxPauseDurationSeconds` (5 min) already auto-stops any trip
  /// whose *sensors* also go quiet; this timeout only catches the case where
  /// motion continues but positions do not.
  static const Duration gpsLossStopTimeout = Duration(minutes: 10);

  // Distance Filters by State
  static const int distanceFilterStationary = 100; // meters
  static const int distanceFilterMoving = 20; // meters
  static const int distanceFilterCycling = 15; // meters (optimal for cycling)

  // Distance Filters by Power Mode (derived from the values above; named so the
  // documented per-mode table is checkable against a constant).
  static const int distanceFilterLowPower = distanceFilterMoving + 10; // 30 m
  static const int distanceFilterCriticalPower =
      distanceFilterStationary ~/ 2; // 50 m

  // Location Update Intervals by Power Mode
  static const Duration locationUpdateNormal = Duration(seconds: 30);
  static const Duration locationUpdateMedium = Duration(seconds: 40);
  static const Duration locationUpdateLow = Duration(seconds: 60);
  static const Duration locationUpdateCritical = Duration(seconds: 90);

  // Sensor Sampling Rates by Power Mode (Hz)
  static const int sensorSamplingRateNormal = 50;
  static const int sensorSamplingRateMedium = 40;
  static const int sensorSamplingRateLow = 25;
  static const int sensorSamplingRateCritical = 20;

  // OS activity recognition (T055)
  //
  // The interval Android's ActivityRecognitionClient is asked to report at.
  // A request, like a sampling period: Play services delivers faster when
  // another app asks for faster, and stops reporting altogether while the
  // device is still. iOS takes no interval — CoreMotion reports on every
  // change of activity. Journalled only; nothing decides on it yet.
  static const Duration activityRecognitionInterval = Duration(seconds: 10);

  // Cycling Detection Thresholds (T008)

  // Acceleration thresholds (m/s²)
  static const double cyclingAccelerationMin = 10.0; // Minimum for cycling
  static const double cyclingAccelerationMax = 20.0; // Maximum typical cycling
  // TODO(T041): no consumer — walking is currently rejected implicitly by the
  // cycling acceleration band rather than by an explicit walking ceiling.
  static const double walkingAccelerationMax = 12.0; // Walking typically <12

  // Rotation thresholds (rad/s)
  static const double cyclingRotationMin = 0.5; // Minimum rotation for cycling
  static const double cyclingRotationMax = 3.0; // Maximum typical rotation

  // Windowed cycling fit for trip start (T050, L-079)
  //
  // The four bands above are INSTANTANEOUS: they score one 20 ms sample of raw
  // magnitude. `TripStartDetector` used them that way until T050, and on a bike
  // |a| swings between 4 and 24 m/s² from one sample to the next, so the score
  // was a coin toss on whichever sample happened to land on the evaluation
  // boundary. The 2026-09-06 ride measures it: 6.5 % of the sampled instants of
  // a confirmed ride cleared the 0.7 threshold, the streak reached 3 once in
  // 590 s, and the trip started 9 min 50 s and 2.9 km after the real departure.
  //
  // What distinguishes a bicycle from a pocket is not the level of |a| — a
  // still phone reads 9.81 and a pedalling one 10.2 — but its **variability**,
  // and a sustained rotation rate. Both are properties of a *window*, so the
  // start path scores the last `detectionEvaluationInterval` of samples.
  //
  // **The scale, corrected (T051).** T050 set these from the 1 Hz `sens` series,
  // which is a series of *instants* and overstates the spread within a second by
  // roughly 2x. The true figures are `win.sd` / `win.gy`, computed over a 50 Hz
  // window by the stop path — and the audit's own `asd`/`gav` since T050:
  //
  // | | std(|a|) | mean |gyro| |
  // |---|---|---|
  // | phone lying still, 93 min (`asd` median / p99) | 0.01 / 0.34 | 0.005 / 0.23 |
  // | a real ride, per-window median / p75 / p90 | 0.81 / 2.33 / 5.34 | 0.51 / 1.35 / 1.76 |
  // | a drive to the shops, same | 0.81 / 2.15 / 4.18 | 0.27 / 1.25 / 1.77 |
  //
  // Two things follow, and the second is why T051 exists:
  //
  // 1. The ramp below is NOT too high, despite sitting above the *median* of a
  //    riding window. Replaying candidate ramps over the 2026-09-07 log — false
  //    starts across 93 minutes of a phone lying still, against the share of a
  //    real ride's windows that clear the threshold:
  //
  //    | asd min/ideal | gav min/ideal | false starts | ride windows ≥ 0.7 |
  //    |---|---|---|---|
  //    | **2.0 / 3.0** | **0.4 / 0.9** | **0** | **23.0 %** |
  //    | 1.2 / 2.0 | 0.3 / 0.7 | 2 | 36.0 % |
  //    | 0.8 / 1.5 | 0.25 / 0.6 | 3 | 42.5 % |
  //    | 0.4 / 1.0 | 0.15 / 0.4 | 3 | 54.1 % |
  //
  //    Loosening buys coverage a ride does not need — one three-second streak
  //    starts it — and pays in exactly the currency T049 was opened over. The
  //    2026-09-07 departure took **3 seconds** from a phone at rest, so the
  //    values stay.
  // 2. **They cannot separate a car from a bicycle**, and nothing on this axis
  //    can: the two right-hand rows of the first table match to two digits, and
  //    replaying the fit over both gives mean scores of 0.331 and 0.298. That is
  //    what `vehicleSpeedKmh` and `VehicleSpeedWatch` flag (T053: flag, not
  //    refuse).

  /// Standard deviation of accelerometer magnitude (m/s²) below which a window
  /// is not cycling at all.
  static const double cyclingAccelStdMin = 2.0;

  /// …and at which it scores full marks. Between the two the score ramps.
  static const double cyclingAccelStdIdeal = 3.0;

  /// Above this the shaking is not a bicycle (a dropped phone, a washing
  /// machine, a train coupling) and the arm scores 0.
  static const double cyclingAccelStdMax = 12.0;

  /// Mean gyroscope magnitude (rad/s) below which a window is not cycling.
  static const double cyclingGyroMeanMin = 0.4;

  /// …and at which it scores full marks.
  static const double cyclingGyroMeanIdeal = 0.9;

  /// Above this the rotation is not a bicycle carrying a phone.
  static const double cyclingGyroMeanMax = 3.0;

  /// Samples a window must hold before it is allowed to score above zero.
  ///
  /// A standard deviation over two samples is noise. Five is half a second at
  /// the critical power mode's 20 Hz — the slowest stream the app configures —
  /// so the requirement never costs more than the first evaluation interval.
  static const int tripStartMotionWindowMinSamples = 5;

  // Vehicle veto (T051, L-100)
  //
  // A car with a phone in it shakes exactly like a bicycle with a phone on it.
  // That is measured: replaying the T050 motion fit over the `win` statistics
  // of a real ride and of a drive to the shops (2026-09-07 log) gives mean
  // scores of **0.331 and 0.298**, 23.0 % and 22.6 % of windows above the
  // confidence threshold, and matching percentiles throughout. No accelerometer
  // threshold can refuse a car without refusing a bicycle, so the only usable
  // discriminator is speed — and the only usable speed is the one the OS
  // measured itself (see `VehicleSpeedWatch` for why a derived speed must not
  // vote here).
  //
  // The numbers, from the same log:
  //
  // | | measured fixes | max measured | longest run > 30 km/h |
  // |---|---|---|---|
  // | night ride, 3.5 km at 16.8 km/h | 11 | 31.6 | 1 |
  // | drive to the shops, 3.1 km | 37 | 39.3 | **11** |
  //
  // 35 km/h sits above everything the ride measured and below the drive's
  // cruise (five consecutive fixes at 38.0-39.3, accurate to 3.5 m). It is
  // deliberately NOT `maxCyclingSpeedKmh` (60): the drive never came near 60,
  // which is why a "no bicycle goes this fast" rule catches nothing real.
  //
  // **That cost arrived on the second ride, and it is why there are now two
  // thresholds (T052, L-102).** On 2026-09-09 a descent at 39.9 km/h discarded
  // 1 561 m of a real commute. Read against the drive above, on the same
  // statistic:
  //
  // | | fixes >= 35 | span | max | accuracy |
  // |---|---|---|---|---|
  // | the descent (bicycle) | 6 | 10 s | **39.9** | 4.3-14 m |
  // | the drive, burst 1 | 5 | 8 s | 39.3 | 3.5-14 m |
  // | the drive, burst 2 | 5 | 8 s | 37.7 | 3.5-4.7 m |
  //
  // The cyclist is faster than the car and holds it longer. **No pair
  // (`vehicleSpeedKmh`, sustain) refuses the drive and keeps the descent** —
  // the live arm was not miscalibrated, it was measuring a quantity on which
  // the two do not differ. T052 answered by raising the live arm to 50, on the
  // reasoning that no cyclist holds 50.
  //
  // **2026-09-09 killed that reasoning, and the axis with it (T053, L-106).**
  // Three sporting rides, recorded in parallel on a Karoo so the numbers are
  // ground truth rather than inference. The app tracked all three to within
  // 0.6-4 % of the FIT and then deleted two of them, 71.8 km, the 64.5 km one
  // after cutting it into seven fragments:
  //
  // | recording | measured | >= 35 | share | max measured |
  // |---|---|---|---|---|
  // | 2026-09-09 evening commute | 38 | 0 | 0.0 % | 28.1 |
  // | 2026-09-06 evening ride | 43 | 2 | 4.7 % | 38.4 |
  // | night ride (kept) | 381 | 35 | 9.2 % | 46.6 |
  // | 2026-09-09 morning commute | 42 | 6 | 14.3 % | 39.9 |
  // | **2026-09-07 drive to the shops** | 37 | 10 | **27.0 %** | **39.3** |
  // | sporting ride #1 | 354 | 98 | **27.7 %** | 46.7 |
  // | sporting ride #2 (7 fragments) | 2 800 | 1 554 | **55.5 %** | **59.9** |
  //
  // The car has the **lowest maximum in the corpus** — every ride out-peaks it
  // — and its share is indistinguishable from a real ride's, 27.0 against
  // 27.7. The big ride puts 1.8 % of its samples above 50. There is no
  // ordering of these recordings by measured speed that puts the drive on one
  // side and the rides on the other: the axis is not mis-thresholded, it is
  // **inverted**, because a town car is slow with bursts and a sporting
  // cyclist is fast continuously.
  //
  // So the veto no longer decides anything. What survives below is what
  // produces `Trip.suspectedVehicle` — a **flag**, shown as a badge in History,
  // which a rider can act on and which deletes nothing. `vehicleSpeedKmh` and
  // `vehicleSpeedMinShare` will over-flag a fast rider, and that is now the
  // cost of a badge rather than the cost of a ride.
  //
  // **Do not recalibrate these two again.** The speed axis is closed by
  // evidence and by decision: what will tell a bicycle from a car is the
  // inertial unit — the T034 training capture feeding a classifier — not a
  // threshold. `vehicleLiveSpeedKmh`, `vehicleSpeedWindowFixes`,
  // `vehicleSustainSeconds` and `vehicleCooldownPeriodSeconds` were deleted
  // with the live arm rather than left as dead weight.

  /// Measured speed at or above which a fix is evidence of a motor vehicle.
  static const double vehicleSpeedKmh = 35.0;

  /// Floor on the number of fast fixes before a recording may be flagged at
  /// all: fewer than this is an artefact, not a road.
  static const int vehicleSpeedMinFixes = 4;

  /// Share of a recording's measured fixes that must be above
  /// [vehicleSpeedKmh] for it to be flagged. A long ride accumulates four
  /// artefacts eventually; a quarter of the evidence is a journey, not a
  /// glitch.
  static const double vehicleSpeedMinShare = 0.25;

  // Stationary thresholds (T007)
  //
  // INSTANTANEOUS, single-sample thresholds. Their only consumer is
  // `MotionWindow.state`, which classifies a window for the coordinator's GPS
  // gate (stationary => schedule the GPS subscription to close). They are NOT
  // used by trip stop detection any more — see the windowed thresholds below.
  //
  // Max deviation of raw accelerometer magnitude from gravity while stationary.
  // A resting device reads ~`standardGravity`; |magnitude - gravity| must stay
  // within this tolerance to be considered stationary.
  static const double stationaryAccelerationMax =
      1.0; // m/s² - max deviation from gravity
  static const double stationaryRotationMax = 0.2; // rad/s - max for stationary

  // Windowed stationary thresholds (T041 — trip stop detection)
  //
  // The stop detector evaluates "standing still" over a sliding time window
  // instead of one 50 Hz sample. The instantaneous test above is unusable for
  // a *carried* phone: at a red light with the phone in a pocket the gyroscope
  // reads 0.1-0.5 rad/s on individual samples, so `stationaryRotationMax` (0.2)
  // fails constantly, auto-pause almost never fires and the 5-minute auto-stop
  // is unreachable. Averaged over ~1.5 s the picture is unambiguous.
  //
  // Orders of magnitude these values are chosen against:
  //   at a standstill, phone carried : accel std-dev < 0.5 m/s², gyro mean 0.1-0.5 rad/s
  //   rolling                        : accel std-dev > 1 m/s² (road vibration),
  //                                    gyro mean > 0.5 rad/s
  // The thresholds sit above the standstill band and below the rolling band.

  /// Length of the sliding window the stationary verdict is computed over.
  /// Long enough to average out a single sway or bump (75 samples at 50 Hz),
  /// short enough that a rider pulling away is detected within one evaluation
  /// interval.
  static const Duration stationaryWindowDuration = Duration(milliseconds: 1500);

  /// Hard cap on retained samples, so an unexpectedly high sensor rate cannot
  /// grow the window without bound (1.5 s at 50 Hz is ~75).
  static const int stationaryWindowMaxSamples = 128;

  /// Max standard deviation of the accelerometer magnitude over the window.
  /// Above this the phone is being shaken by road vibration, i.e. rolling.
  static const double stationaryAccelerationStdDevMax = 0.8; // m/s²

  /// Max mean gyroscope magnitude over the window. A pocketed phone at a
  /// standstill averages 0.1-0.5 rad/s; pedalling averages well above 0.5.
  static const double stationaryRotationAverageMax = 0.6; // rad/s

  /// GPS speed below which a fresh fix is treated as "not travelling".
  /// 3 km/h rather than 0 because a stationary GPS commonly reports 1-3 km/h of
  /// noise; well below `cyclingSpeedMin` (8 km/h).
  static const double stationarySpeedMaxKmh = 3.0;

  /// GPS speed above which a fresh fix means "moving", whatever the sensors
  /// say. Covers the phone lying still in a pannier or basket, where the
  /// accelerometer and gyroscope can both look calm while the bike rolls.
  static const double movingSpeedMinKmh = 6.0;

  /// How old a fix may be before its speed is ignored by stop detection.
  /// Beyond this the position stream has likely stalled (tunnel, gate closed),
  /// and a stale "0 km/h" must not be read as a standstill.
  static const Duration stationaryGpsMaxAge = Duration(seconds: 10);

  // Speed trust (T048 — L-087, L-088, L-089)
  //
  // The problem these three answer: a fix that is *present* and reports a bogus
  // 0 km/h scores `speedScore` 0 and caps the start confidence at
  // `tripStartMotionWeight` (0.60), below the 0.7 threshold — so **no fix at
  // all scores higher than a bad fix**, and a genuine 19 km/h ride cannot be
  // detected while its phone reports zeroes (2026-09-03, both devices).

  /// Accuracy beyond which a fix's *speed* carries no information worth voting
  /// on, so the start path treats it as no fix rather than as zero speed.
  ///
  /// Deliberately its own constant and not `maxLocationAccuracyMeters`, which
  /// answers a different question ("is this point fit to be drawn on a route?").
  /// They happen to share a value today; the reasons to move them are not the
  /// same, so they move separately. On the 2026-09-03 Pixel run 30 of the 40
  /// fixes of the ride sat above this, 29 of them on the round
  /// 100/200/300/500/600/700/800 m of the fused provider's cell/wifi ladder.
  static const double speedTrustMaxAccuracyMeters = 50.0;

  /// How old a fix may be before its speed is ignored by *start* detection.
  ///
  /// The same bound the stop detector has always applied
  /// ([stationaryGpsMaxAge]); the start path simply never applied it, and with
  /// fixes 30.7 s apart the Pixel scored 80 % of its evaluations against a fix
  /// older than this, mean age 33.6 s.
  static const Duration speedTrustMaxAge = stationaryGpsMaxAge;

  // Derived speed (T048 — L-087)
  //
  // When the provider reports no speed at all, it is computed from the
  // displacement since the previous fix. iOS delivered `sp` 0 on 88 % of the
  // fixes of a 19 km/h ride, and the pre-trip buffer's riding-tail cut — which
  // looks for the first fix at `cyclingSpeedMin` — read all 14 of its fixes as
  // stationary, which is why that ride's back-date recovered 3 s instead of the
  // 1.3 km it had already covered.

  /// Shortest gap between two fixes worth deriving a speed from. Below this the
  /// position noise dominates the displacement and the quotient explodes.
  static const Duration derivedSpeedMinGap = Duration(seconds: 1);

  /// Longest gap worth deriving a speed from, as a multiple of the interval the
  /// current power mode actually asks for
  /// (`PowerModeConfig.derivedSpeedMaxGap`). Beyond it the average says little
  /// about the instant being scored, and a gap that long usually means the
  /// stream stalled rather than that the rider crossed the distance smoothly.
  ///
  /// **A fixed bound cannot work here, and the first version of T048 shipped
  /// one.** It was 30 s, against a [locationUpdateNormal] of exactly 30 s — and
  /// since `intervalDuration` is a request the OS serves with jitter, every
  /// Android gap lands just above it. Replaying the estimator over the
  /// 2026-09-03 Pixel logs derives a speed **0 times on both rides**: 14 pairs
  /// of the morning ride, accurate to 14–43 m and sitting a median 11 m from
  /// the Strava track, were refused for 30.7 s against a 30 s bound. The other
  /// modes are worse — 40, 60 and 90 s are all above it — so §3.1 of the task
  /// was, as shipped, an iOS-only fix by accident: iOS ignores
  /// `intervalDuration` and delivers on the distance filter, 6–15 s apart.
  ///
  /// Tying the bound to the interval is what makes it a bound rather than a
  /// coincidence. The guards that do the real filtering are unchanged: both
  /// fixes accurate, displacement above the noise it is measured through, and
  /// the quotient below [maxCyclingSpeedKmh].
  static const double derivedSpeedMaxGapFactor = 1.5;

  // Pedaling frequency (Hz)
  static const double pedalingFrequencyMin = 0.5; // 30 RPM minimum
  static const double pedalingFrequencyMax = 2.0; // 120 RPM maximum
  static const double pedalingFrequencyTypical = 1.2; // 72 RPM typical

  // Speed validation (km/h) - extending existing
  static const double cyclingSpeedTypical = 18.0; // Typical commuting speed

  // Pattern analysis
  static const int minSamplesForPattern = 100; // ~2 seconds at 50Hz
  static const int pedalingCycleSamples = 50; // ~1 second for one pedal cycle

  // Confidence thresholds
  // TODO(T041): consumed only by CyclingPatternDetector, which has no live
  // entry point yet; the running trip-start path uses
  // `tripStartConfidenceThreshold` instead.
  static const double minConfidenceForDetection = 0.6; // Minimum to trigger
  static const double highConfidenceThreshold = 0.8; // High confidence

  // Activity classification weights
  static const double motionScoreWeight = 0.4; // 40% weight
  static const double speedScoreWeight = 0.35; // 35% weight
  static const double frequencyScoreWeight = 0.25; // 25% weight

  // Trip State Machine Configuration (T012)
  //
  // (`detectionTimeoutSeconds` — a fixed 30 s in `Detecting` — went with the
  // consecutive streak in T054: a 30 s limit cannot host a 120 s duty window.
  // `Detecting` now lasts exactly as long as the start window holds a positive
  // second; see `tripStartDutyWindow`.)
  // (`stationaryThresholdSeconds` used to sit here with a TODO and no consumer;
  // removed in T041 — the stop detector gates the pause on
  // `minPauseDurationSeconds` + consecutive stationary detections.)
  static const int maxPauseDurationSeconds =
      300; // 5 min - max pause before auto-stop
  static const int resumeMovementThresholdSeconds =
      5; // Movement time before resume

  // Trip Start Detection Configuration (T013)

  // Confidence threshold to trigger trip start (0.0-1.0)
  static const double tripStartConfidenceThreshold = 0.7;

  // Trip-start corroboration: a duty cycle, not a streak (T054 §3.1, L-108,
  // L-114).
  //
  // A trip starts once, over the last `tripStartDutyWindow` of continuous
  // evaluation, at least `tripStartDutyMinShare` of the evaluation intervals
  // scored above `tripStartConfidenceThreshold`. One interval is one
  // `detectionEvaluationInterval`, not one 50 Hz sample.
  //
  // It replaces "3 consecutive seconds", which rest supplies: a phone picked
  // up, put in a pocket or carried in a bag produces ~18 s of quiet then a
  // five-second burst, and over 26 h on 1.0.0+16 that opened 22 recordings in
  // one evening at rest (L-108). Lengthening the streak was refuted by replay
  // (L-114): riding is ~23 % of seconds above the threshold in bursts with a
  // *two-second* median, so a long streak refuses the rider before the pocket.
  // What separates them is the density — 23.4 % riding against 7.0 % at rest.
  //
  // 18 % over 120 s is the setting the replay priced, on two corpora
  // (`scripts/t054-replay/`): every real departure still starts (21/21, then
  // 12/12), false starts fall by ~40 % (15.6 → 8.7 and 10.0 → 6.0 a day), and
  // the start comes ~110 s after the old rule's — which the pre-trip buffer's
  // back-date pays back whenever the rider was already rolling. It is a cut,
  // not a fix: no setting of these two numbers keeps the rides and loses the
  // pockets (T054 §2bis).
  //
  // The window has to be *full* before it can fire, so after a session start,
  // a reset or a gap the earliest possible start is one window later.
  static const Duration tripStartDutyWindow = Duration(seconds: 120);
  static const double tripStartDutyMinShare = 0.18;

  // Staleness bound on the start window (seconds).
  //
  // A gap longer than this between two evaluated intervals — a suspended
  // process, a sensor stream that stalled — empties the window rather than
  // letting seconds from before the gap vouch for seconds after it. The
  // replay applies the same rule, so the numbers above hold only with it.
  static const int tripStartDetectionWindowSeconds = 5;

  // Detection evaluation cadence (shared by trip start and trip stop).
  //
  // Both detectors are fed every motion sample (50 Hz). Counting one detection
  // per sample makes every "consecutive detections" threshold meaningless, so
  // counters only advance once per interval; samples in between still update
  // confidence and pause timers.
  static const Duration detectionEvaluationInterval = Duration(seconds: 1);

  // Cooldown period after a false start (seconds).
  //
  // "False start" means a trip that really was started and then discarded for
  // being shorter than `minTripDurationSeconds` — the only case where the
  // detector has demonstrably been fooled and whatever fooled it is probably
  // still happening. A `Detecting` phase that merely times out is NOT a false
  // start and does not arm this (L-075).
  static const int tripStartCooldownPeriodSeconds = 30;

  // GPS speed range for cycling validation (km/h)
  // Note: cyclingSpeedMin and cyclingSpeedMax already defined above

  // Weighting for confidence calculation
  static const double tripStartMotionWeight = 0.6; // 60% when GPS available
  static const double tripStartSpeedWeight = 0.4; // 40% when GPS available
  // When GPS unavailable, motion weight = 1.0 (100%)

  // Trip Stop Detection Configuration (T014)

  // Minimum pause duration before considering pause state (seconds)
  // Brief stops (< this value) keep trip active
  static const int minPauseDurationSeconds =
      30; // 30s - traffic lights, intersections

  // Maximum pause duration before auto-stop (seconds)
  // Note: maxPauseDurationSeconds already defined above = 300 (5 min)

  // Minimum consecutive stationary detections before pause
  static const int minConsecutiveStationaryDetections = 3;

  // Movement hysteresis / debouncing for stop detection.
  // GPS speed at a true standstill is noisy (often reads 1-4 km/h), so a single
  // transient non-stationary reading must NOT reset the accumulated pause timer.
  // Require this many consecutive non-stationary readings before treating the
  // rider as moving again and resetting the pause accumulation.
  static const int tripStopMovementHysteresisSamples = 3;

  // Minimum movement duration to resume trip (seconds)
  // Note: resumeMovementThresholdSeconds already defined above = 5

  // Stationary thresholds used by the stop detector are the WINDOWED ones
  // defined above (`stationaryAccelerationStdDevMax`,
  // `stationaryRotationAverageMax`, `stationarySpeedMaxKmh`,
  // `movingSpeedMinKmh`, `stationaryGpsMaxAge`). The instantaneous
  // `stationaryAccelerationMax` / `stationaryRotationMax` pair belongs to
  // `MotionWindow.state` / the GPS gate only.

  // Trip Recording Configuration (T015)

  // Route point distance filtering (meters)
  // Reuses cycling distance filter value for consistency
  static const double minRoutePointDistanceMeters = 15.0;

  // Minimum ratio between a displacement and the uncertainty of the fix that
  // produced it, for that fix to become a route point (L-094).
  //
  // `minRoutePointDistanceMeters` (15 m) and `maxLocationAccuracyMeters` (50 m)
  // are independent, and one is three times the other in the wrong direction: a
  // fix accurate to +/-30 m clears a 15 m displacement gate on noise alone. The
  // 2026-09-03 kitchen run recorded 183 m from nine points that all sat inside
  // a ~40 m square around the house (`rp keep d=18.2 ac=33.5`). Requiring the
  // displacement to beat the accuracy makes drift stop counting as distance,
  // without moving either bound.
  //
  // 1.0 — the displacement must simply exceed the fix's own error bar. Higher
  // would also reject the slow start of a real ride under a poor sky.
  static const double routePointAccuracyRatio = 1.0;

  // Route point buffer size before batch database save
  // 100 points ≈ 2KB memory, saves every ~1.5km at 15m intervals
  static const int routePointBufferSize = 100;

  // Retry policy for persisting the route-point buffer.
  // The final flush at trip stop is the last chance to persist the tail of a
  // ride, so it is retried; if it still fails the points stay buffered (they
  // carry their own trip id) rather than being dropped.
  static const int routePointFlushMaxAttempts = 3;
  static const Duration routePointFlushRetryDelay = Duration(milliseconds: 250);

  // Maximum interval between buffer flushes (seconds)
  // Fallback if distance filter not triggered (ensures data persistence)
  static const int maxRecordingIntervalSeconds = 30;

  // Maximum GPS accuracy threshold (meters)
  // Route points with accuracy > this value are rejected (poor GPS fix)
  static const double maxLocationAccuracyMeters = 50.0;

  // Maximum cycling speed for outlier rejection (km/h)
  // Route points with speed > this value are rejected (likely GPS error)
  // Higher than cyclingSpeedMax to allow safety margin
  static const double maxCyclingSpeedKmh = 60.0;

  // Minimum duration for a recording to be kept as a real trip (seconds).
  // Anything shorter is a false start (a bump, a mis-tap on the manual start
  // button) and is discarded instead of becoming a permanent history entry.
  // Consumed by `Trip.isRideWorthKeeping`, the recorder's stop path and the
  // startup recovery of interrupted trips.
  static const int minTripDurationSeconds = 60;

  // Minimum route points for a recording to be kept as a real trip.
  //
  // Two, because that is the fewest that can describe a movement at all: one
  // point is a position, and `TripRecoveryService.rebuildFromRoutePoints` has
  // always refused to rebuild a ride from fewer. The live stop path had no such
  // rule, which is how the 2026-09-02 control run put two 0 m recordings in
  // History — 627 s on a single rejected fix, and 134 s with no fix at all
  // (L-081). Consumed by `Trip.isRideWorthKeeping`.
  static const int minTripRoutePoints = 2;

  // Minimum net displacement (start to end, in meters) for a recording to be
  // kept as a real trip, when its average speed does not vouch for it (L-095).
  //
  // Twice `maxLocationAccuracyMeters`: a recording whose endpoints are inside
  // the error bar of the fixes that produced them has no evidence of having
  // gone anywhere. The 2026-09-03 kitchen run wrote 183 m over 930 s whose
  // start and end are ~20 m apart.
  //
  // Net displacement and not total distance, because drift accumulates and a
  // loop does not — which is also why this arm is an OR with the speed one
  // below: a ride that comes home is displacement 0 and speed 20 km/h.
  static const double minTripNetDisplacementMeters =
      2 * maxLocationAccuracyMeters;

  // Minimum average speed (km/h) for a recording to be kept as a real trip,
  // when its net displacement does not vouch for it (L-095).
  //
  // Half of `cyclingSpeedMin` (8 km/h), because `avgSpeed` is measured over the
  // MOVING time only and a legitimate ride can still average low — a walk
  // alongside the bike, a climb, a rider who is simply slow. The two false
  // trips of the 2026-09-03 run averaged 2.5 and 1.4 km/h.
  static const double minTripAvgSpeedKmh = cyclingSpeedMin / 2;

  // Minimum total distance (meters) for the average-speed arm above to keep a
  // recording whose net displacement has already failed (T052, L-103).
  //
  // The speed arm exists for the **loop ride** — the one that comes home, so
  // its displacement is zero and only its speed vouches for it (L-095). A loop
  // ride has distance. A short walk that ends near where it began has neither,
  // and on 2026-09-09 two of them cleared the arm on speed alone and were
  // written to History as cycling rides: 545 m at 6.51 km/h with a net
  // displacement of 52 m, and 219 m at 4.01 km/h with 45 m — the second beating
  // `minTripAvgSpeedKmh` by 0.01.
  //
  // A thousand metres: the largest false recording of that day is 597 m and the
  // smallest genuine ride on record is 2 750 m, so this sits 1.7x above the one
  // and 2.75x below the other. Replayed over all 40 recordings of the corpus,
  // exactly those two verdicts change.
  //
  // This does **not** reintroduce total distance as a general test — the
  // objection in `minTripNetDisplacementMeters` above (drift accumulates into
  // distance) still stands, and is why the term is an AND on the speed branch
  // only. The displacement arm is untouched, so a straight 800 m ride to the
  // bakery is kept on `net` and never reaches this test; distance is consulted
  // only where displacement has already said the ride went nowhere, which is
  // exactly where drift is the hypothesis under test rather than a measurement
  // being trusted.
  static const double minTripLoopDistanceMeters = 1000.0;

  // Measured fixes a recording needs before its pace may refuse it (L-121).
  //
  // The pace arm of the discard rule reads a share, and a share of two fixes
  // is a coin toss. Below this the arm abstains — which is also what keeps it
  // from ever deleting a ride on a provider that reports no speed at all
  // (L-088): no measurement is not a measurement of walking. The smallest
  // walk kept on 2026-10-29 carried 6.
  static const int minTripMeasuredFixes = 5;

  // Share of a recording's measured fixes that must reach `cyclingSpeedMin`
  // for it to be kept as a ride (L-121). Below it, the recording moved at
  // walking pace — its measured *median* is under 8 km/h.
  //
  // The displacement arm keeps anything that ended 100 m from where it began,
  // whatever its pace, and on 2026-10-27 → 10-29 eleven walks did: `net`
  // 116-886 m at 1.0-3.5 km/h, 0-8 measured fixes at cycling speed. Replayed
  // over seven logs (2026-09-29 → 10-30, 361 recordings, 90 kept), the rule
  // turns 20 kept recordings into discards, every one a walk with a measured
  // median of 1.6-4.7 km/h, and no ride: the lowest share on a kept ride is
  // 0.65, a loop at a 20.2 km/h median.
  //
  // Read over the **whole** recording, prefix included, and only at its end.
  // The same test at the no-progress deadline's 420 s would have cut six real
  // rides — a departure is often walked or slow — so `prog` does not use it.
  //
  // Measured speeds only, as in `VehicleSpeedWatch`: a derived one inherits the
  // accuracy of its pair. This is not the closed vehicle avenue (T053, L-106)
  // reopened: walking pace is a third of the slowest ride's median, where a
  // town car and a sporting rider overlap on every speed statistic.
  static const double minTripCyclingShare = 0.5;

  // How long a recording may run without evidence of cycling before it is
  // ended (T052, L-103, L-105).
  //
  // Motion alone cannot tell walking from cycling any better than it can tell
  // driving from cycling (L-100): on 2026-09-09 thirteen false starts each had
  // `asd` 2.4-7.2 and `gav` 1.4-3.8, and the gyro reads *higher* on foot than
  // on the commute. Every one of them started with no fix yet delivered, so the
  // confidence was motion-only and there was nothing else to consult.
  //
  // Refusing those starts is the wrong fix — requiring a fix to have voted
  // before a trip may begin reverses T048 and T050, which were opened over
  // departures that arrived minutes late. So the start stays permissive and the
  // recording carries a **deadline** instead: at this point, if no fix has ever
  // reported a *measured* cycling speed AND the recording has not gone anywhere
  // ([minTripNetDisplacementMeters]), it ends. `Trip.discardReason` then judges
  // it as it would have at any other ending — the deadline creates no new
  // discard reason and deletes nothing the ordinary rule would have kept.
  //
  // **Both terms are load-bearing, and 420 s is where they stop fighting.**
  // Timing alone does not separate the two populations: a genuine commute went
  // 423 s before its first measured cycling speed (an iPhone reporting `sp` 0
  // throughout the start of the ride), and another 344 s, so any deadline tight
  // enough to catch the walks quickly would cut real rides. The displacement
  // term is what removes that dependence on GPS generosity — at 420 s that same
  // commute had already travelled **271 m**, and the nine genuine rides of the
  // corpus read 271 / 964 / 1 277 / 1 536 / 1 943 / 2 146 / 2 426 / 2 462 /
  // 2 810 m against the false recordings' 0-63 m. Both sides have margin
  // against the 100 m line: 2.7x on one, 1.6x on the other.
  //
  // Measured, not asserted: over the corpus this cuts 11 recordings, saves
  // ~62 min of GPS held open for nothing, catches both walks that reached
  // History, and touches no genuine ride.
  //
  // Distinct from `gpsLossStopTimeout` (600 s), which asks whether fixes are
  // arriving at all. This one asks whether they say anything.
  static const Duration noProgressStopTimeout = Duration(seconds: 420);

  // How many measured cycling-speed fixes it takes for the deadline's speed
  // term to stand aside for the rest of a recording (L-117).
  //
  // It was one, and one is what a phone being carried around a house supplies:
  // on 2026-10-14 a single fix at 11.8 km/h (`sp` 3.27 m/s, `ac` 5.7 m, net
  // displacement 9 m) latched the term in the fifth minute of a phantom, which
  // then ran 41 min instead of 7; the next one ran 23 min on a single 12.5 km/h
  // fix. Over three iPhone logs (2026-09-27 → 10-20, 220 recordings) **ten**
  // phantoms carry exactly one such fix and one carries two; every real ride
  // carries 73 or more. Where a ride's second one comes after 420 s, the
  // displacement term answers instead: two rides had travelled 285 and 370 m
  // by then. The third (2026-10-08, trip 599) had not, and is the cost: one
  // fix at 8.03 km/h 23 s in, then **35 min at the same spot**, then 4 min and
  // 1.1 km of riding. Under this rule its recording ends at 420 s as the
  // phantom it then was, and the ride is left to a fresh start and its
  // back-date.
  static const int noProgressMinCyclingFixes = 2;

  // Database
  static const String databaseName = 'autoride.db';
  // v2 (L-068): `trips.status` (active/completed/discarded) for trip lifecycle
  // tracking and recovery of recordings interrupted by an app kill.
  // v3 (L-073): `trips.pause_duration` (seconds spent stopped), so `duration`
  // can stay the moving time and the stopped time is still reconstructible
  // after the fact — for history display and for the startup recovery.
  // v4 (L-106): `trips.suspected_vehicle` — the vehicle veto records evidence
  // instead of deleting the ride, after it deleted 71.8 km of real sporting
  // rides on 2026-09-09.
  static const int databaseVersion = 4;

  // Audit Log (T043) — the opt-in diagnostic journal
  //
  // A separate database from `autoride.db` on purpose. The log is disposable
  // and the trips are not, so clearing it is one `deleteDatabase()` and a
  // corrupt journal can never threaten ride history. It also lets the journal
  // run WAL + `synchronous = NORMAL` without relaxing anything on the trip
  // database — which matters because an fsync charged to the trip database on
  // every audit batch would bias the very battery-drain measurement of
  // `tasks/T041-device-validation.md` item 4. The observer has to stay neutral.
  static const String auditDatabaseName = 'autoride_audit.db';
  static const int auditDatabaseVersion = 2;

  // Retention: whichever bound is reached first.
  //
  // The budget is the **byte** bound; the row bound is a backstop against a
  // pathological run of very short lines and is deliberately set well above
  // it. It used to be the other way round by accident: the comment here said
  // ~130 bytes a line, which would have made 200 000 rows ~26 MB and the byte
  // bound the binding one, but a real verbose file measures **87 bytes a
  // line** (201 146 lines / 17 475 707 bytes, 2026-09-13). 200 000 rows was
  // therefore 17.4 MB — under the 20 MB budget — so the row bound bit first,
  // every time, and the byte bound never fired at all. Every one of the seven
  // purges in that 26 h file reads `why: "rows"` (L-113).
  //
  // `_classBytes` sums `LENGTH(line)`, so these bytes are the NDJSON bytes an
  // export writes, not the file's page count.
  static const Duration auditRetention = Duration(days: 7);
  static const int auditMaxEvents = 1200000;
  static const int auditMaxBytes = 100 * 1024 * 1024;

  // A batch is ~26 KB, which commits in a few ms under WAL. Ten times smaller
  // would multiply commits for no latency gain; ten times larger would put
  // minutes of events at the mercy of a Doze kill.
  static const int auditFlushBatchSize = 200;
  static const Duration auditFlushInterval = Duration(seconds: 5);

  // Backstop for a stalled or full disk: past this the oldest buffered lines
  // are dropped and the gap is *declared* (an `aud` event) rather than left
  // silent. The log must never take down the app it observes.
  static const int auditMaxBufferedEvents = 5000;

  // Purge is amortised over writes (~one purge every 2 h at normal level)
  // instead of running on a timer that would fire while nothing is happening.
  static const int auditPurgeWriteInterval = 20000;
  static const int auditPurgeChunkSize = 20000;

  // Liveness proof, on the coordinator's existing 1 Hz supervisor. Without it
  // a gap in the timeline cannot distinguish "the OS suspended the process"
  // from "the log lost its buffer", which are opposite verdicts for items 3
  // and 8 of the device checklist.
  static const Duration auditHeartbeatInterval = Duration(seconds: 30);

  // Past this much drift between the wall clock and the monotonic clock, a
  // fresh `clk` event is emitted: an NTP correction mid-session otherwise
  // poisons the median used to align the log against a Strava FIT.
  static const Duration auditClockDriftThreshold = Duration(seconds: 2);

  // Verbose-only sensor aggregates are throttled to this; the raw stream is
  // 50 Hz and is never recorded.
  static const Duration auditSensorSampleInterval = Duration(seconds: 1);

  // Same treatment for the stationary window verdict (`win`), which is also
  // evaluated per motion sample: a change of verdict or of deciding arm is
  // always recorded, and the repeats in between are collapsed to this rate.
  // Unthrottled it was 80 103 lines of one 2026-09-02 log — over half the file
  // — for 26 minutes of recording (L-085).
  static const Duration auditWindowVerdictInterval = Duration(seconds: 1);

  // Rows read per page when exporting. Keyset pagination, never OFFSET.
  static const int auditExportPageSize = 5000;

  // Training capture (T034) — the second axis of the same log
  //
  // Capture rows (`lvl` 2) share the audit database with the journal and are
  // budgeted separately, because their rate is an order of magnitude higher:
  // ~8 MB/h against the journal's ~2 at verbose. One shared bound would mean
  // an hour of capture purging a whole day of journal, or the reverse.
  //
  // 256 MB is ~30 h of labelled sessions at the rate below. It is a projection
  // from `captureBatchDuration` and the line shape, not a device measurement —
  // `tasks/T034-data-collection.md` §8 asks for the measured MB/h.
  static const int captureMaxBytes = 256 * 1024 * 1024;

  // Longer than the journal's 7 days: the journal is a rolling record of what
  // just happened, a corpus is worked on over weeks.
  static const Duration captureRetention = Duration(days: 30);

  // The array window. One row per second holds a second of samples, which is
  // 3 600 rows/h — well under 1 % of `auditMaxEvents` — where one row per
  // sample at 50 Hz would be 180 000 and exhaust both journal bounds fast.
  static const Duration captureBatchDuration = Duration(seconds: 1);

  // Backstop on the array length, for an OS that over-delivers against the
  // requested period: a Pixel 6a measured 83 Hz foregrounded for a configured
  // 50 (L-086). Past this the surplus samples of the window are dropped and
  // the line's `n` says how many were kept.
  static const int captureMaxSamplesPerLine = 128;

  // Capture pins the sampling rate rather than following the power mode: a
  // windowed classifier trained on a corpus whose rate silently drops from 50
  // to 20 Hz with the battery learns the battery, not the activity. The cost
  // is that a capture session is a `normal`-mode session, which is why item 4
  // of the T041 checklist must be measured with capture OFF.
  static const int captureSamplingRate = sensorSamplingRateNormal;

  // Onboarding Configuration (T021)
  static const String onboardingCompleteKey = 'onboarding_complete';

  // Notification Configuration (T025)

  // Notification IDs
  static const int foregroundNotificationId = 888;
  static const int tripStartNotificationId = 100;
  static const int tripStopNotificationId = 101;

  // Notification Channels (Android)
  static const String tripTrackingChannelId = 'autoride_tracking';
  static const String tripTrackingChannelName = 'Trip Tracking';
  static const String tripEventsChannelId = 'autoride_trip_events';
  static const String tripEventsChannelName = 'Trip Events';

  // Notification Texts
  //
  // The foreground service runs for the whole time automatic detection is
  // listening (not just while recording), so its notification has two phases.
  // Kept here rather than inline so both the isolate's initial notification and
  // the live updates pushed by `AutoDetectionController` say the same thing.
  static const String notificationTitleDetecting = 'AutoRide - Auto detection';
  static const String notificationContentDetecting = 'Waiting for a bike trip';
  static const String notificationTitleTrip = 'AutoRide - Trip in progress';

  // Notification Update Intervals
  //
  // Throttles the trip status pushed into the foreground-service notification
  // by `AutoDetectionController`: the recorder's metrics tick once a second,
  // which is far more often than the notification needs to change.
  static const Duration notificationUpdateInterval = Duration(seconds: 5);

  // Legal Documents (T037)
  //
  // Served by GitHub Pages from docs/ on branch develop. privacyPolicyUrl is filed with Google
  // Play (store listing, Data safety form, background-location declaration) and App Store
  // Connect (App Privacy), so changing it means updating those consoles too — see
  // store-metadata/data-safety.md §9 for the full list of places it appears.
  static const String privacyPolicyUrl =
      'https://glandais.github.io/autoride/legal/privacy-policy.html';
  static const String termsOfUseUrl =
      'https://glandais.github.io/autoride/legal/terms-of-service.html';

  // Target of the "OpenStreetMap contributors" attribution shown on every map. The OSM tile
  // usage policy requires the credit to be visible and to link back to this page.
  static const String osmCopyrightUrl =
      'https://www.openstreetmap.org/copyright';
}
