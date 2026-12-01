import 'package:flutter/material.dart';

/// Storybook vector silhouette, underlay & character-accessory renderers inspired
/// directly by the attached editorial "You're collecting animals." reference:
/// - `andean_llama`: Rainbow Peruvian striped Llama
/// - `grizzly_bear`: Seated Explorer Bear in teal cap with paw pads
/// - `hawksbill_sea_turtle`: Mint/teal patterned flippers & crimson hexagon carapace
/// - `bengal_tiger`: Looking-back seated Bengal Tiger with teal cap & stripes
/// - `mallard_duck`: Sleek Mallard Duck wearing a bright red French beret
class StorybookReferencePainters {
  StorybookReferencePainters._();

  // Pre-allocated paints for zero GC allocations during 60/120 FPS rendering
  static final Paint _fillPaint = Paint()..style = PaintingStyle.fill;
  static final Paint _strokePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  static final Paint _featurePaint = Paint()
    ..style = PaintingStyle.fill
    ..color = const Color(0xFF1A1A2E);
  static final Paint _creamPaint = Paint()
    ..style = PaintingStyle.fill
    ..color = const Color(0xFFFFF8E7);

  /// Resolves custom silhouette paths for the 4 new reference species (+ rainbow llama).
  static Path? tryBuildReferencePath(String id, Size size) {
    switch (id) {
      case 'grizzly_bear':
        return _buildExplorerBearPath(size);
      case 'hawksbill_sea_turtle':
        return _buildPatternedSeaTurtlePath(size);
      case 'bengal_tiger':
        return _buildBengalTigerPath(size);
      case 'mallard_duck':
        return _buildMallardDuckPath(size);
      default:
        return null;
    }
  }

  /// Dispatches storybook underlays for reference companions & Rainbow Llama.
  static bool tryDrawUnderlay(
    Canvas canvas,
    Size size,
    Rect bounds,
    String animalId,
  ) {
    switch (animalId) {
      case 'andean_llama':
        _drawRainbowLlamaUnderlay(canvas, size, bounds);
        return true;
      case 'grizzly_bear':
        _drawExplorerBearUnderlay(canvas, size, bounds);
        return true;
      case 'hawksbill_sea_turtle':
        _drawSeaTurtleUnderlay(canvas, size, bounds);
        return true;
      case 'bengal_tiger':
        _drawBengalTigerUnderlay(canvas, size, bounds);
        return true;
      case 'mallard_duck':
        _drawMallardDuckUnderlay(canvas, size, bounds);
        return true;
      default:
        return false;
    }
  }

  /// Dispatches exterior storybook markings, caps, berets, shells, and eyes.
  static bool tryDrawExterior(
    Canvas canvas,
    Size size,
    String animalId,
    double time,
    bool reducedMotion,
  ) {
    switch (animalId) {
      case 'grizzly_bear':
        _drawExplorerBearExterior(canvas, size, time, reducedMotion);
        return true;
      case 'hawksbill_sea_turtle':
        _drawSeaTurtleExterior(canvas, size, time, reducedMotion);
        return true;
      case 'bengal_tiger':
        _drawBengalTigerExterior(canvas, size, time, reducedMotion);
        return true;
      case 'mallard_duck':
        _drawMallardDuckExterior(canvas, size, time, reducedMotion);
        return true;
      default:
        return false;
    }
  }

  /// Renders soft generic storybook facial features for plugin species without
  /// wrongly falling back to Red Panda cheek masks.
  static void drawGenericStorybookFacialDetails(
    Canvas canvas,
    Size size,
    double time,
    bool reducedMotion,
  ) {
    final w = size.width;
    final h = size.height;
    final double blinkCycle = (time * 0.6) % 3.8;
    final bool isBlinking = !reducedMotion && blinkCycle < 0.18;

    final leftEye = Offset(w * 0.42, h * 0.24);
    final rightEye = Offset(w * 0.56, h * 0.24);
    if (isBlinking) {
      _strokePaint
        ..color = Colors.white70
        ..strokeWidth = 2.0;
      canvas.drawLine(
        Offset(leftEye.dx - 4, leftEye.dy),
        Offset(leftEye.dx + 4, leftEye.dy),
        _strokePaint,
      );
      canvas.drawLine(
        Offset(rightEye.dx - 4, rightEye.dy),
        Offset(rightEye.dx + 4, rightEye.dy),
        _strokePaint,
      );
    } else {
      for (final eye in [leftEye, rightEye]) {
        canvas.drawCircle(eye, w * 0.026, _featurePaint);
        canvas.drawCircle(
          Offset(eye.dx - 1.2, eye.dy - 1.2),
          w * 0.009,
          _creamPaint,
        );
      }
    }
  }

