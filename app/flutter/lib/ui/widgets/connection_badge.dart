import 'package:material_ui/material_ui.dart';

import '../../models/connection_phase.dart';
import '../../theme/dock_theme.dart';

/// Connection state indicator: colour plus a text label, so state never relies
/// on colour alone.
class ConnectionBadge extends StatelessWidget {
  const ConnectionBadge({
    super.key,
    required this.phase,
    this.stale = false,
  });

  final ConnectionPhase phase;
  final bool stale;

  Color get _color {
    if (stale) return DockColors.amber;
    return switch (phase) {
      ConnectionPhase.connected => DockColors.mint,
      ConnectionPhase.connecting => DockColors.amber,
      ConnectionPhase.degraded => DockColors.amber,
      ConnectionPhase.disconnected => DockColors.textTertiary,
    };
  }

  String get _label {
    if (stale) return 'Stale';
    return switch (phase) {
      ConnectionPhase.connected => 'Connected',
      ConnectionPhase.connecting => 'Connecting',
      ConnectionPhase.degraded => 'Signal lost',
      ConnectionPhase.disconnected => 'Disconnected',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Connection: $_label',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: _color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(DockRadii.pill),
          border: Border.all(color: _color.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(shape: BoxShape.circle, color: _color),
            ),
            const SizedBox(width: 8),
            Text(
              _label,
              style: DockTextStyles.metaLabel.copyWith(
                color: _color,
                fontSize: 10.5,
                letterSpacing: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
