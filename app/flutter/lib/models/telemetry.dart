import 'dart:math' as math;

/// Motion sample reported by the MPU6050, in g.
class MotionSample {
  const MotionSample({
    required this.x,
    required this.y,
    required this.z,
    required this.shake,
  });

  final double x;
  final double y;
  final double z;
  final bool shake;

  /// Normalised tilt in the range -1..1, used to steer the companion's gaze.
  double get tiltX => (x / 1.0).clamp(-1.0, 1.0);
  double get tiltY => (y / 1.0).clamp(-1.0, 1.0);
  double get magnitude => math.sqrt(x * x + y * y + z * z);

  static MotionSample? fromJson(Object? value) {
    if (value is! Map) return null;
    final Object? x = value['x'];
    final Object? y = value['y'];
    final Object? z = value['z'];
    if (x is! num || y is! num || z is! num) return null;
    return MotionSample(
      x: x.toDouble(),
      y: y.toDouble(),
      z: z.toDouble(),
      shake: value['shake'] == true,
    );
  }
}

/// A decoded telemetry frame. Unavailable readings stay `null`; the app never
/// invents a value for a sensor that did not report one.
class Telemetry {
  const Telemetry({
    required this.seq,
    required this.deviceUptimeMs,
    required this.receivedAt,
    this.temperatureC,
    this.humidityPct,
    this.pressureHpa,
    this.altitudeM,
    this.heartRateBpm,
    this.motion,
  });

  final int seq;
  final int deviceUptimeMs;
  final DateTime receivedAt;

  final double? temperatureC;
  final double? humidityPct;
  final double? pressureHpa;
  final double? altitudeM;
  final int? heartRateBpm;
  final MotionSample? motion;

  Telemetry copyWith({DateTime? receivedAt}) => Telemetry(
        seq: seq,
        deviceUptimeMs: deviceUptimeMs,
        receivedAt: receivedAt ?? this.receivedAt,
        temperatureC: temperatureC,
        humidityPct: humidityPct,
        pressureHpa: pressureHpa,
        altitudeM: altitudeM,
        heartRateBpm: heartRateBpm,
        motion: motion,
      );

  Duration ageFrom(DateTime now) => now.difference(receivedAt);

  /// Telemetry older than this is shown as stale rather than as a live value.
  static const Duration staleAfter = Duration(seconds: 6);

  bool isStale(DateTime now) => ageFrom(now) > staleAfter;
}
