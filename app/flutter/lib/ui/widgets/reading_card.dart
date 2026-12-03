import 'package:material_ui/material_ui.dart';

import '../../theme/dock_theme.dart';
import 'dock_card.dart';

enum ReadingStatus { live, stale, unavailable }

/// A single sensor reading with an explicit freshness state. Unavailable
/// sensors show a dash and a reason instead of a placeholder number.
class ReadingCard extends StatelessWidget {
  const ReadingCard({
    super.key,
    required this.label,
    required this.value,
    required this.sensor,
    required this.status,
    this.unit,
    this.detail,
  });

  final String label;
  final String value;
  final String sensor;
  final ReadingStatus status;
  final String? unit;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final (Color color, String statusLabel) = switch (status) {
      ReadingStatus.live => (DockColors.mint, 'Live'),
      ReadingStatus.stale => (DockColors.amber, 'Stale'),
      ReadingStatus.unavailable => (DockColors.textTertiary, 'Unavailable'),
    };

    return DockCard(
      semanticLabel: '$label: $value ${unit ?? ''} ${statusLabel.toLowerCase()}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: Text(label.toUpperCase(), style: DockTextStyles.metaLabel)),
              DockPill(label: statusLabel, color: color),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Text(value, style: DockTextStyles.reading),
              if (unit != null) ...<Widget>[
                const SizedBox(width: 6),
                Text(unit!, style: DockTextStyles.caption),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            detail ?? sensor,
            style: DockTextStyles.caption,
          ),
        ],
      ),
    );
  }
}
