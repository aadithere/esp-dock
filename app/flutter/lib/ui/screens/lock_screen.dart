import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/telemetry.dart';
import '../../services/comfort_engine.dart';
import '../../services/device_connection.dart';
import '../../theme/dock_theme.dart';
import '../format.dart';
import '../widgets/connection_badge.dart';
import '../widgets/dock_card.dart';

/// StandBy-style entry state: large clock, date, ambient summary and link
/// status. It remains legible from across a desk.
class LockScreen extends StatefulWidget {
  const LockScreen({
    super.key,
    required this.connection,
    required this.onUnlock,
    this.reducedMotion = false,
  });

  final DeviceConnection connection;
  final VoidCallback onUnlock;
  final bool reducedMotion;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 18),
  );

  Timer? _clock;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    if (!widget.reducedMotion) _ambient.repeat();
  }

  @override
  void didUpdateWidget(covariant LockScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reducedMotion && _ambient.isAnimating) {
      _ambient.stop();
    } else if (!widget.reducedMotion && !_ambient.isAnimating) {
      _ambient.repeat();
    }
  }

  @override
  void dispose() {
    _clock?.cancel();
    _ambient.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Telemetry? telemetry = widget.connection.telemetry;
    final bool stale = telemetry?.isStale(_now) ?? false;
    final ComfortAssessment comfort = ComfortEngine.assess(
      temperatureC: telemetry?.temperatureC,
      humidityPct: telemetry?.humidityPct,
      stale: telemetry != null && stale,
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onUnlock,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          IgnorePointer(child: _ambientLayer()),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const Text('ESP DOCK', style: DockTextStyles.metaLabel),
                      const Spacer(),
                      ConnectionBadge(
                        phase: widget.connection.phase,
                        stale: stale,
                      ),
                    ],
                  ),
                  const Spacer(flex: 2),
                  Text(formatClock(_now), style: DockTextStyles.clock),
                  const SizedBox(height: 6),
                  Text(
                    formatDate(_now),
                    style: DockTextStyles.body.copyWith(
                      color: DockColors.textSecondary,
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(height: 34),
                  _AmbientSummary(comfort: comfort, telemetry: telemetry),
                  const Spacer(flex: 3),
                  Center(
                    child: FilledButton.icon(
                      onPressed: widget.onUnlock,
                      icon: const Icon(Icons.lock_open_rounded, size: 19),
                      label: const Text('Open dock'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: Text(
                      'Offline by design · USB only',
                      style: DockTextStyles.caption.copyWith(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ambientLayer() {
    if (widget.reducedMotion) return const SizedBox.shrink();
    return AnimatedBuilder(
      animation: _ambient,
      builder: (BuildContext context, Widget? child) {
        final double t = _ambient.value * math.pi * 2;
        return Stack(
          children: <Widget>[
            Align(
              alignment: Alignment(0.6 + math.cos(t) * 0.12, -0.55 + math.sin(t) * 0.08),
              child: child,
            ),
            Align(
              alignment: Alignment(-0.7 + math.sin(t) * 0.1, 0.65 + math.cos(t) * 0.07),
              child: Transform.scale(scale: 0.75, child: child),
            ),
          ],
        );
      },
      child: Container(
        width: 380,
        height: 380,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: <Color>[
              DockColors.accent.withValues(alpha: 0.16),
              DockColors.violet.withValues(alpha: 0.07),
              Colors.transparent,
            ],
          ),
        ),
      ),
    );
  }
}

class _AmbientSummary extends StatelessWidget {
  const _AmbientSummary({required this.comfort, required this.telemetry});

  final ComfortAssessment comfort;
  final Telemetry? telemetry;

  @override
  Widget build(BuildContext context) {
    final String temperature = formatTemperature(telemetry?.temperatureC);
    return DockCard(
      blur: true,
      semanticLabel:
          'Room ${telemetry?.temperatureC == null ? 'temperature unavailable' : '$temperature, ${comfort.band.label}'}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(temperature, style: DockTextStyles.reading),
              const SizedBox(width: 10),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(comfort.band.label, style: DockTextStyles.body),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            telemetry == null
                ? 'Connect the dock to see the room.'
                : 'Updated ${formatAge(telemetry!.receivedAt)}',
            style: DockTextStyles.caption,
          ),
        ],
      ),
    );
  }
}
