import 'package:material_ui/material_ui.dart';

import '../../models/connection_phase.dart';
import '../../models/telemetry.dart';
import '../../services/device_connection.dart';
import '../../theme/dock_theme.dart';
import '../bot/bot_face.dart';
import '../format.dart';
import '../widgets/connection_badge.dart';
import '../widgets/dock_card.dart';

class BotScreen extends StatelessWidget {
  const BotScreen({
    super.key,
    required this.connection,
    this.reducedMotion = false,
  });

  final DeviceConnection connection;
  final bool reducedMotion;

  @override
  Widget build(BuildContext context) {
    final DateTime now = DateTime.now();
    final Telemetry? telemetry = connection.telemetry;
    final bool stale = telemetry?.isStale(now) ?? false;
    final MotionSample? motion = telemetry?.motion;

    final BotMood mood;
    if (!connection.isConnected || telemetry == null || stale) {
      mood = BotMood.sleepy;
    } else if (motion?.shake ?? false) {
      mood = BotMood.delighted;
    } else if (connection.phase == ConnectionPhase.connected) {
      mood = BotMood.awake;
    } else {
      mood = BotMood.idle;
    }

    final Offset gaze = motion == null
        ? Offset.zero
        : Offset(motion.tiltX, motion.tiltY);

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
                  const Text('COMPANION', style: DockTextStyles.metaLabel),
                  const SizedBox(height: 8),
                  Text(mood.label, style: DockTextStyles.title.copyWith(fontSize: 26)),
                ],
              ),
            ),
            ConnectionBadge(phase: connection.phase, stale: stale),
          ],
        ),
        const SizedBox(height: DockSpacing.section),
        Semantics(
          label: 'Companion state: ${mood.label}',
          child: ExcludeSemantics(
            child: AspectRatio(
              aspectRatio: 1.05,
              child: BotFace(
                mood: mood,
                gaze: gaze,
                reducedMotion: reducedMotion,
              ),
            ),
          ),
        ),
        const SizedBox(height: DockSpacing.section),
        DockCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                switch (mood) {
                  BotMood.delighted => 'That was a good shake.',
                  BotMood.awake => 'Watching the room with you.',
                  BotMood.idle => 'Listening, but the signal is unsteady.',
                  BotMood.sleepy => 'Asleep until the dock reports fresh data.',
                },
                style: DockTextStyles.body.copyWith(color: DockColors.textPrimary),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _BotStat(
                      label: 'Tilt',
                      value: motion == null
                          ? '—'
                          : '${motion.tiltX.toStringAsFixed(2)}, ${motion.tiltY.toStringAsFixed(2)}',
                    ),
                  ),
                  Expanded(
                    child: _BotStat(
                      label: 'Motion',
                      value: motion == null
                          ? '—'
                          : motion.shake
                              ? 'Shake'
                              : 'Still',
                    ),
                  ),
                  Expanded(
                    child: _BotStat(
                      label: 'Updated',
                      value: telemetry == null ? '—' : formatAge(telemetry.receivedAt),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: DockSpacing.gap),
        DockCard(
          child: Row(
            children: <Widget>[
              const Icon(Icons.motion_photos_on_outlined, size: 18, color: DockColors.textTertiary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  reducedMotion
                      ? 'Reduced motion is on: the face holds still and state changes appear as '
                          'labels instead of animation.'
                      : 'Tilt the dock to move the gaze. Shake it for a short reaction; reduced motion '
                          'replaces both with a state change.',
                  style: DockTextStyles.caption,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BotStat extends StatelessWidget {
  const _BotStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label.toUpperCase(), style: DockTextStyles.metaLabel.copyWith(fontSize: 9.5)),
        const SizedBox(height: 6),
        Text(value, style: DockTextStyles.body.copyWith(color: DockColors.textPrimary, fontSize: 14)),
      ],
    );
  }
}
