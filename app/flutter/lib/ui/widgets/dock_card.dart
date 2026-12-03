import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../theme/dock_theme.dart';

/// Translucent charcoal surface with a hairline border. Blur is opt-in and
/// reserved for floating layers: telemetry surfaces stay calmer underneath.
class DockCard extends StatelessWidget {
  const DockCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(DockSpacing.card),
    this.blur = false,
    this.tint,
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool blur;
  final Color? tint;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final Color base = tint ?? DockColors.surface;
    final BorderRadius radius = BorderRadius.circular(DockRadii.card);

    final Widget surface = Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: DockColors.hairline),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              base.withValues(alpha: 0.94),
              DockColors.surfaceMuted.withValues(alpha: 0.90),
            ],
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: DockColors.shadow.withValues(alpha: 0.55),
              blurRadius: 28,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );

    final Widget clipped = ClipRRect(
      borderRadius: radius,
      child: blur
          ? BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: surface,
            )
          : surface,
    );

    if (semanticLabel == null) return clipped;
    return Semantics(container: true, label: semanticLabel, child: clipped);
  }
}

/// Small uppercase section label used above groups of cards.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Row(
        children: <Widget>[
          Expanded(child: Text(text.toUpperCase(), style: DockTextStyles.metaLabel)),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class DockPill extends StatelessWidget {
  const DockPill({
    super.key,
    required this.label,
    this.color = DockColors.textSecondary,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(DockRadii.pill),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: DockTextStyles.metaLabel.copyWith(
              color: color,
              letterSpacing: 1.1,
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );
  }
}
