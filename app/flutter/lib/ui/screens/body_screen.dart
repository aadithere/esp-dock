import 'package:material_ui/material_ui.dart';

import '../../models/telemetry.dart';
import '../../services/device_connection.dart';
import '../../theme/dock_theme.dart';
import '../widgets/dock_card.dart';
import '../widgets/reading_card.dart';

/// Optional wellness readings. Heart rate is never presented as a medical
/// measurement and stays unavailable until contact quality is reported.
class BodyScreen extends StatelessWidget {
  const BodyScreen({super.key, required this.connection});

  final DeviceConnection connection;

  @override
  Widget build(BuildContext context) {
    final Telemetry? telemetry = connection.telemetry;
    final bool sensorPresent = connection.device?.sensors.max30102 ?? false;
    final int? bpm = telemetry?.heartRateBpm;
    final ReadingStatus status =
        bpm != null ? ReadingStatus.live : ReadingStatus.unavailable;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        DockSpacing.screen,
        18,
        DockSpacing.screen,
        MediaQuery.paddingOf(context).bottom + 116,
      ),
      children: <Widget>[
        const Text('BODY', style: DockTextStyles.metaLabel),
        const SizedBox(height: 8),
        Text('Wellness', style: DockTextStyles.title.copyWith(fontSize: 26)),
        const SizedBox(height: 10),
        Text(
          sensorPresent
              ? 'Contact readings are wellness information only.'
              : 'The optional MAX30102 pulse sensor is not detected.',
          style: DockTextStyles.caption,
        ),
        const SizedBox(height: DockSpacing.section),
        ReadingCard(
          label: 'Heart rate',
          value: bpm?.toString() ?? '—',
          unit: 'bpm',
          sensor: 'MAX30102 pulse sensor',
          status: status,
          detail: bpm != null
              ? 'Single optical estimate · contact quality unverified'
              : sensorPresent
                  ? 'Waiting for steady finger contact'
                  : 'Optional sensor not installed',
        ),
        const SizedBox(height: DockSpacing.gap),
        DockCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Expanded(child: Text('CONTACT QUALITY', style: DockTextStyles.metaLabel)),
                  DockPill(
                    label: bpm == null ? 'No contact' : 'Unverified',
                    color: bpm == null ? DockColors.textTertiary : DockColors.amber,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                bpm == null
                    ? 'Rest a finger on the sensor and keep still. Values only appear when the '
                        'firmware can measure a stable signal.'
                    : 'The firmware filtered a recent optical signal. Movement, ambient light and '
                        'skin contact can all distort this value.',
                style: DockTextStyles.body.copyWith(fontSize: 13.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: DockSpacing.gap),
        DockCard(
          tint: DockColors.surfaceStrong,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Icon(Icons.info_outline_rounded, size: 18, color: DockColors.amber),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Not a medical device. Heart rate here is optional wellness data and must not be '
                  'used for diagnosis or treatment decisions.',
                  style: DockTextStyles.body.copyWith(fontSize: 13.5),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
