import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import 'ripple_emitter.dart';

/// Hardware-accelerated CustomPainter rendering a lush top-view Natural Sanctuary Pond:
/// - Layered bathymetric water depth & sunlit sky reflection sheen (cached shader)
/// - Continuous organic caustic light ribbons (zero rigid tile grid or bubble circles)
/// - River stepping stones with underwater shadow halos & moss highlights
/// - Swaying floating lily pads with pink/cream lotus blossoms
/// - Framing shoreline bamboo leaves & reeds
/// - Interactive expanding concentric water ripples
class PoolWaterSimulationPainter extends CustomPainter {
  final double time; // In seconds
  final List<WaterRipple> ripples;
  final bool reducedMotion;
  final Color waterShallowColor;
  final Color waterMidColor;
  final Color waterDeepColor;
  final Color causticColor;

  // Cached background shader paint keyed by size & colors (zero GC per frame)
  final Paint _bgPaint = Paint()..style = PaintingStyle.fill;
  Size? _cachedBgSize;
  Color? _cachedShallowColor;
  Color? _cachedDeepColor;

  // Pre-allocated diorama & caustic paints (120 FPS zero-churn target)
  final Paint _shallowsPaint = Paint()..style = PaintingStyle.fill;
  final Paint _sunlightSheenPaint = Paint()..style = PaintingStyle.fill;

  final Paint _causticRibbonPaint1 = Paint()
    ..strokeWidth = 2.2
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  final Paint _causticRibbonPaint2 = Paint()
    ..strokeWidth = 1.5
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  final Paint _shoreShadowPaint = Paint()
    ..color = const Color(0x36001518)
    ..style = PaintingStyle.fill;

  final Paint _stoneBasePaint = Paint()
    ..color = const Color(0xFF3E5056)
    ..style = PaintingStyle.fill;

  final Paint _stoneHighlightPaint = Paint()
    ..color = const Color(0xFF607D8B)
    ..style = PaintingStyle.fill;

  final Paint _mossAccentPaint = Paint()
    ..color = const Color(0x884CAF50)
    ..style = PaintingStyle.fill;

  final Paint _lilyShadowPaint = Paint()
    ..color = const Color(0x4000181C)
    ..style = PaintingStyle.fill;

  final Paint _lilyPadPaint = Paint()
    ..color = const Color(0xFF2E7D32)
    ..style = PaintingStyle.fill;

  final Paint _lilyRimPaint = Paint()
    ..color = const Color(0xFF66BB6A)
    ..strokeWidth = 1.4
    ..style = PaintingStyle.stroke;

  final Paint _lilyVeinPaint = Paint()
    ..color = const Color(0x55A5D6A7)
    ..strokeWidth = 1.0
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  final Paint _blossomPetalPaint = Paint()
    ..color = const Color(0xFFFFCDD2)
    ..style = PaintingStyle.fill;

  final Paint _blossomCorePaint = Paint()
    ..color = const Color(0xFFFFD54F)
    ..style = PaintingStyle.fill;

  final Paint _reedPaint = Paint()
    ..color = const Color(0xB01B5E20)
    ..style = PaintingStyle.fill;

  final Paint _reedHighlightPaint = Paint()
    ..color = const Color(0x8843A047)
    ..style = PaintingStyle.fill;

  final Paint _ripplePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0;

