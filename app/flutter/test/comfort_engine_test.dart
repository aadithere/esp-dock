import 'package:esp_dock/services/comfort_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('no temperature means no score and no invented reading', () {
    final ComfortAssessment assessment = ComfortEngine.assess();
    expect(assessment.band, ComfortBand.unavailable);
    expect(assessment.score, isNull);
    expect(assessment.recommendedTargetC, isNull);
    expect(assessment.isAvailable, isFalse);
  });

  test('a neutral room scores comfortable', () {
    final ComfortAssessment assessment =
        ComfortEngine.assess(temperatureC: 22.5, humidityPct: 46);
    expect(assessment.band, ComfortBand.comfortable);
    expect(assessment.score, greaterThanOrEqualTo(78));
    expect(assessment.recommendedTargetC, 22.5);
  });

  test('a warm room recommends a cooler target', () {
    final ComfortAssessment assessment =
        ComfortEngine.assess(temperatureC: 31, humidityPct: 40);
    expect(assessment.band, ComfortBand.warm);
    expect(assessment.score, lessThan(78));
    expect(assessment.recommendedTargetC, 21.5);
  });

  test('a cool room recommends a warmer target', () {
    final ComfortAssessment assessment = ComfortEngine.assess(temperatureC: 16);
    expect(assessment.band, ComfortBand.cool);
    expect(assessment.recommendedTargetC, 23.0);
  });

  test('high humidity lowers the score without changing the direction', () {
    final ComfortAssessment dry =
        ComfortEngine.assess(temperatureC: 24, humidityPct: 45);
    final ComfortAssessment humid =
        ComfortEngine.assess(temperatureC: 24, humidityPct: 88);
    expect(humid.score!, lessThan(dry.score!));
    expect(dry.band, ComfortBand.comfortable);
  });

  test('stale data is labelled stale but keeps its last score', () {
    final ComfortAssessment fresh = ComfortEngine.assess(temperatureC: 22.5);
    final ComfortAssessment stale =
        ComfortEngine.assess(temperatureC: 22.5, stale: true);
    expect(stale.band, ComfortBand.stale);
    expect(stale.isStale, isTrue);
    expect(stale.score, fresh.score);
  });
}
