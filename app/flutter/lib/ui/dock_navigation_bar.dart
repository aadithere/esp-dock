import 'package:material_ui/material_ui.dart';

import '../theme/dock_theme.dart';
import 'widgets/dock_card.dart';

class DockDestination {
  const DockDestination(this.icon, this.label);

  final IconData icon;
  final String label;
}

const List<DockDestination> dockDestinations = <DockDestination>[
  DockDestination(Icons.home_rounded, 'Home'),
  DockDestination(Icons.face_rounded, 'Bot'),
  DockDestination(Icons.thermostat_rounded, 'Room'),
  DockDestination(Icons.favorite_rounded, 'Body'),
  DockDestination(Icons.tune_rounded, 'Settings'),
];

/// Single floating glass control layer. The rest of the UI stays calmer so
/// telemetry never competes with the chrome.
class DockNavigationBar extends StatelessWidget {
  const DockNavigationBar({
    super.key,
    required this.index,
    required this.onSelect,
  });

  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: DockCard(
        blur: true,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Row(
          children: <Widget>[
            for (int i = 0; i < dockDestinations.length; i++)
              Expanded(
                child: _NavItem(
                  destination: dockDestinations[i],
                  selected: i == index,
                  onTap: () => onSelect(i),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final DockDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = selected ? DockColors.accent : DockColors.textTertiary;
    return Semantics(
      selected: selected,
      button: true,
      label: destination.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(DockRadii.tile),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? DockColors.accent.withValues(alpha: 0.12) : Colors.transparent,
            borderRadius: BorderRadius.circular(DockRadii.tile),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(destination.icon, size: 22, color: color),
              const SizedBox(height: 4),
              Text(
                destination.label,
                style: DockTextStyles.metaLabel.copyWith(
                  color: color,
                  fontSize: 9,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