  PoolWaterSimulationPainter({
    required this.time,
    required this.ripples,
    this.reducedMotion = false,
    this.waterShallowColor = const Color(0xFF00796B),
    this.waterMidColor = const Color(0xFF004D40),
    this.waterDeepColor = AppColors.surfaceAbyssal,
    this.causticColor = const Color(0xFF80E27E),
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double effectiveTime = reducedMotion ? 0.0 : time;
    final Rect rect = Offset.zero & size;

    // 1. Cached Sanctuary Pond Depth Gradient
    if (_cachedBgSize != size ||
        _cachedShallowColor != waterShallowColor ||
        _cachedDeepColor != waterDeepColor) {
      _bgPaint.shader = RadialGradient(
        center: const Alignment(0.0, -0.12),
        radius: 1.15,
        colors: [
          waterShallowColor,
          waterMidColor,
          waterDeepColor,
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(rect);
      _cachedBgSize = size;
      _cachedShallowColor = waterShallowColor;
      _cachedDeepColor = waterDeepColor;
    }
    canvas.drawRect(rect, _bgPaint);

    // 2. Organic Subsurface Bathymetric Shallows & Soft Sunbeam Reflection
    _drawBathymetricShallows(canvas, size, effectiveTime);

    // 3. Smooth Continuous Flowing Water Caustics (zero bubble circles or ceramic grid)
    if (!reducedMotion) {
      _drawOrganicCaustics(canvas, size, effectiveTime);
    }

    // 4. River Stepping Stones & shoreline edge grounding
    _drawSteppingStones(canvas, size);

    // 5. Gently Swaying Floating Lily Pads & Lotus Blossoms
    _drawFloatingLilyPads(canvas, size, effectiveTime);

    // 6. Framing Shoreline Bamboo Leaves & Reeds
    _drawShorelineFlora(canvas, size, effectiveTime);

    // 7. Interactive Expanding Water Ripples
    _drawRipples(canvas, size, effectiveTime);
  }

  void _drawBathymetricShallows(Canvas canvas, Size size, double t) {
    final double w = size.width;
    final double h = size.height;

    _shallowsPaint.color = waterShallowColor.withValues(alpha: 0.16);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.22, h * 0.20),
        width: w * 0.52,
        height: h * 0.30,
      ),
      _shallowsPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.80, h * 0.74),
        width: w * 0.56,
        height: h * 0.34,
      ),
      _shallowsPaint,
    );

    // Gentle moving canopy sunlight reflection sheen across pool center
    final double driftX = math.sin(t * 0.45) * 14.0;
    final double driftY = math.cos(t * 0.35) * 10.0;
    _sunlightSheenPaint.color = const Color(0x14E0F7FA);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.52 + driftX, h * 0.44 + driftY),
        width: w * 0.64,
        height: h * 0.38,
      ),
      _sunlightSheenPaint,
    );
  }

  void _drawOrganicCaustics(Canvas canvas, Size size, double t) {
    final Path causticWeb1 = Path();
    final Path causticWeb2 = Path();
    final double w = size.width;
    final double h = size.height;

    _causticRibbonPaint1.color = Color.lerp(
      causticColor,
      const Color(0xFFB2EBF2),
      0.55,
    )!
        .withValues(alpha: 0.20);
    _causticRibbonPaint2.color = Colors.white.withValues(alpha: 0.12);

    // Layer 1: Wide sunlit wave ribbons
    const double ribbonSpacing = 72.0;
    final int ribbonCount = (h / ribbonSpacing).ceil() + 1;

    for (int r = 0; r < ribbonCount; r++) {
      final double baseY = r * ribbonSpacing;
      final double phase = (r * 1.3) + (t * 0.95);

      causticWeb1.moveTo(-20, baseY + math.sin(phase) * 12.0);
      for (double x = 0; x <= w + 48; x += 64.0) {
        final double wave1 = math.sin((x / 58.0) + phase) * 10.0;
        final double wave2 = math.cos((x / 40.0) - (t * 1.1) + r) * 6.0;
        final double waveY = baseY + wave1 + wave2;
        final double ctrlX = x - 32.0;
        final double ctrlY = baseY + math.sin((ctrlX / 46.0) + phase) * 12.0;
        causticWeb1.quadraticBezierTo(ctrlX, ctrlY, x, waveY);
      }
    }

    // Layer 2: Intersecting soft diagonal refraction threads
    const double diagSpacing = 88.0;
    final int diagCount = ((w + h) / diagSpacing).ceil() + 1;

    for (int d = 0; d < diagCount; d++) {
      final double startX = (d * diagSpacing) - (h * 0.42);
      final double phase = (d * 1.1) - (t * 1.05);

      causticWeb2.moveTo(startX + math.sin(phase) * 8.0, -20);
      for (double step = 0; step <= h + 48; step += 64.0) {
        final double currentX =
            startX + (step * 0.52) + math.sin((step / 48.0) + phase) * 11.0;
        final double ctrlX = startX +
            ((step - 32.0) * 0.52) +
            math.cos(((step - 32.0) / 42.0) + phase) * 12.0;
        causticWeb2.quadraticBezierTo(ctrlX, step - 32.0, currentX, step);
      }
    }

    canvas.drawPath(causticWeb1, _causticRibbonPaint1);
    canvas.drawPath(causticWeb2, _causticRibbonPaint2);
  }

  void _drawSteppingStones(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final List<(Offset center, double rx, double ry, double rot)> stones = [
      (Offset(w * 0.14, h * 0.25), 26.0, 20.0, -0.35),
      (Offset(w * 0.08, h * 0.34), 19.0, 15.0, 0.20),
      (Offset(w * 0.87, h * 0.65), 28.0, 21.0, 0.42),
      (Offset(w * 0.92, h * 0.54), 18.0, 14.0, -0.18),
    ];

    for (final (center, rx, ry, rot) in stones) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(rot);

      // Underwater shadow halo
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(4, 5), width: rx * 2.15, height: ry * 2.15),
        _shoreShadowPaint,
      );
      // Stone body
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: rx * 2.0, height: ry * 2.0),
        _stoneBasePaint,
      );
      // Smooth upper mineral glint
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(-rx * 0.22, -ry * 0.22),
          width: rx * 1.15,
          height: ry * 0.95,
        ),
        _stoneHighlightPaint,
      );
      // Natural moss tuft on stone edge
      canvas.drawCircle(Offset(rx * 0.42, ry * 0.25), rx * 0.24, _mossAccentPaint);

      canvas.restore();
    }
  }

  void _drawFloatingLilyPads(Canvas canvas, Size size, double t) {
    final double w = size.width;
    final double h = size.height;

    final List<(Offset center, double radius, double angle, bool hasBlossom)> pads = [
      (Offset(w * 0.83, h * 0.22), 25.0, 0.4, true),
      (Offset(w * 0.74, h * 0.28), 16.0, -1.1, false),
      (Offset(w * 0.16, h * 0.68), 27.0, 2.2, true),
      (Offset(w * 0.26, h * 0.74), 17.0, 0.9, false),
    ];

    for (int i = 0; i < pads.length; i++) {
      final (baseCenter, radius, baseAngle, hasBlossom) = pads[i];
      final double swayX = math.sin(t * 0.9 + i * 1.7) * 3.0;
      final double swayY = math.cos(t * 0.8 + i * 1.3) * 2.5;
      final double swayRot = baseAngle + math.sin(t * 0.7 + i) * 0.08;

      canvas.save();
      canvas.translate(baseCenter.dx + swayX, baseCenter.dy + swayY);
      canvas.rotate(swayRot);

      // Soft submerged drop shadow
      canvas.drawCircle(const Offset(4, 6), radius * 1.04, _lilyShadowPaint);

      // Lily pad body with characteristic V-notch (318 degrees sweep)
      final Rect padRect = Rect.fromCircle(center: Offset.zero, radius: radius);
      canvas.drawArc(padRect, 0.35, math.pi * 1.78, true, _lilyPadPaint);
      canvas.drawArc(padRect, 0.35, math.pi * 1.78, true, _lilyRimPaint);

      // Radial leaf veins
      for (int v = 0; v < 4; v++) {
        final double va = 1.0 + v * 1.25;
        canvas.drawLine(
          Offset.zero,
          Offset(math.cos(va) * radius * 0.78, math.sin(va) * radius * 0.78),
          _lilyVeinPaint,
        );
      }

      // Lotus blossom accent
      if (hasBlossom) {
        final Offset bloomPos = Offset(-radius * 0.25, -radius * 0.15);
        for (int p = 0; p < 6; p++) {
          final double pa = p * (math.pi / 3.0);
          canvas.drawOval(
            Rect.fromCenter(
              center: bloomPos + Offset(math.cos(pa) * 4.5, math.sin(pa) * 4.5),
              width: 7.0,
              height: 4.5,
            ),
            _blossomPetalPaint,
          );
        }
        canvas.drawCircle(bloomPos, 3.0, _blossomCorePaint);
      }

      canvas.restore();
    }
  }

  void _drawShorelineFlora(Canvas canvas, Size size, double t) {
    final double w = size.width;
    final double h = size.height;

    final List<(Offset root, double angle, double len, double width)> leaves = [
      (Offset(-6, h * 0.18), 0.35, 58.0, 14.0),
      (Offset(-4, h * 0.22), 0.65, 44.0, 11.0),
      (Offset(w + 6, h * 0.36), math.pi - 0.45, 54.0, 13.0),
      (Offset(w + 4, h * 0.41), math.pi - 0.80, 42.0, 11.0),
      (Offset(-6, h * 0.56), -0.35, 50.0, 12.0),
    ];

    for (int i = 0; i < leaves.length; i++) {
      final (root, baseAngle, len, leafW) = leaves[i];
      final double breeze = math.sin(t * 1.1 + i * 1.4) * 0.06;

      canvas.save();
      canvas.translate(root.dx, root.dy);
      canvas.rotate(baseAngle + breeze);

      final Path leafPath = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(len * 0.5, -leafW, len, 0)
        ..quadraticBezierTo(len * 0.5, leafW, 0, 0)
        ..close();

      canvas.drawPath(leafPath, _reedPaint);
      canvas.drawLine(
        const Offset(4, 0),
        Offset(len * 0.85, 0),
        _reedHighlightPaint..strokeWidth = 1.2,
      );

      canvas.restore();
    }
  }

  void _drawRipples(Canvas canvas, Size size, double t) {
    for (final ripple in ripples) {
      if (ripple.isExpired(t)) continue;

      final double radius = ripple.radiusAt(t);
      final double opacity = ripple.opacityAt(t).clamp(0.0, 1.0);

      _ripplePaint.color = ripple.color.withValues(alpha: opacity * 0.7);
      _ripplePaint.strokeWidth = 2.5 * (1.0 - (radius / ripple.maxRadius));

      canvas.drawCircle(ripple.origin, radius, _ripplePaint);

      if (radius > 15.0) {
        _ripplePaint.color = Colors.white.withValues(alpha: opacity * 0.4);
        _ripplePaint.strokeWidth = 1.2;
        canvas.drawCircle(ripple.origin, radius * 0.75, _ripplePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant PoolWaterSimulationPainter oldDelegate) {
    return oldDelegate.time != time ||
        oldDelegate.ripples.length != ripples.length ||
        oldDelegate.reducedMotion != reducedMotion ||
        oldDelegate.waterShallowColor != waterShallowColor ||
        oldDelegate.waterDeepColor != waterDeepColor ||
        oldDelegate.causticColor != causticColor;
  }
}
