import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Displays a real per-step photograph when `imageUrl` is available, or a
/// refined editorial cookbook line-art illustration for offline reliability.
class StepVisualArt extends StatelessWidget {
  const StepVisualArt({
    super.key,
    required this.motif,
    required this.stepNumber,
    this.imageUrl = '',
    this.accentHex = 0xFFD9C3A8,
    this.aspectRatio = 16 / 7,
  });

  final String motif;
  final int stepNumber;
  final String imageUrl;
  final int accentHex;
  final double aspectRatio;

  String get _techniqueLabel => switch (motif) {
        'boil' => 'SIMMER & BOIL',
        'skillet' => 'PAN & SAUTÉ',
        'roast' => 'ROAST & BROIL',
        'bake' => 'OVEN BAKE',
        'mix' => 'MIX & FOLD',
        'prep' => 'PREP & CUT',
        _ => 'FINISH & PLATE',
      };

  @override
  Widget build(BuildContext context) {
    final c = HeirloomColors.of(context);
    final fallback = _EditorialStepCanvas(
      motif: motif,
      accentHex: accentHex,
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: c.border),
          borderRadius: BorderRadius.circular(8),
        ),
        child: AspectRatio(
          aspectRatio: aspectRatio,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              if (imageUrl.trim().isNotEmpty)
                Image.network(
                  imageUrl.trim(),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => fallback,
                  loadingBuilder: (_, child, progress) =>
                      progress == null ? child : fallback,
                )
              else
                fallback,
              Positioned(
                left: 10,
                bottom: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: c.surface.withValues(alpha: 0.90),
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: c.border),
                  ),
                  child: Text(
                    'STEP ${stepNumber.toString().padLeft(2, '0')} · $_techniqueLabel',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                      color: c.inkMuted,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditorialStepCanvas extends StatelessWidget {
  const _EditorialStepCanvas({
    required this.motif,
    required this.accentHex,
  });

  final String motif;
  final int accentHex;

  @override
  Widget build(BuildContext context) {
    final c = HeirloomColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tint = isDark
        ? Color.lerp(c.surfaceLow, Color(accentHex), 0.16)!
        : Color.lerp(c.canvas, Color(accentHex), 0.28)!;

    return ColoredBox(
      color: tint,
      child: CustomPaint(
        painter: _CulinaryStepPainter(
          motif: motif,
          ink: c.ink.withValues(alpha: 0.78),
          accent: c.terracotta,
          sage: c.sage,
          hairline: c.border,
        ),
      ),
    );
  }
}

class _CulinaryStepPainter extends CustomPainter {
  _CulinaryStepPainter({
    required this.motif,
    required this.ink,
    required this.accent,
    required this.sage,
    required this.hairline,
  });

  final String motif;
  final Color ink;
  final Color accent;
  final Color sage;
  final Color hairline;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.5;
    final unit = size.height * 0.34;

    final stroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final accentStroke = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    final sageFill = Paint()
      ..color = sage.withValues(alpha: 0.24)
      ..style = PaintingStyle.fill;

    final softAccentFill = Paint()
      ..color = accent.withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;

    // Subtle editorial tabletop horizon rule
    canvas.drawLine(
      Offset(size.width * 0.16, cy + unit * 0.85),
      Offset(size.width * 0.84, cy + unit * 0.85),
      Paint()
        ..color = hairline
        ..strokeWidth = 1,
    );

    switch (motif) {
      case 'boil':
        // Stockpot body
        final pot = RRect.fromRectAndCorners(
          Rect.fromCenter(center: Offset(cx, cy + unit * 0.22), width: unit * 2.1, height: unit * 1.15),
          bottomLeft: Radius.circular(unit * 0.28),
          bottomRight: Radius.circular(unit * 0.28),
        );
        canvas.drawRRect(pot, softAccentFill);
        canvas.drawRRect(pot, stroke);
        // Pot handles
        canvas.drawArc(
          Rect.fromCenter(center: Offset(cx - unit * 1.05, cy + unit * 0.05), width: unit * 0.42, height: unit * 0.36),
          1.57,
          3.14,
          false,
          stroke,
        );
        canvas.drawArc(
          Rect.fromCenter(center: Offset(cx + unit * 1.05, cy + unit * 0.05), width: unit * 0.42, height: unit * 0.36),
          -1.57,
          3.14,
          false,
          stroke,
        );
        // Rising steam waves
        for (final dx in <double>[-0.5, 0.0, 0.5]) {
          final p = Path()
            ..moveTo(cx + unit * dx, cy - unit * 0.5)
            ..quadraticBezierTo(cx + unit * (dx - 0.16), cy - unit * 0.8, cx + unit * dx, cy - unit * 1.05);
          canvas.drawPath(p, accentStroke);
        }
      case 'skillet':
        // Wide skillet pan + handle
        final pan = Path()
          ..moveTo(cx - unit * 1.2, cy + unit * 0.1)
          ..lineTo(cx - unit * 0.95, cy + unit * 0.65)
          ..lineTo(cx + unit * 0.85, cy + unit * 0.65)
          ..lineTo(cx + unit * 1.1, cy + unit * 0.1)
          ..close();
        canvas.drawPath(pan, softAccentFill);
        canvas.drawPath(pan, stroke);
        canvas.drawLine(
          Offset(cx + unit * 1.05, cy + unit * 0.18),
          Offset(cx + unit * 2.05, cy - unit * 0.18),
          stroke..strokeWidth = 2.0,
        );
        // Crisping sage leaf & butter droplets
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx - unit * 0.2, cy - unit * 0.22), width: unit * 0.65, height: unit * 0.28),
          sageFill,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx - unit * 0.2, cy - unit * 0.22), width: unit * 0.65, height: unit * 0.28),
          Paint()
            ..color = sage
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
        // Subtle burner flame marks under skillet
        for (final dx in <double>[-0.45, 0.0, 0.45]) {
          canvas.drawLine(
            Offset(cx + unit * dx, cy + unit * 0.95),
            Offset(cx + unit * dx, cy + unit * 1.12),
            accentStroke,
          );
        }
      case 'roast':
        // Roasting sheet with cherry tomatoes / aromatics
        final tray = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy + unit * 0.28), width: unit * 2.5, height: unit * 0.5),
          Radius.circular(unit * 0.12),
        );
        canvas.drawRRect(tray, softAccentFill);
        canvas.drawRRect(tray, stroke);
        for (final dx in <double>[-0.7, -0.15, 0.4, 0.82]) {
          final r = unit * (dx.abs() < 0.3 ? 0.22 : 0.18);
          canvas.drawCircle(Offset(cx + unit * dx, cy - unit * 0.05), r, softAccentFill);
          canvas.drawCircle(Offset(cx + unit * dx, cy - unit * 0.05), r, accentStroke);
        }
        // Top oven radiant heat lines
        for (final dx in <double>[-0.6, 0.0, 0.6]) {
          canvas.drawLine(
            Offset(cx + unit * dx, cy - unit * 0.95),
            Offset(cx + unit * dx, cy - unit * 0.65),
            accentStroke,
          );
        }
      case 'bake':
        // Ceramic Dutch oven / domed boule
        final base = RRect.fromRectAndCorners(
          Rect.fromCenter(center: Offset(cx, cy + unit * 0.32), width: unit * 2.1, height: unit * 0.82),
          bottomLeft: Radius.circular(unit * 0.22),
          bottomRight: Radius.circular(unit * 0.22),
        );
        canvas.drawRRect(base, softAccentFill);
        canvas.drawRRect(base, stroke);
        canvas.drawArc(
          Rect.fromCenter(center: Offset(cx, cy - unit * 0.05), width: unit * 2.1, height: unit * 0.95),
          3.14,
          3.14,
          false,
          stroke,
        );
        // Lid knob
        canvas.drawCircle(Offset(cx, cy - unit * 0.62), unit * 0.12, accentStroke);
      case 'mix':
        // Ceramic mixing bowl + whisk
        final bowl = Rect.fromCenter(center: Offset(cx, cy + unit * 0.05), width: unit * 2.2, height: unit * 1.4);
        canvas.drawArc(bowl, 0.0, 3.14, true, softAccentFill);
        canvas.drawArc(bowl, 0.0, 3.14, false, stroke);
        canvas.drawLine(Offset(cx - unit * 1.1, cy + unit * 0.05), Offset(cx + unit * 1.1, cy + unit * 0.05), stroke);
        // Whisk handle & loops
        canvas.drawLine(Offset(cx + unit * 0.1, cy + unit * 0.2), Offset(cx + unit * 0.85, cy - unit * 0.95), stroke);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx - unit * 0.1, cy + unit * 0.28), width: unit * 0.45, height: unit * 0.35),
          accentStroke,
        );
      case 'prep':
        // Cutting board + chef knife
        final board = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy + unit * 0.3), width: unit * 2.6, height: unit * 0.42),
          Radius.circular(unit * 0.1),
        );
        canvas.drawRRect(board, softAccentFill);
        canvas.drawRRect(board, stroke);
        // Knife blade silhouette
        final blade = Path()
          ..moveTo(cx - unit * 0.95, cy - unit * 0.1)
          ..quadraticBezierTo(cx - unit * 0.1, cy - unit * 0.62, cx + unit * 0.65, cy - unit * 0.1)
          ..close();
        canvas.drawPath(blade, stroke);
        canvas.drawLine(
          Offset(cx + unit * 0.65, cy - unit * 0.16),
          Offset(cx + unit * 1.35, cy - unit * 0.16),
          accentStroke..strokeWidth = 3.0,
        );
      default:
        // Stoneware serving plate with concentric rim & botanical sprig
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, cy + unit * 0.24), width: unit * 2.4, height: unit * 0.9),
          softAccentFill,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, cy + unit * 0.24), width: unit * 2.4, height: unit * 0.9),
          stroke,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, cy + unit * 0.24), width: unit * 1.65, height: unit * 0.56),
          Paint()
            ..color = hairline
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
        // Botanical garnish sprig
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx - unit * 0.18, cy + unit * 0.16), width: unit * 0.52, height: unit * 0.24),
          sageFill,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx + unit * 0.22, cy + unit * 0.28), width: unit * 0.45, height: unit * 0.22),
          sageFill,
        );
    }
  }

  @override
  bool shouldRepaint(covariant _CulinaryStepPainter oldDelegate) =>
      oldDelegate.motif != motif ||
      oldDelegate.ink != ink ||
      oldDelegate.accent != accent;
}
