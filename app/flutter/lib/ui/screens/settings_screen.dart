import 'package:material_ui/material_ui.dart';

import '../../models/device_info.dart';
import '../../services/device_connection.dart';
import '../../services/dock_settings.dart';
import '../../theme/dock_theme.dart';
import '../format.dart';
import '../widgets/connection_badge.dart';
import '../widgets/dock_card.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.connection,
    required this.settings,
  });

  final DeviceConnection connection;
  final DockSettings settings;

  Future<void> _calibrate(BuildContext context) async {
    final bool acknowledged = await connection.requestCalibration();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            acknowledged
                ? 'The dock accepted the calibration request.'
                : 'Calibration was not acknowledged. Check the USB link.',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final DeviceInfo? device = connection.device;
    final SensorAvailability sensors = device?.sensors ?? SensorAvailability.none;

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
                  const Text('SETTINGS', style: DockTextStyles.metaLabel),
                  const SizedBox(height: 8),
                  Text('Dock', style: DockTextStyles.title.copyWith(fontSize: 26)),
                ],
              ),
            ),
            ConnectionBadge(phase: connection.phase),
          ],
        ),
        const SizedBox(height: DockSpacing.section),
        const SectionLabel('Connection'),
        DockCard(
          child: Column(
            children: <Widget>[
              _InfoRow(label: 'State', value: connection.statusLabel),
              _InfoRow(
                label: 'USB link',
                value: connection.linkDescription ?? 'Not attached',
              ),
              _InfoRow(
                label: 'Last data',
                value: connection.telemetry == null
                    ? 'Never'
                    : formatAge(connection.telemetry!.receivedAt),
              ),
              _InfoRow(
                label: 'Heartbeat',
                value: connection.lastHeartbeatAt == null
                    ? '—'
                    : formatAge(connection.lastHeartbeatAt),
                last: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: DockSpacing.section),
        const SectionLabel('Device'),
        DockCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _InfoRow(label: 'Identifier', value: device?.deviceId ?? '—'),
              _InfoRow(label: 'Firmware', value: device?.firmware ?? '—'),
              _InfoRow(
                label: 'Protocol',
                value: device == null ? 'v1 expected' : 'v${device.protocolVersion}',
              ),
              const SizedBox(height: 14),
              Text('SENSORS DETECTED', style: DockTextStyles.metaLabel.copyWith(fontSize: 9.5)),
              const SizedBox(height: 10),
              if (!sensors.hasAny)
                const Text(
                  'No sensor modules reported. The firmware keeps sampling safely and '
                  'sends null readings.',
                  style: DockTextStyles.caption,
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final String label in sensors.detectedLabels)
                      DockPill(label: label, color: DockColors.mint, icon: Icons.check_rounded),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: DockSpacing.section),
        const SectionLabel('Calibration'),
        DockCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Calibration establishes the pressure baseline used for relative elevation and '
                'resets the motion filter. Sensor cards stay unavailable until their module is '
                'detected and calibrated.',
                style: DockTextStyles.body.copyWith(fontSize: 13.5),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: connection.isConnected && !connection.isCalibrating
                      ? () => _calibrate(context)
                      : null,
                  icon: connection.isCalibrating
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.tune_rounded, size: 18),
                  label: Text(connection.isCalibrating ? 'Calibrating…' : 'Request calibration'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: DockSpacing.section),
        const SectionLabel('Accessibility'),
        DockCard(
          padding: EdgeInsets.zero,
          child: SwitchListTile.adaptive(
            value: settings.reducedMotion,
            onChanged: settings.setReducedMotion,
            title: Text('Reduce motion', style: DockTextStyles.body.copyWith(color: DockColors.textPrimary)),
            subtitle: const Text(
              'Replaces ambient animation, gaze movement and shake reactions with state changes.',
              style: DockTextStyles.caption,
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          ),
        ),
        const SizedBox(height: DockSpacing.section),
        const SectionLabel('Diagnostics'),
        DockCard(
          padding: EdgeInsets.zero,
          child: Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
              title: Text('Technical detail', style: DockTextStyles.body.copyWith(color: DockColors.textPrimary)),
              subtitle: Text(
                connection.lastError == null ? 'No protocol errors this session' : connection.lastError!.message,
                style: DockTextStyles.caption,
              ),
              children: <Widget>[
                _InfoRow(label: 'Error code', value: connection.lastError?.code ?? 'none'),
                _InfoRow(label: 'Malformed lines', value: '${connection.malformedLineCount}'),
                _InfoRow(
                  label: 'Telemetry frame',
                  value: connection.telemetry == null ? '—' : '#${connection.telemetry!.seq}',
                  last: true,
                ),
                const SizedBox(height: 14),
                const Text(
                  'Messages are newline-delimited UTF-8 JSON. Malformed lines are reported and '
                  'skipped; the link stays open. Nothing leaves the phone over the network.',
                  style: DockTextStyles.caption,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: DockSpacing.section),
        Center(
          child: Text(
            'ESP Dock · offline-first',
            style: DockTextStyles.caption.copyWith(fontSize: 12),
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.last = false});

  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 118,
            child: Text(label, style: DockTextStyles.caption),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: DockTextStyles.body.copyWith(color: DockColors.textPrimary, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
