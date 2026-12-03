import 'dart:math' as math;

/// Why a room feels the way it does. Never derived from invented readings.
enum ComfortBand {
  unavailable,
  cool,
  comfortable,
  warm,
  stale;

  String get label => switch (this) {
        ComfortBand.unavailable => 'Waiting for a sensor',
        ComfortBand.cool => 'On the cool side',
        ComfortBand.comfortable => 'Comfortable',
        ComfortBand.warm => 'Warmer than ideal',
        ComfortBand.stale => 'Last known comfort',
      };
}

class ComfortAssessment {
  const ComfortAssessment({
    required this.band,
    required this.score,
    required this.headline,
    required this.detail,
    required this.recommendedTargetC,
    required this.isStale,
  });

  /// 0-100, or null when no temperature reading exists.
  final int? score;
  final ComfortBand band;
  final String headline;
  final String detail;
  final double? recommendedTargetC;
  final bool isStale;

  bool get isAvailable => band != ComfortBand.unavailable;
}

/// Deterministic comfort model: a pure function over real readings plus
/// freshness, so tests can pin every state.
abstract final class ComfortEngine {
  static const double neutralC = 22.5;

  static ComfortAssessment assess({
    double? temperatureC,
    double? humidityPct,
    bool stale = false,
  }) {
    if (temperatureC == null) {
      return const ComfortAssessment(
        band: ComfortBand.unavailable,
        score: null,
        headline: 'No temperature yet',
        detail: 'Connect the dock and detect a calibrated BMP280 to see room comfort.',
        recommendedTargetC: null,
        isStale: false,
      );
    }

    final double deviation = (temperatureC - neutralC).abs();
    double score = 100 - deviation * 9;

    if (humidityPct != null) {
      final double humidityDeviation = (humidityPct - 50).abs();
      score -= math.min(humidityDeviation * 0.6, 20);
    }
    final int rounded = score.round().clamp(0, 100);

    final ComfortBand band;
    if (rounded >= 78) {
      band = ComfortBand.comfortable;
    } else if (temperatureC < neutralC) {
      band = ComfortBand.cool;
    } else {
      band = ComfortBand.warm;
    }

    final String headline = switch (band) {
      ComfortBand.comfortable => 'This room is comfortable',
      ComfortBand.cool => 'A little cool in here',
      ComfortBand.warm => 'Getting warm in here',
      _ => 'Room comfort',
    };

    final String detail = switch (band) {
      ComfortBand.comfortable => 'Nothing to adjust. Settle in.',
      ComfortBand.cool => 'Try ${_formatTarget(23.0)} on the AC, or add a layer.',
      ComfortBand.warm => 'Try ${_formatTarget(21.5)} on the AC, or open a window.',
      _ => 'Room comfort',
    };

    return ComfortAssessment(
      band: stale ? ComfortBand.stale : band,
      score: rounded,
      headline: headline,
      detail: detail,
      recommendedTargetC: band == ComfortBand.cool
          ? 23.0
          : band == ComfortBand.warm
              ? 21.5
              : neutralC,
      isStale: stale,
    );
  }

  static String _formatTarget(double value) => '${value.toStringAsFixed(1)}°';
}
