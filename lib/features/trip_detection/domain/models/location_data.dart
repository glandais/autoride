import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:geolocator/geolocator.dart';

import '../../../../core/constants/app_constants.dart';

part 'location_data.freezed.dart';

@freezed
sealed class LocationData with _$LocationData {
  const LocationData._(); // Private constructor for custom methods

  const factory LocationData({
    required double latitude,
    required double longitude,
    required double accuracy,
    required double altitude,
    required double speed, // m/s
    required double heading,
    required DateTime timestamp,

    /// Whether [speed] was derived from the displacement since the previous
    /// fix by `GpsSpeedEstimator` (T048) rather than measured by the provider.
    ///
    /// The detectors read both alike, but a derived speed inherits the
    /// accuracy of the pair it came from, and evidence that must rest on a
    /// measurement — `VehicleSpeedWatch` — has to tell them apart even after
    /// the fix has been buffered and handed on (L-122).
    @Default(false) bool speedDerived,
  }) = _LocationData;

  factory LocationData.fromPosition(Position position) {
    return LocationData(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracy: position.accuracy,
      altitude: position.altitude,
      speed: position.speed,
      heading: position.heading,
      timestamp: position.timestamp,
    );
  }
}

// Extension for convenience
extension LocationDataExtensions on LocationData {
  /// Speed in km/h
  double get speedKmh => speed * 3.6;

  /// Whether the provider actually reported a speed with this fix.
  ///
  /// iOS routinely delivers exactly 0 on a fix taken at 19 km/h — 88 % of the
  /// fixes of the 2026-09-03 ride — and a plugin can hand back a negative
  /// sentinel or a NaN. None of those are a measurement of standing still;
  /// they are the absence of a measurement, and [GpsSpeedEstimator] replaces
  /// them with the speed the positions themselves imply (T048, L-087).
  bool get hasReportedSpeed => speed.isFinite && speed > 0;

  /// Whether this fix's speed may be believed at [now], and so is entitled to
  /// vote on trip start.
  ///
  /// One predicate for the three arms of the same question (T048, L-088 and
  /// L-089; T050, L-098), because a caller that checks only one of them is
  /// checking part of a fix:
  ///
  /// * **existence** — [hasReportedSpeed]. A fix carrying no speed measurement
  ///   at all is not a measurement of standing still;
  /// * **accuracy** — a 300 m network fix from Android's cell/wifi ladder
  ///   carries no speed information, whatever number rides along with it;
  /// * **age** — a fix from 34 seconds ago describes where the rider *was*.
  ///
  /// A fix failing any arm must be treated as *no fix at all* rather than as a
  /// fix reporting zero, which is the whole of L-087: the motion-only path
  /// scores up to 1.0, while `speedScore` 0 caps the confidence at 0.60 and
  /// vetoes a real departure.
  ///
  /// The existence arm was missing until T050, and it is the arm that matters
  /// most on iOS. [GpsSpeedEstimator] substitutes a derived speed when it can,
  /// but its own preconditions (a displacement beating the fix's accuracy,
  /// a gap inside `derivedSpeedMinGap … pwr.ui × derivedSpeedMaxGapFactor`)
  /// are not always met — and what came out the other side was a *fresh,
  /// accurate* fix reading exactly 0. On the 2026-09-06 ride that is **155 of
  /// 751 evaluations** during which a departure was arithmetically impossible,
  /// at 20 km/h. This is L-088's Android finding arriving on the other
  /// platform, one derivation short.
  bool speedIsTrustworthyAt(DateTime now) {
    if (!hasReportedSpeed) return false;
    if (!accuracy.isFinite ||
        accuracy > AppConstants.speedTrustMaxAccuracyMeters) {
      return false;
    }
    return now.difference(timestamp).abs() <= AppConstants.speedTrustMaxAge;
  }

  /// Calculate distance to another location in meters
  double distanceTo(LocationData other) {
    return Geolocator.distanceBetween(
      latitude,
      longitude,
      other.latitude,
      other.longitude,
    );
  }
}
