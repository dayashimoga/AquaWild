import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../domain/models/beverage_type.dart';
import '../../../domain/models/fluid_layer.dart';

/// Zero-allocation renderer for floating botanical/fruit/ice/foam inclusions
/// inside luminous stratified hydration vessels.
/// Strictly respects `reducedMotion` and caps particle density for 60/120 FPS.
class FluidInclusionParticles {
  final Paint _iceFillPaint = Paint()..style = PaintingStyle.fill;
  final Paint _iceEdgePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2
    ..color = const Color(0x99FFFFFF);
  final Paint _yuzuRindPaint = Paint()
    ..style = PaintingStyle.fill
    ..color = const Color(0xFFFFB300);
  final Paint _yuzuPulpPaint = Paint()
    ..style = PaintingStyle.fill
    ..color = const Color(0xFFFFF176);
  final Paint _yuzuSpokePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.0
    ..color = const Color(0xDDFFFDE7);
  final Paint _leafFillPaint = Paint()..style = PaintingStyle.fill;
  final Paint _leafVeinPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.9
    ..strokeCap = StrokeCap.round
    ..color = const Color(0x88E8F5E9);
  final Paint _foamPaint = Paint()..style = PaintingStyle.fill;

  /// Paints buoyant beverage-specific inclusions (ice cubes, yuzu slices,
  /// botanical tea/mint leaves, or micro-foam orbs) within the fluid layers.
  void paintInclusions({
    required Canvas canvas,
    required Size size,
    required List<FluidLayer> layers,
    required List<Offset> surfacePoints,
    required List<double> layerTops,
    required double time,
    required bool reducedMotion,
    required double interactionPulse,
  }) {
    if (layers.isEmpty || surfacePoints.isEmpty || layerTops.isEmpty) return;

    const int maxTotalInclusions = 8;
    int renderedCount = 0;

    // Render from top stratum downward so surface ice/botanicals stay prioritized.
    for (int l = layers.length - 1; l >= 0; l--) {
      if (renderedCount >= maxTotalInclusions) break;

      final layer = layers[l];
      final double topY = layerTops[l];
      final double bottomY = (l == 0) ? size.height : layerTops[l - 1];
      final double layerH = bottomY - topY;
      if (layerH < 14.0) continue;

      final int slotsForLayer = (l == layers.length - 1) ? 3 : 2;
      for (int p = 0; p < slotsForLayer; p++) {
        if (renderedCount >= maxTotalInclusions) break;
        renderedCount++;

        final double u = 0.24 + ((p + (l * 0.37)) % 3) * 0.24;
        final int col =
            (u * (surfacePoints.length - 1)).round().clamp(0, surfacePoints.length - 1);
        final double waveOffsetY = l == layers.length - 1
            ? (surfacePoints[col].dy - topY)
            : 0.0;

        final double driftX = reducedMotion
            ? 0.0
            : math.sin(time * 1.15 + p * 2.1 + l) * (size.width * 0.025);
        final double bobY = reducedMotion
            ? 0.0
            : math.cos(time * 2.1 + p * 1.7 + l) *
                (2.4 + (interactionPulse * 4.5));

        final double centerX = (size.width * u) + driftX;
        final double baseDepthFraction =
            (layer.beverage.category == BeverageCategory.water ||
                    layer.beverage.category == BeverageCategory.electrolyte)
                ? (0.16 + p * 0.12)
                : (0.28 + p * 0.22);
        final double centerY = (topY +
                waveOffsetY +
                math.min(layerH * baseDepthFraction, layerH - 8.0) +
                bobY)
            .clamp(topY + 6.0, bottomY - 6.0);
        final double tilt = reducedMotion
            ? (p - 1) * 0.18
            : math.sin(time * 1.4 + p * 1.9) * 0.28;

        switch (layer.beverage.category) {
          case BeverageCategory.water:
          case BeverageCategory.electrolyte:
            _drawIceCube(
              canvas,
              Offset(centerX, centerY),
              size.width * 0.044,
              tilt,
            );
            break;
          case BeverageCategory.juice:
            _drawCitrusWheel(
              canvas,
              Offset(centerX, centerY),
              size.width * 0.046,
              tilt,
            );
            break;
          case BeverageCategory.tea:
          case BeverageCategory.wellness:
            if (layer.beverage.id == 'kombucha') {
              _drawCitrusWheel(
                canvas,
                Offset(centerX, centerY),
                size.width * 0.042,
                tilt,
              );
            } else {
              _drawBotanicalLeaf(
                canvas,
                Offset(centerX, centerY),
                size.width * 0.048,
                tilt,
                layer.beverage.primaryColor,
              );
            }
            break;
          case BeverageCategory.coffee:
          case BeverageCategory.dairy:
            _drawFoamOrb(
              canvas,
              Offset(centerX, centerY),
              size.width * 0.028,
              layer.beverage.gradientColors.first,
            );
            break;
        }
      }
    }
  }

  void _drawIceCube(
    Canvas canvas,
    Offset center,
    double halfSide,
    double angle,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);

    final RRect rect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset.zero,
        width: halfSide * 1.9,
        height: halfSide * 1.9,
      ),
      Radius.circular(halfSide * 0.42),
    );
    _iceFillPaint.color = const Color(0x42FFFFFF);
    canvas.drawRRect(rect, _iceFillPaint);
    canvas.drawRRect(rect, _iceEdgePaint);

    // Corner glint inside ice crystal
    _foamPaint.color = const Color(0xAAFFFFFF);
    canvas.drawCircle(
      Offset(-halfSide * 0.42, -halfSide * 0.42),
      halfSide * 0.22,
      _foamPaint,
    );
    canvas.restore();
  }

  void _drawCitrusWheel(
    Canvas canvas,
    Offset center,
    double radius,
    double angle,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);

    canvas.drawCircle(centerOffsetZero, radius, _yuzuRindPaint);
    canvas.drawCircle(centerOffsetZero, radius * 0.80, _yuzuPulpPaint);

    for (int s = 0; s < 6; s++) {
      final double theta = (s * math.pi) / 3.0;
      canvas.drawLine(
        Offset.zero,
        Offset(math.cos(theta) * radius * 0.78, math.sin(theta) * radius * 0.78),
        _yuzuSpokePaint,
      );
    }
    canvas.restore();
  }

  static const Offset centerOffsetZero = Offset.zero;

  void _drawBotanicalLeaf(
    Canvas canvas,
    Offset center,
    double length,
    double angle,
    Color tint,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);

    final Path leaf = Path()
      ..moveTo(-length, 0)
      ..quadraticBezierTo(0, -length * 0.75, length, 0)
      ..quadraticBezierTo(0, length * 0.75, -length, 0)
      ..close();

    _leafFillPaint.color =
        Color.lerp(tint, const Color(0xFF43A047), 0.55)!.withValues(alpha: 0.78);
    canvas.drawPath(leaf, _leafFillPaint);
    canvas.drawLine(
      Offset(-length * 0.75, 0),
      Offset(length * 0.75, 0),
      _leafVeinPaint,
    );
    canvas.restore();
  }

  void _drawFoamOrb(
    Canvas canvas,
    Offset center,
    double radius,
    Color tint,
  ) {
    _foamPaint.color = tint.withValues(alpha: 0.45);
    canvas.drawCircle(center, radius, _foamPaint);
    _foamPaint.color = const Color(0x77FFFFFF);
    canvas.drawCircle(
      Offset(center.dx - radius * 0.28, center.dy - radius * 0.28),
      radius * 0.35,
      _foamPaint,
    );
  }
}
