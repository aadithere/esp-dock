import 'package:material_ui/material_ui.dart';

import '../../models/connection_phase.dart';
import '../../models/telemetry.dart';
import '../../services/comfort_engine.dart';
import '../../services/device_connection.dart';
import '../../theme/dock_theme.dart';
import '../format.dart';
import '../widgets/connection_badge.dart';
import '../widgets/dock_card.dart';
import '../widgets/reading_card.dart';

/// One environmental story per screen: comfort, its cause, and the one control
/// that would act on it once hardware exists.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.connection,
    required this.onOpenBot,
    required this.onOpenEnvironment,
    required this.onLock,
  });

  final DeviceConnection connection;
  final VoidCallback onOpenBot;
  final VoidCallback onOpenEnvironment;
  final VoidCallback onLock;

  @override
  Widget build(BuildContext context) {
    final DateTime now = DateTime.now();
    final Telemetry? telemetry = connection.telemetry;
    final bool stale = telemetry?.isStale(now) ?? false;
    final ComfortAssessment comfort = ComfortEngine.assess(
      temperatureC: telemetry?.temperatureC,
      humidityPct: telemetry?.humidityPct,
      stale: telemetry != null && stale,
    );

    return ListView(
      padding: EdgeInsets.fromLTRB(
        DockSpacing.screen,
        18,
        DockSpacing.screen,
        MediaQuery.paddingOf(context).bottom + 116,
      ),
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text('HOME', style: DockTextStyles.metaLabel),
                  const SizedBox(height: 8),
                  Text(greeting(now), style: DockTextStyles.title.copyWith(fontSize: 26)),
                ],
              ),
            ),
            IconButton(
              onPressed: onLock,
              tooltip: 'Lock screen',
              icon: const Icon(Icons.lock_outline_rounded),
              color: DockColors.textSecondary,
            ),
            const SizedBox(width: 4),
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: ConnectionBadge(phase: connection.phase, stale: stale),
            ),
          ],
        ),
        const SizedBox(height: DockSpacing.section),
        _ComfortCard(comfort: comfort, telemetry: telemetry),
        const SizedBox(height: DockSpacing.gap),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: ReadingCard(
                label: 'Humidity',
                value: formatHumidity(telemetry?.humidityPct),
                unit: '%',
                sensor: 'BMP280',
                status: telemetry?.humidityPct == null
                    ? ReadingStatus.unavailable
                    : stale
                        ? ReadingStatus.stale
                        : ReadingStatus.live,
              ),
            ),
            const SizedBox(width: DockSpacing.gap),
            Expanded(
              child: ReadingCard(
                label: 'Pressure',
                value: formatPressure(telemetry?.pressureHpa),
                unit: 'hPa',
                sensor: 'BMP280',
                status: telemetry?.pressureHpa == null
                    ? ReadingStatus.unavailable
                    : stale
                        ? ReadingStatus.stale
                        : ReadingStatus.live,
              ),
            ),
          ],
        ),
        const SizedBox(height: DockSpacing.section),
        SectionLabel('Device', trailing: TextButton(onPressed: onOpenEnvironment, child: const Text('Room'))),
        _DeviceCard(connection: connection),
        const SizedBox(height: DockSpacing.gap),
        _CompanionCard(connection: connection, onOpenBot: onOpenBot),
      ],
    );
  }
}

class _ComfortCard extends StatelessWidget {
  const _ComfortCard({required this.comfort, required this.telemetry});

  final ComfortAssessment comfort;
  final Telemetry? telemetry;

  Color get _accent {
    return switch (comfort.band) {
      ComfortBand.comfortable => DockColors.mint,
      ComfortBand.cool => DockColors.accent,
      ComfortBand.warm => DockColors.amber,
      ComfortBand.stale => DockColors.amber,
      ComfortBand.unavailable => DockColors.textTertiary,
    };
  }

  @override
  Widget build(BuildContext context) {
    return DockCard(
      semanticLabel:
          '${comfort.headline}. ${comfort.score == null ? 'No score yet' : 'Comfort score ${comfort.score} of 100'}.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              _ComfortDial(score: comfort.score, color: _accent),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(comfort.headline, style: DockTextStyles.title),
                    const SizedBox(height: 6),
                    Text(comfort.detail, style: DockTextStyles.body),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: DockColors.surfaceMuted.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(DockRadii.tile),
              border: Border.all(color: DockColors.hairline),
            ),
            child: Row(
              children: <Widget>[
                const Icon(Icons.ac_unit_rounded, size: 18, color: DockColors.textTertiary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    comfort.recommendedTargetC == null
                        ? 'Room air control needs the optional IR blaster'
                        : 'Suggested AC target ${comfort.recommendedTargetC!.toStringAsFixed(1)}°',
                    style: DockTextStyles.body.copyWith(fontSize: 13.5),
                  ),
                ),
                const DockPill(label: 'IR only', color: DockColors.textTertiary),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ComfortDial extends StatelessWidget {
  const _ComfortDial({required this.score, required this.color});

  final int? score;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 104,
      height: 104,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: (score ?? 0) / 100,
              strokeWidth: 7,
              strokeCap: StrokeCap.round,
              backgroundColor: DockColors.hairline,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(score?.toString() ?? '—', style: DockTextStyles.readingSmall),
              Text(
                'COMFORT',
                style: DockTextStyles.metaLabel.copyWith(fontSize: 8.5, letterSpacing: 1.4),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({required this.connection});

  final DeviceConnection connection;

  String get _lastSeen =>
      connection.telemetry == null
          ? 'No telemetry yet'
          : 'Last reading ${formatAge(connection.telemetry!.receivedAt)}';

  @override
  Widget build(BuildContext context) {
    final bool connected = connection.isConnected;
    final bool busy = connection.phase == ConnectionPhase.connecting;

    return DockCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.usb_rounded, color: DockColors.accent, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  connection.device?.deviceId ?? 'USB dock',
                  style: DockTextStyles.title.copyWith(fontSize: 17),
                ),
              ),
              DockPill(
                label: connection.statusLabel,
                color: connected ? DockColors.mint : DockColors.textTertiary,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(_lastSeen, style: DockTextStyles.caption),
          if (connection.lastError != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              connection.lastError!.message,
              style: DockTextStyles.caption.copyWith(color: DockColors.amber),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: FilledButton(
                  onPressed: busy ? null : (connected ? connection.disconnect : connection.connect),
                  child: Text(connected ? 'Disconnect' : 'Connect'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: connected ? () => connection.ping() : null,
                  child: const Text('Ping'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompanionCard extends StatelessWidget {
  const _CompanionCard({required this.connection, required this.onOpenBot});

  final DeviceConnection connection;
  final VoidCallback onOpenBot;

  @override
  Widget build(BuildContext context) {
    final bool awake = connection.isConnected && connection.telemetry != null;
    return DockCard(
      onTap: onOpenBot,
      semanticLabel: 'Open the companion. ${awake ? 'Awake' : 'Sleeping'}.',
      child: Row(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: (awake ? DockColors.accent : DockColors.textTertiary).withValues(alpha: 0.12),
            ),
            child: Icon(
              awake ? Icons.face_rounded : Icons.bedtime_rounded,
              color: awake ? DockColors.accent : DockColors.textTertiary,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Companion', style: DockTextStyles.title.copyWith(fontSize: 17)),
                const SizedBox(height: 3),
                Text(
                  awake
                      ? 'Awake and watching the room.'
                      : 'Sleeping until the dock reports data.',
                  style: DockTextStyles.caption,
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: DockColors.textTertiary),
        ],
      ),
    );
  }
}
