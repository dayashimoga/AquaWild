import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../domain/models/wildlife_species_v3.dart';

/// Articulated top-quarter storybook painter for visiting airborne exotic birds
/// (defaulting to Azure Kingfisher plumage) coexisting across the sanctuary pool:
/// - Smooth flapping & gliding wing strokes synchronized to `gaitCyclePhase`
/// - Dynamic altitude shadow parallax separating bird elevation from water surface
/// - Folded resting/observing wing silhouette with alert head & blinking eye
/// - Pre-allocated Paint objects for 60/120 FPS zero-churn rendering
class SanctuaryAvianVisitorPainter extends CustomPainter {
  final WildlifeGait activeGait;
  final double gaitCyclePhase;
  final double altitude; // 0.0 perched/low, up to 1.0 high soaring
  final double headingAngle;
  final double tiltAngle;
  final bool isFacingLeft;
  final double reactionIntensity;
  final double blinkProgress;
  final Color primaryPlumageColor;
  final Color breastPlumageColor;
  final Color crestAccentColor;

  final Paint _shadowPaint = Paint()
    ..color = const Color(0x30001820)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8.0);

  final Paint _bodyPaint = Paint()..style = PaintingStyle.fill;
  final Paint _breastPaint = Paint()..style = PaintingStyle.fill;
  final Paint _wingPaint = Paint()..style = PaintingStyle.fill;
  final Paint _wingTipPaint = Paint()
    ..color = const Color(0xFF0D47A1)
    ..style = PaintingStyle.fill;
  final Paint _beakPaint = Paint()
    ..color = const Color(0xFF263238)
    ..style = PaintingStyle.fill;
  final Paint _eyePaint = Paint()
    ..color = const Color(0xFF101820)
    ..style = PaintingStyle.fill;
  final Paint _catchlightPaint = Paint()
    ..color = Colors.white
    ..style = PaintingStyle.fill;
  final Paint _chirpHaloPaint = Paint()
    ..color = const Color(0xAA80DEEA)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6;

  SanctuaryAvianVisitorPainter({
    required this.activeGait,
    this.gaitCyclePhase = 0.0,
    this.altitude = 0.0,
    this.headingAngle = 0.0,
    this.tiltAngle = 0.0,
    this.isFacingLeft = false,
    this.reactionIntensity = 0.0,
    this.blinkProgress = 0.0,
    this.primaryPlumageColor = const Color(0xFF00ACC1),
    this.breastPlumageColor = const Color(0xFFFF8F00),
    this.crestAccentColor = const Color(0xFF4DD0E1),
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double cx = size.width / 2;
    final double cy = size.height / 2;

    // 1. Altitude-coupled projected drop shadow over water surface
    final double shadowOffset = 18.0 + (altitude * 32.0);
    final double shadowScale = (1.0 - altitude * 0.32).clamp(0.55, 1.0);

    canvas.save();
    canvas.translate(cx + 6.0, cy + shadowOffset);
    canvas.scale(shadowScale, shadowScale * 0.72);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 42, height: 24),
      _shadowPaint,
    );
    canvas.restore();

    // 2. Lift bird vertically based on flight altitude
    final double liftY = -altitude * 18.0;
    final double flightScale = 1.0 + (altitude * 0.14);

    canvas.save();
    canvas.translate(cx, cy + liftY);
    canvas.scale(flightScale * (isFacingLeft ? -1.0 : 1.0), flightScale);
    canvas.rotate(tiltAngle);

    // Joyful chirp ring on touch reaction
    if (reactionIntensity > 0.05) {
      _chirpHaloPaint.color =
          crestAccentColor.withValues(alpha: reactionIntensity * 0.65);
      canvas.drawCircle(
        const Offset(24, -10),
        8.0 + (1.0 - reactionIntensity) * 14.0,
        _chirpHaloPaint,
      );
    }

    _bodyPaint.color = primaryPlumageColor;
    _breastPaint.color = breastPlumageColor;
    _wingPaint.color = primaryPlumageColor;

    // 3. Fanned Tail Feathers
    final double tailBob = activeGait == WildlifeGait.flying
        ? math.sin(gaitCyclePhase * 0.5) * 0.08
        : 0.0;
    canvas.save();
    canvas.translate(-16, 4);
    canvas.rotate(tailBob);
    final Path tailPath = Path()
      ..moveTo(0, -3)
      ..lineTo(-18, -8)
      ..lineTo(-16, 0)
      ..lineTo(-19, 7)
      ..lineTo(0, 4)
      ..close();
    canvas.drawPath(tailPath, _wingTipPaint);
    canvas.restore();

    // 4. Far Wing (when flying or reacting)
    final bool wingsOpen =
        activeGait == WildlifeGait.flying || reactionIntensity > 0.2;
    final double wingFlapAngle = wingsOpen
        ? math.sin(gaitCyclePhase) * 0.52
        : 0.0;

    if (wingsOpen) {
      canvas.save();
      canvas.translate(2, -6);
      canvas.rotate(-0.45 + wingFlapAngle);
      final Path farWing = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(-10, -24, -24, -22)
        ..quadraticBezierTo(-14, -8, -4, 4)
        ..close();
      canvas.drawPath(farWing, _wingTipPaint);
      canvas.restore();
    }

    // 5. Compact Streamlined Torso & Warm Rufous Breast
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 2), width: 32, height: 22),
      _bodyPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(4, 6), width: 22, height: 13),
      _breastPaint,
    );

    // 6. Near Wing (flapping aloft or folded neatly on back)
    canvas.save();
    if (wingsOpen) {
      canvas.translate(0, -2);
      canvas.rotate(0.20 - wingFlapAngle);
      final Path nearWing = Path()
        ..moveTo(2, 0)
        ..quadraticBezierTo(-14, -28, -28, -16)
        ..quadraticBezierTo(-18, 2, -2, 6)
        ..close();
      canvas.drawPath(nearWing, _wingPaint);
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(-16, -12), width: 14, height: 6),
        _wingTipPaint,
      );
    } else {
      final Path foldedWing = Path()
        ..moveTo(6, -4)
        ..quadraticBezierTo(-12, -6, -16, 4)
        ..quadraticBezierTo(-6, 9, 8, 3)
        ..close();
      canvas.drawPath(foldedWing, _wingTipPaint);
    }
    canvas.restore();

    // 7. Alert Crest Head, Catchlight Eye & Long Kingfisher Beak
    const Offset headCenter = Offset(14, -7);
    canvas.drawCircle(headCenter, 10.5, _bodyPaint);

    // White cheek ear-covert spot characteristic of Kingfisher
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(11, -4), width: 7, height: 4.5),
      _catchlightPaint,
    );

    // Dagger-shaped beak
    final Path beak = Path()
      ..moveTo(22, -9)
      ..lineTo(36, -6)
      ..lineTo(22, -3)
      ..close();
    canvas.drawPath(beak, _beakPaint);

    // Alert dark eye with blink support
    if (blinkProgress > 0.5) {
      canvas.drawLine(
        const Offset(15, -8),
        const Offset(19, -8),
        _beakPaint..strokeWidth = 1.6,
      );
    } else {
      canvas.drawCircle(const Offset(17, -8), 2.5, _eyePaint);
      canvas.drawCircle(const Offset(16.2, -8.8), 0.9, _catchlightPaint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant SanctuaryAvianVisitorPainter oldDelegate) {
    return oldDelegate.activeGait != activeGait ||
        oldDelegate.gaitCyclePhase != gaitCyclePhase ||
        oldDelegate.altitude != altitude ||
        oldDelegate.tiltAngle != tiltAngle ||
        oldDelegate.isFacingLeft != isFacingLeft ||
        oldDelegate.reactionIntensity != reactionIntensity ||
        oldDelegate.blinkProgress != blinkProgress;
  }
}