  // =========================================================================
  // 1. RAINBOW ANDEAN LLAMA UNDERLAY (Matching Mon reference art)
  // =========================================================================
  static void _drawRainbowLlamaUnderlay(Canvas canvas, Size size, Rect bounds) {
    final w = size.width;
    final h = size.height;

    // Clean warm cream fleece base
    _fillPaint.shader = null;
    _fillPaint.color = const Color(0xFFFAF3E6);
    canvas.drawRect(bounds, _fillPaint);

    // Vibrant Peruvian woven rainbow saddle bands across torso (Gold, Aqua, Magenta)
    _fillPaint.color = const Color(0xFFFFB74D); // Saffron yellow neck band
    canvas.drawRect(Rect.fromLTWH(0, h * 0.30, w, h * 0.16), _fillPaint);

    _fillPaint.color = const Color(0xFF29B6F6); // Vibrant sky turquoise blanket
    canvas.drawRect(Rect.fromLTWH(0, h * 0.46, w, h * 0.17), _fillPaint);

    _fillPaint.color = const Color(0xFFE91E63); // Andean magenta trim
    canvas.drawRect(Rect.fromLTWH(0, h * 0.63, w, h * 0.14), _fillPaint);

    _fillPaint.color = const Color(0xFF4CAF50); // Emerald ankle cuffs
    canvas.drawRect(Rect.fromLTWH(0, h * 0.77, w, h * 0.13), _fillPaint);

    // Espresso hooves base
    _fillPaint.color = const Color(0xFF2C1D18);
    canvas.drawRect(Rect.fromLTWH(0, h * 0.90, w, h * 0.10), _fillPaint);
  }

  // =========================================================================
  // 2. EXPLORER BEAR IN CAP (Matching Tue reference art)
  // =========================================================================
  static Path _buildExplorerBearPath(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(w * 0.25, h * 0.92)
      ..cubicTo(w * 0.16, h * 0.80, w * 0.15, h * 0.56, w * 0.25, h * 0.40)
      ..cubicTo(w * 0.24, h * 0.28, w * 0.27, h * 0.21, w * 0.30, h * 0.18)
      // Left round bear ear
      ..cubicTo(w * 0.27, h * 0.12, w * 0.31, h * 0.08, w * 0.37, h * 0.12)
      // Crown dome (with explorer cap silhouette)
      ..quadraticBezierTo(w * 0.50, h * 0.06, w * 0.63, h * 0.12)
      // Right round bear ear
      ..cubicTo(w * 0.69, h * 0.08, w * 0.73, h * 0.12, w * 0.70, h * 0.18)
      ..cubicTo(w * 0.73, h * 0.21, w * 0.76, h * 0.28, w * 0.75, h * 0.40)
      ..cubicTo(w * 0.85, h * 0.56, w * 0.84, h * 0.80, w * 0.75, h * 0.92)
      ..quadraticBezierTo(w * 0.50, h * 0.96, w * 0.25, h * 0.92)
      ..close();
  }

