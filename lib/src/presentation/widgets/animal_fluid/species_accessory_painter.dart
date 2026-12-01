import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Modular, zero-allocation painter rendering personality headwear, scarves, crowns,
/// flower garlands, mustaches, and monocles on wildlife & exotic bird companions.
class SpeciesAccessoryPainter {
  SpeciesAccessoryPainter._();

  static final Paint _fillPaint = Paint()..style = PaintingStyle.fill;
  static final Paint _strokePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  /// Supported accessory identifiers cleanly enumerable for testing & storefront preview.
  static const List<String> supportedAccessories = [
    'explorer_cap',
    'crimson_beret',
    'golden_crown',
    'sulphur_cockatoo_crest',
    'white_mustache',
    'striped_scarf',
    'flower_lei',
    'bamboo_hat',
    'tiny_monocle',
  ];

  /// Renders [accessoryId] onto [canvas] scaled to [size]. Returns `true` if drawn.
  static bool tryDrawAccessory(
    Canvas canvas,
    Size size,
    String? accessoryId, {
    double time = 0.0,
    bool reducedMotion = false,
  }) {
    if (accessoryId == null || accessoryId.isEmpty) return false;
    final w = size.width;
    final h = size.height;

    switch (accessoryId) {
      case 'explorer_cap':
      case 'teal_explorer_cap':
      case 'teal_cap':
        _fillPaint.color = const Color(0xFF0E7C6B);
        canvas.drawArc(
          Rect.fromCenter(center: Offset(w * 0.50, h * 0.14), width: w * 0.24, height: h * 0.12),
          math.pi,
          math.pi,
          true,
          _fillPaint,
        );
        _fillPaint.color = const Color(0xFF084C42);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(w * 0.55, h * 0.14), width: w * 0.22, height: h * 0.03),
            const Radius.circular(6),
          ),
          _fillPaint,
        );
        return true;

      case 'crimson_beret':
      case 'red_french_beret':
        _fillPaint.color = const Color(0xFFD32F2F);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(w * 0.50, h * 0.11), width: w * 0.24, height: h * 0.085),
          _fillPaint,
        );
        _strokePaint
          ..color = const Color(0xFFB71C1C)
          ..strokeWidth = 2.0;
        canvas.drawLine(Offset(w * 0.50, h * 0.07), Offset(w * 0.52, h * 0.04), _strokePaint);
        return true;

      case 'golden_crown':
        final crown = Path()
          ..moveTo(w * 0.40, h * 0.13)
          ..lineTo(w * 0.42, h * 0.05)
          ..lineTo(w * 0.46, h * 0.10)
          ..lineTo(w * 0.50, h * 0.04)
          ..lineTo(w * 0.54, h * 0.10)
          ..lineTo(w * 0.58, h * 0.05)
          ..lineTo(w * 0.60, h * 0.13)
          ..close();
        _fillPaint.color = const Color(0xFFFFD54F);
        canvas.drawPath(crown, _fillPaint);
        _strokePaint
          ..color = const Color(0xFFFF8F00)
          ..strokeWidth = 1.6;
        canvas.drawPath(crown, _strokePaint);
        return true;

      case 'sulphur_cockatoo_crest':
        final sway = reducedMotion ? 0.0 : math.sin(time * 2.4) * 0.02;
        _strokePaint
          ..color = const Color(0xFFFFD600)
          ..strokeWidth = 3.0;
        for (int i = 0; i < 4; i++) {
          final dx = (i - 1.5) * 0.045;
          canvas.drawLine(
            Offset(w * 0.50, h * 0.11),
            Offset(w * (0.46 + dx + sway), h * (0.03 + i * 0.01)),
            _strokePaint,
          );
        }
        return true;

      case 'white_mustache':
        _fillPaint.color = const Color(0xFFFFFBF2);
        final left = Path()
          ..moveTo(w * 0.50, h * 0.30)
          ..cubicTo(w * 0.42, h * 0.28, w * 0.33, h * 0.36, w * 0.28, h * 0.30)
          ..cubicTo(w * 0.34, h * 0.39, w * 0.44, h * 0.34, w * 0.50, h * 0.32)
          ..close();
        final right = Path()
          ..moveTo(w * 0.50, h * 0.30)
          ..cubicTo(w * 0.58, h * 0.28, w * 0.67, h * 0.36, w * 0.72, h * 0.30)
          ..cubicTo(w * 0.66, h * 0.39, w * 0.56, h * 0.34, w * 0.50, h * 0.32)
          ..close();
        canvas.drawPath(left, _fillPaint);
        canvas.drawPath(right, _fillPaint);
        return true;

      case 'striped_scarf':
        _fillPaint.color = const Color(0xFF00ACC1);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(w * 0.50, h * 0.40), width: w * 0.34, height: h * 0.055),
            const Radius.circular(8),
          ),
          _fillPaint,
        );
        _fillPaint.color = const Color(0xFFFFF8E7);
        canvas.drawRect(
          Rect.fromCenter(center: Offset(w * 0.44, h * 0.40), width: w * 0.04, height: h * 0.055),
          _fillPaint,
        );
        canvas.drawRect(
          Rect.fromCenter(center: Offset(w * 0.56, h * 0.40), width: w * 0.04, height: h * 0.055),
          _fillPaint,
        );
        return true;

      case 'flower_lei':
        const colors = [
          Color(0xFFFF6F91),
          Color(0xFFFFD54F),
          Color(0xFF81C784),
          Color(0xFFFF8A65),
          Color(0xFF4FC3F7),
        ];
        for (int i = 0; i < colors.length; i++) {
          final px = w * (0.36 + i * 0.07);
          final py = h * (0.39 + (i.isEven ? 0.015 : 0.0));
          _fillPaint.color = colors[i];
          canvas.drawCircle(Offset(px, py), 4.2, _fillPaint);
          _fillPaint.color = Colors.white;
          canvas.drawCircle(Offset(px, py), 1.4, _fillPaint);
        }
        return true;

      case 'bamboo_hat':
        final hat = Path()
          ..moveTo(w * 0.31, h * 0.14)
          ..lineTo(w * 0.50, h * 0.03)
          ..lineTo(w * 0.69, h * 0.14)
          ..quadraticBezierTo(w * 0.50, h * 0.17, w * 0.31, h * 0.14)
          ..close();
        _fillPaint.color = const Color(0xFFD7B87E);
        canvas.drawPath(hat, _fillPaint);
        _strokePaint
          ..color = const Color(0xFF8D6E63)
          ..strokeWidth = 1.6;
        canvas.drawPath(hat, _strokePaint);
        return true;

      case 'tiny_monocle':
        _strokePaint
          ..color = const Color(0xFFFFD54F)
          ..strokeWidth = 1.8;
        canvas.drawCircle(Offset(w * 0.57, h * 0.25), 5.6, _strokePaint);
        canvas.drawLine(Offset(w * 0.625, h * 0.26), Offset(w * 0.66, h * 0.35), _strokePaint);
        return true;

      default:
        return false;
    }
  }
}
