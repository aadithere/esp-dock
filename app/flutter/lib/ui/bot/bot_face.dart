import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/dock_theme.dart';

enum BotMood {
  sleepy,
  idle,
  awake,
  delighted;

  String get label => switch (this) {
        BotMood.sleepy => 'Sleeping',
        BotMood.idle => 'Listening',
        BotMood.awake => 'Awake',
        BotMood.delighted => 'Delighted',
      };
}

/// The companion's vector face. Decorative motion is kept out of the
/// accessibility tree; the parent exposes a single state label.
class BotFace extends StatefulWidget {
  const BotFace({
    super.key,
    required this.mood,
    this.gaze = Offset.zero,
    this.reducedMotion = false,
  });

  final BotMood mood;

  /// Normalised -1..1 gaze offset derived from device tilt.
  final Offset gaze;
  final bool reducedMotion;

  @override
  State<BotFace> createState() => _BotFaceState();
}

class _BotFaceState extends State<BotFace> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 5200),
  );

  @override
  void initState() {
    super.initState();
    if (widget.reducedMotion) {
      _controller.value = 0.3;
    } else {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant BotFace oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reducedMotion && _controller.isAnimating) {
      _controller.stop();
      _controller.value = 0.3;
    } else if (!widget.reducedMotion && !_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double get _openness {
    final double v = _controller.value;
    double blinkWindow(double at) {
      final double distance = (v - at).abs();
      return (1 - distance / 0.038).clamp(0.0, 1.0);
    }

    final double blink = math.max(blinkWindow(0.12), blinkWindow(0.47));
    double openness = 1 - blink * 0.94;
    if (widget.mood == BotMood.sleepy) openness = math.min(openness, 0.45);
    return openness.clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, _) {
          final double bob = widget.reducedMotion ? 0 : math.sin(_controller.value * math.pi * 2) * 3.2;
          final double glow = widget.mood == BotMood.sleepy ? 0.35 : 0.65 + 0.35 * math.sin(_controller.value * math.pi * 2).abs();
          return CustomPaint(
            painter: _BotFacePainter(
              mood: widget.mood,
              gaze: widget.gaze,
              openness: _openness,
              bob: bob,
              glow: glow,
            ),
            size: Size.infinite,
          );
        },
      ),
    );
  }
}

class _BotFacePainter extends CustomPainter {
  _BotFacePainter({
    required this.mood,
    required this.gaze,
    required this.openness,
    required this.bob,
    required this.glow,
  });

  final BotMood mood;
  final Offset gaze;
  final double openness;
  final double bob;
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2 + bob);
    final double faceWidth = math.min(size.width * 0.76, size.height * 0.82);
    final double faceHeight = faceWidth * 0.86;

    final double glowRadius = faceWidth * 0.82;
    canvas.drawCircle(
      center,
      glowRadius,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            DockColors.accent.withValues(alpha: 0.20 * glow),
            DockColors.violet.withValues(alpha: 0.08 * glow),
            Colors.transparent,
          ],
          stops: const <double>[0, 0.55, 1],
        ).createShader(Rect.fromCircle(center: center, radius: glowRadius)),
    );

    final RRect head = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: faceWidth, height: faceHeight),
      Radius.circular(faceHeight * 0.36),
    );

    canvas.drawRRect(
      head,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[DockColors.surfaceStrong, DockColors.surfaceMuted],
        ).createShader(head.outerRect),
    );
    canvas.drawRRect(
      head,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = DockColors.hairlineStrong,
    );

    final double eyeY = center.dy - faceHeight * 0.10;
    final double eyeSpread = faceWidth * 0.19;
    final double eyeWidth = faceWidth * 0.115;
    final double eyeHeight = faceHeight * 0.26 * openness;

    final Paint eyePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[DockColors.textPrimary, DockColors.accent],
      ).createShader(Rect.fromCenter(center: Offset(center.dx, eyeY), width: faceWidth, height: eyeHeight));

    final Offset clampedGaze = Offset(
      gaze.dx.clamp(-1.0, 1.0) * eyeSpread * 0.22,
      gaze.dy.clamp(-1.0, 1.0) * faceHeight * 0.05,
    );

    for (final double dx in <double>[-eyeSpread, eyeSpread]) {
      final Offset eyeCenter = Offset(center.dx + dx + clampedGaze.dx, eyeY + clampedGaze.dy);
      if (mood == BotMood.sleepy && openness < 0.5) {
        // Closed, curved lids instead of a squashed pupil.
        final Path lid = Path()
          ..moveTo(eyeCenter.dx - eyeWidth * 1.1, eyeCenter.dy)
          ..quadraticBezierTo(
            eyeCenter.dx,
            eyeCenter.dy + eyeHeight * 0.45,
            eyeCenter.dx + eyeWidth * 1.1,
            eyeCenter.dy,
          );
        canvas.drawPath(
          lid,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round
            ..color = DockColors.textSecondary,
        );
        continue;
      }

      final RRect eye = RRect.fromRectAndRadius(
        Rect.fromCenter(center: eyeCenter, width: eyeWidth, height: math.max(3, eyeHeight)),
        Radius.circular(eyeWidth * 0.58),
      );
      canvas.drawRRect(eye, eyePaint);
      canvas.drawCircle(
        Offset(eyeCenter.dx - eyeWidth * 0.16, eyeCenter.dy - eyeHeight * 0.22),
        eyeWidth * 0.13,
        Paint()..color = DockColors.surface.withValues(alpha: 0.55),
      );
    }

    final double mouthY = center.dy + faceHeight * 0.22;
    final double mouthWidth = faceWidth * 0.22;
    final Path mouth = Path();
    final Paint mouthPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..color = DockColors.accent.withValues(alpha: 0.85);

    switch (mood) {
      case BotMood.delighted:
        mouth
          ..moveTo(center.dx - mouthWidth * 0.7, mouthY - 2)
          ..quadraticBezierTo(center.dx, mouthY + mouthWidth * 0.55, center.dx + mouthWidth * 0.7, mouthY - 2);
        canvas.drawPath(mouth, mouthPaint);
      case BotMood.sleepy:
        mouth
          ..moveTo(center.dx - mouthWidth * 0.35, mouthY)
          ..lineTo(center.dx + mouthWidth * 0.35, mouthY);
        canvas.drawPath(mouth, mouthPaint);
      case BotMood.awake:
      case BotMood.idle:
        mouth
          ..moveTo(center.dx - mouthWidth * 0.55, mouthY)
          ..quadraticBezierTo(center.dx, mouthY + mouthWidth * 0.3, center.dx + mouthWidth * 0.55, mouthY);
        canvas.drawPath(mouth, mouthPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _BotFacePainter oldDelegate) =>
      oldDelegate.mood != mood ||
      oldDelegate.gaze != gaze ||
      oldDelegate.openness != openness ||
      oldDelegate.bob != bob ||
      oldDelegate.glow != glow;
}
