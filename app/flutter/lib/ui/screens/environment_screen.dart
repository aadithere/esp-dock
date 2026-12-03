import 'package:material_ui/material_ui.dart';

import '../../models/telemetry.dart';
import '../../services/device_connection.dart';
import '../../theme/dock_theme.dart';
import '../format.dart';
import '../widgets/connection_badge.dart';
import '../widgets/dock_card.dart';
import '../widgets/reading_card.dart';

class EnvironmentScreen extends StatelessWidget {
  const EnvironmentScreen({super.key, required this.connection});

  final DeviceConnection connection;

  @override
  Widget build(BuildContext context) {
    final DateTime now = DateTime.now();
    final Telemetry? telemetry = connection.telemetry;
    final bool stale = telemetry?.isStale(now) ?? false;

    ReadingStatus status(bool available) {
      if (!available) return ReadingStatus.unavailable;
      return stale ? ReadingStatus.stale : ReadingStatus.live;
    }

    final MotionSample? motion = telemetry?.motion;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        DockSpacing.screen,
        18,
        DockSpacing.screen,
        MediaQuery.paddingOf(context).bottom + 116,
      ),
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text('ENVIRONMENT', style: DockTextStyles.metaLabel),
                  const SizedBox(height: 8),
                  Text('The room', style: DockTextStyles.title.copyWith(fontSize: 26)),
                ],
              ),
            ),
            ConnectionBadge(phase: connection.phase, stale: stale),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          telemetry == null
              ? 'Readings appear when a detected, calibrated sensor reports over USB.'
              : 'Sampled ${formatAge(telemetry.receivedAt)} · frame #${telemetry.seq}',
          style: DockTextStyles.caption,
        ),
        const SizedBox(height: DockSpacing.section),
        ReadingCard(
          label: 'Temperature',
          value: formatTemperature(telemetry?.temperatureC),
          unit: '°C',
          sensor: 'BMP280 barometer',
          status: status(telemetry?.temperatureC != null),
          detail: telemetry?.temperatureC == null
              ? 'No calibrated temperature sensor detected'
              : 'BMP280 barometer',
        ),
        const SizedBox(height: DockSpacing.gap),
        ReadingCard(
          label: 'Humidity',
          value: formatHumidity(telemetry?.humidityPct),
          unit: '%',
          sensor: 'BMP280 barometer',
          status: status(telemetry?.humidityPct != null),
          detail: telemetry?.humidityPct == null
              ? 'Humidity is not reported by this module'
              : 'Relative humidity near the dock',
        ),
        const SizedBox(height: DockSpacing.gap),
        ReadingCard(
          label: 'Pressure',
          value: formatPressure(telemetry?.pressureHpa),
          unit: 'hPa',
          sensor: 'BMP280 barometer',
          status: status(telemetry?.pressureHpa != null),
          detail: telemetry?.pressureHpa == null
              ? 'No barometer detected'
              : 'Absolute pressure',
        ),
        const SizedBox(height: DockSpacing.gap),
        ReadingCard(
          label: 'Relative elevation',
          value: formatAltitude(telemetry?.altitudeM),
          unit: 'm',
          sensor: 'BMP280 estimate',
          status: status(telemetry?.altitudeM != null),
          detail: telemetry?.altitudeM == null
              ? 'Needs a pressure baseline from calibration'
              : 'Relative to the calibration baseline',
        ),
        const SizedBox(height: DockSpacing.gap),
        ReadingCard(
          label: 'Movement',
          value: motion == null ? '—' : motion.magnitude.toStringAsFixed(2),
          unit: 'g',
          sensor: 'MPU6050 accelerometer',
          status: status(motion != null),
          detail: motion == null
              ? 'No motion sensor detected'
              : motion.shake
                  ? 'Shake detected just now'
                  : 'Tilt ${motion.tiltX.toStringAsFixed(2)}, ${motion.tiltY.toStringAsFixed(2)}',
        ),
        const SizedBox(height: DockSpacing.section),
        const SectionLabel('Placement'),
        DockCard(
          child: Text(
            'Sensor values depend on placement, airflow and calibration. Keep the dock away from '
            'radiators and direct sun, and re-run calibration after moving it.',
            style: DockTextStyles.body.copyWith(fontSize: 13.5),
          ),
        ),
      ],
    );
  }
}