  static void _drawExplorerBearUnderlay(Canvas canvas, Size size, Rect bounds) {
    final w = size.width;
    final h = size.height;
    _fillPaint.shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFA67B68), Color(0xFF8C6251), Color(0xFF6D483A)],
    ).createShader(bounds);
    canvas.drawRect(bounds, _fillPaint);
    _fillPaint.shader = null;

    // Warm cream belly patch
    _fillPaint.color = const Color(0xFFC59B87);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.50, h * 0.64),
        width: w * 0.44,
        height: h * 0.42,
      ),
      _fillPaint,
    );
  }

  static void _drawExplorerBearExterior(
    Canvas canvas,
    Size size,
    double time,
    bool reducedMotion,
  ) {
    final w = size.width;
    final h = size.height;

    // 1. Teal Explorer Baseball Cap perched cleanly on crown
    _fillPaint.shader = null;
    _fillPaint.color = const Color(0xFF00796B);
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.50, h * 0.15), width: w * 0.26, height: h * 0.13),
      3.14,
      3.14,
      true,
      _fillPaint,
    );
    _fillPaint.color = const Color(0xFF004D40);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(w * 0.50, h * 0.16), width: w * 0.30, height: h * 0.03),
        const Radius.circular(6),
      ),
      _fillPaint,
    );

    // 2. Tan muzzle oval, dark bear nose & calm eyes
    _fillPaint.color = const Color(0xFFD7B5A5);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.50, h * 0.29), width: w * 0.18, height: h * 0.10),
      _fillPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.50, h * 0.265), width: w * 0.06, height: h * 0.035),
      _featurePaint,
    );

    final double blink = (time * 0.6) % 3.6;
    if (!reducedMotion && blink < 0.18) {
      _strokePaint
        ..color = const Color(0xFF1A1A2E)
        ..strokeWidth = 2.0;
      canvas.drawLine(Offset(w * 0.39, h * 0.23), Offset(w * 0.43, h * 0.23), _strokePaint);
      canvas.drawLine(Offset(w * 0.57, h * 0.23), Offset(w * 0.61, h * 0.23), _strokePaint);
    } else {
      canvas.drawCircle(Offset(w * 0.41, h * 0.23), w * 0.022, _featurePaint);
      canvas.drawCircle(Offset(w * 0.59, h * 0.23), w * 0.022, _featurePaint);
      canvas.drawCircle(Offset(w * 0.405, h * 0.225), w * 0.008, _creamPaint);
      canvas.drawCircle(Offset(w * 0.585, h * 0.225), w * 0.008, _creamPaint);
    }

    // 3. Cute Seated Hind Foot Pads (charcoal ovals with cream toes)
    for (final cx in [w * 0.32, w * 0.68]) {
      final center = Offset(cx, h * 0.78);
      _fillPaint.color = const Color(0xFF4A3127);
      canvas.drawOval(
        Rect.fromCenter(center: center, width: w * 0.16, height: h * 0.13),
        _fillPaint,
      );
      canvas.drawCircle(center + Offset(0, h * 0.015), w * 0.030, _featurePaint);
      canvas.drawCircle(center + Offset(-w * 0.03, -h * 0.025), w * 0.012, _featurePaint);
      canvas.drawCircle(center + Offset(0, -h * 0.035), w * 0.012, _featurePaint);
      canvas.drawCircle(center + Offset(w * 0.03, -h * 0.025), w * 0.012, _featurePaint);
    }
  }

  // =========================================================================
  // 3. PATTERNED SEA TURTLE (Matching Wed reference art)
  // =========================================================================
  static Path _buildPatternedSeaTurtlePath(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      // Tail tip bottom
      ..moveTo(w * 0.48, h * 0.94)
      // Left rear flipper
      ..cubicTo(w * 0.32, h * 0.90, w * 0.22, h * 0.80, w * 0.26, h * 0.68)
      // Left side of carapace shell
      ..cubicTo(w * 0.18, h * 0.60, w * 0.06, h * 0.54, w * 0.08, h * 0.38)
      // Outstretched front-left swimming flipper
      ..cubicTo(w * 0.12, h * 0.26, w * 0.26, h * 0.24, w * 0.36, h * 0.28)
      // Turtle head rising gracefully
      ..cubicTo(w * 0.36, h * 0.16, w * 0.42, h * 0.08, w * 0.50, h * 0.08)
      ..cubicTo(w * 0.58, h * 0.08, w * 0.64, h * 0.16, w * 0.64, h * 0.28)
      // Outstretched front-right flipper
      ..cubicTo(w * 0.74, h * 0.24, w * 0.88, h * 0.26, w * 0.92, h * 0.38)
      // Right carapace & rear flipper
      ..cubicTo(w * 0.94, h * 0.54, w * 0.82, h * 0.60, w * 0.74, h * 0.68)
      ..cubicTo(w * 0.78, h * 0.80, w * 0.68, h * 0.90, w * 0.52, h * 0.94)
      ..close();
  }

  static void _drawSeaTurtleUnderlay(Canvas canvas, Size size, Rect bounds) {
    final w = size.width;
    final h = size.height;
    // Sea-mint flipper & head coat
    _fillPaint.shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF64D8CB), Color(0xFF26A69A)],
    ).createShader(bounds);
    canvas.drawRect(bounds, _fillPaint);
    _fillPaint.shader = null;

    // Crimson-terracotta oval carapace shell at center
    final shellRect = Rect.fromCenter(
      center: Offset(w * 0.50, h * 0.56),
      width: w * 0.48,
      height: h * 0.52,
    );
    _fillPaint.color = const Color(0xFFD84315);
    canvas.drawOval(shellRect, _fillPaint);
  }

  static void _drawSeaTurtleExterior(
    Canvas canvas,
    Size size,
    double time,
    bool reducedMotion,
  ) {
    final w = size.width;
    final h = size.height;

    // Crisp cream hexagonal scute pattern over terracotta carapace
    final center = Offset(w * 0.50, h * 0.56);
    _strokePaint
      ..color = const Color(0x99FFF8E1)
      ..strokeWidth = 1.6;
    canvas.drawOval(
      Rect.fromCenter(center: center, width: w * 0.44, height: h * 0.48),
      _strokePaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: center, width: w * 0.22, height: h * 0.26),
      _strokePaint,
    );
    // Scute spokes
    for (int i = 0; i < 6; i++) {
      final a = i * 1.047;
      canvas.drawLine(
        center + Offset(w * 0.11 * (i.isEven ? 1.0 : 0.9) * (a == 0 ? 1 : 0.6), 0),
        center + Offset(w * 0.20 * (i.isEven ? 1.0 : -1.0), h * (i < 3 ? -0.18 : 0.18)),
        _strokePaint,
      );
    }

    // Serene eyes on mint head
    canvas.drawCircle(Offset(w * 0.44, h * 0.16), w * 0.018, _featurePaint);
    canvas.drawCircle(Offset(w * 0.56, h * 0.16), w * 0.018, _featurePaint);
    canvas.drawCircle(Offset(w * 0.435, h * 0.155), w * 0.006, _creamPaint);
    canvas.drawCircle(Offset(w * 0.555, h * 0.155), w * 0.006, _creamPaint);
  }

  // =========================================================================
  // 4. BENGAL TIGER IN CAP (Matching Thu reference art)
  // =========================================================================
  static Path _buildBengalTigerPath(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(w * 0.30, h * 0.94)
      ..cubicTo(w * 0.24, h * 0.78, w * 0.26, h * 0.54, w * 0.32, h * 0.38)
      ..cubicTo(w * 0.26, h * 0.32, w * 0.26, h * 0.22, w * 0.32, h * 0.14)
      ..quadraticBezierTo(w * 0.46, h * 0.08, w * 0.60, h * 0.14)
      ..cubicTo(w * 0.66, h * 0.22, w * 0.64, h * 0.34, w * 0.66, h * 0.48)
      ..cubicTo(w * 0.76, h * 0.60, w * 0.78, h * 0.76, w * 0.74, h * 0.88)
      // S-curved Bengal striped tail curling up right
      ..cubicTo(w * 0.88, h * 0.86, w * 0.95, h * 0.72, w * 0.90, h * 0.58)
      ..cubicTo(w * 0.88, h * 0.54, w * 0.82, h * 0.56, w * 0.84, h * 0.66)
      ..cubicTo(w * 0.86, h * 0.78, w * 0.74, h * 0.90, w * 0.64, h * 0.94)
      ..quadraticBezierTo(w * 0.48, h * 0.92, w * 0.30, h * 0.94)
      ..close();
  }

  static void _drawBengalTigerUnderlay(Canvas canvas, Size size, Rect bounds) {
    final w = size.width;
    final h = size.height;
    _fillPaint.shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFFF7043), Color(0xFFE65100)],
    ).createShader(bounds);
    canvas.drawRect(bounds, _fillPaint);
    _fillPaint.shader = null;

    // Cream chest & face front
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.45, h * 0.60),
        width: w * 0.24,
        height: h * 0.44,
      ),
      _creamPaint,
    );
  }

  static void _drawBengalTigerExterior(
    Canvas canvas,
    Size size,
    double time,
    bool reducedMotion,
  ) {
    final w = size.width;
    final h = size.height;

    // Navy-teal cap perched cleanly on crown
    _fillPaint.shader = null;
    _fillPaint.color = const Color(0xFF1A237E);
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.46, h * 0.14), width: w * 0.24, height: h * 0.11),
      3.14,
      3.14,
      true,
      _fillPaint,
    );

    // Bold black tiger stripes across flanks and tail
    _strokePaint
      ..color = const Color(0xFF1A1A1A)
      ..strokeWidth = 3.2;
    for (final yFrac in [0.46, 0.56, 0.66, 0.76]) {
      canvas.drawLine(
        Offset(w * 0.56, h * yFrac),
        Offset(w * 0.68, h * (yFrac - 0.03)),
        _strokePaint,
      );
    }
    canvas.drawCircle(Offset(w * 0.42, h * 0.22), w * 0.020, _featurePaint);
    canvas.drawCircle(Offset(w * 0.52, h * 0.22), w * 0.020, _featurePaint);
  }

  // =========================================================================
  // 5. MALLARD DUCK IN RED BERET (Matching Fri reference art)
  // =========================================================================
  static Path _buildMallardDuckPath(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(w * 0.34, h * 0.94)
      ..cubicTo(w * 0.24, h * 0.80, w * 0.22, h * 0.58, w * 0.32, h * 0.42)
      ..cubicTo(w * 0.38, h * 0.32, w * 0.40, h * 0.22, w * 0.44, h * 0.14)
      ..quadraticBezierTo(w * 0.54, h * 0.07, w * 0.64, h * 0.14)
      // Golden duck bill protruding right
      ..lineTo(w * 0.78, h * 0.21)
      ..quadraticBezierTo(w * 0.74, h * 0.27, w * 0.62, h * 0.28)
      // Curved breast & wing contour
      ..cubicTo(w * 0.70, h * 0.46, w * 0.72, h * 0.70, w * 0.58, h * 0.90)
      ..lineTo(w * 0.52, h * 0.95)
      ..close();
  }

  static void _drawMallardDuckUnderlay(Canvas canvas, Size size, Rect bounds) {
    final w = size.width;
    final h = size.height;
    // Iridescent Mallard emerald-teal to navy body
    _fillPaint.shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF00695C), Color(0xFF0D47A1)],
      stops: [0.0, 0.55],
    ).createShader(bounds);
    canvas.drawRect(bounds, _fillPaint);
    _fillPaint.shader = null;

    // Bright white duck chest oval
    _fillPaint.color = const Color(0xFFE3F2FD);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.54, h * 0.62), width: w * 0.22, height: h * 0.36),
      _fillPaint,
    );
  }

  static void _drawMallardDuckExterior(
    Canvas canvas,
    Size size,
    double time,
    bool reducedMotion,
  ) {
    final w = size.width;
    final h = size.height;

    // White neck collar ring
    _strokePaint
      ..color = Colors.white
      ..strokeWidth = 3.0;
    canvas.drawLine(Offset(w * 0.42, h * 0.32), Offset(w * 0.60, h * 0.32), _strokePaint);

    // Golden-orange beak
    _fillPaint.shader = null;
    _fillPaint.color = const Color(0xFFFFB300);
    canvas.drawOval(
      Rect.fromLTWH(w * 0.60, h * 0.19, w * 0.18, h * 0.075),
      _fillPaint,
    );

    // Signature bright Red French Beret tilted on crown
    _fillPaint.color = const Color(0xFFD32F2F);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.52, h * 0.12), width: w * 0.22, height: h * 0.085),
      _fillPaint,
    );
    canvas.drawCircle(Offset(w * 0.50, h * 0.08), 2.5, _fillPaint);

    // Alert dark eye
    canvas.drawCircle(Offset(w * 0.56, h * 0.19), w * 0.020, _featurePaint);
    canvas.drawCircle(Offset(w * 0.555, h * 0.185), w * 0.007, _creamPaint);
  }
}
