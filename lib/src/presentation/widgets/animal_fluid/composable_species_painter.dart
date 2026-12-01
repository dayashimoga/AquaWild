import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../domain/models/wildlife_catalog_v3.dart';
import '../../../domain/models/wildlife_species_v3.dart';
import 'species_accessory_painter.dart';

/// Data-driven, zero-allocation vector silhouette, underlay, and exterior painter engine
/// covering all 6 [CreatureVectorArchetype] families for the 36+ Tier 1-2 species.
class ComposableSpeciesPainter {
  ComposableSpeciesPainter._();

  // Pre-allocated paints reused across frames for 60/120 FPS performance
  static final Paint _fillPaint = Paint()..style = PaintingStyle.fill;
  static final Paint _strokePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  static final Paint _eyePaint = Paint()
    ..style = PaintingStyle.fill
    ..color = const Color(0xFF1A1A2E);
  static final Paint _catchlightPaint = Paint()
    ..style = PaintingStyle.fill
    ..color = Colors.white;
  static final Paint _blushPaint = Paint()..style = PaintingStyle.fill;

  /// Returns a custom archetype [Path] if [id] belongs to the expanded v3.0 catalog
  /// (and isn't already handled by a bespoke core/storybook silhouette).
  static Path? tryBuildArchetypePath(String id, Size size) {
    final entry = WildlifeCatalogV3.tryFindEntry(id);
    if (entry == null) return null;

    switch (entry.archetype) {
      case CreatureVectorArchetype.exoticPerchingBird:
        return _buildExoticPerchingBirdPath(entry, size);
      case CreatureVectorArchetype.waterfowlSeabird:
        return _buildWaterfowlSeabirdPath(entry, size);
      case CreatureVectorArchetype.arborealPandaBear:
        return _buildArborealBearMarsupialPath(entry, size);
      case CreatureVectorArchetype.felineCarnivore:
        return _buildFelineCanidPath(entry, size);
      case CreatureVectorArchetype.aquaticAmphibian:
        return _buildAquaticReptilePath(entry, size);
      case CreatureVectorArchetype.ungulateCamelid:
        return _buildUngulatePath(entry, size);
    }
  }

  /// Paints species-specific layered gradient fur/plumage inside the clipped silhouette.
  static bool tryDrawArchetypeUnderlay(
    Canvas canvas,
    Size size,
    Rect bounds,
    String id,
  ) {
    final entry = WildlifeCatalogV3.tryFindEntry(id);
    if (entry == null) return false;

    final w = size.width;
    final h = size.height;
    final primary = entry.animal.accentColor;
    final secondary = entry.secondaryColor;
    final belly = entry.bellyColor;

    // 1. Base vertical coat/plumage gradient
    _fillPaint.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [primary, Color.lerp(primary, secondary, 0.45)!, secondary],
      stops: const [0.0, 0.55, 1.0],
    ).createShader(bounds);
    canvas.drawRect(bounds, _fillPaint);
    _fillPaint.shader = null;

    // 2. Luminous breast / belly apron
    _fillPaint.color = belly.withValues(alpha: 0.88);
    if (entry.archetype == CreatureVectorArchetype.exoticPerchingBird ||
        entry.archetype == CreatureVectorArchetype.waterfowlSeabird) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w * 0.50, h * 0.56),
          width: w * 0.34,
          height: h * 0.40,
        ),
        _fillPaint,
      );
    } else {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w * 0.50, h * 0.65),
          width: w * 0.44,
          height: h * 0.42,
        ),
        _fillPaint,
      );
    }

    // 3. Pattern overlays tailored by species displayPattern
    _drawPatternAccents(canvas, size, entry);
    return true;
  }

  /// Paints storybook exterior plumage details, beaks, crests, fins, ears & blinking eyes.
  static bool tryDrawArchetypeExterior(
    Canvas canvas,
    Size size,
    String id,
    double time,
    bool reducedMotion,
  ) {
    final entry = WildlifeCatalogV3.tryFindEntry(id);
    if (entry == null) return false;

    switch (entry.archetype) {
      case CreatureVectorArchetype.exoticPerchingBird:
        _drawExoticBirdExterior(canvas, size, entry, time, reducedMotion);
        break;
      case CreatureVectorArchetype.waterfowlSeabird:
        _drawWaterfowlExterior(canvas, size, entry, time, reducedMotion);
        break;
      case CreatureVectorArchetype.arborealPandaBear:
        _drawArborealBearExterior(canvas, size, entry, time, reducedMotion);
        break;
      case CreatureVectorArchetype.felineCarnivore:
        _drawFelineCanidExterior(canvas, size, entry, time, reducedMotion);
        break;
      case CreatureVectorArchetype.aquaticAmphibian:
        _drawAquaticReptileExterior(canvas, size, entry, time, reducedMotion);
        break;
      case CreatureVectorArchetype.ungulateCamelid:
        _drawUngulateExterior(canvas, size, entry, time, reducedMotion);
        break;
    }

    SpeciesAccessoryPainter.tryDrawAccessory(
      canvas,
      size,
      entry.traits.signatureAccessory,
      time: time,
      reducedMotion: reducedMotion,
    );
    return true;
  }

  // ---------------------------------------------------------------------------
  // ARCHETYPE PATH BUILDERS
  // ---------------------------------------------------------------------------

  static Path _buildExoticPerchingBirdPath(
    WildlifeSpeciesEntry entry,
    Size size,
  ) {
    final w = size.width;
    final h = size.height;
    final path = Path();
    final isOwl = entry.id == 'snowy_owl' || entry.id == 'kakapo_owl_parrot';
    final hasLongTrain =
        entry.id == 'indian_peacock' ||
        entry.id == 'scarlet_macaw' ||
        entry.id == 'resplendent_quetzal';

    if (isOwl) {
      // Plump rounded owl / kakapo silhouette with subtle ear tuft shoulders
      path.moveTo(w * 0.34, h * 0.92);
      path.cubicTo(w * 0.22, h * 0.84, w * 0.20, h * 0.56, w * 0.26, h * 0.36);
      path.cubicTo(w * 0.24, h * 0.20, w * 0.29, h * 0.10, w * 0.36, h * 0.14);
      path.quadraticBezierTo(w * 0.50, h * 0.11, w * 0.64, h * 0.14);
      path.cubicTo(w * 0.71, h * 0.10, w * 0.76, h * 0.20, w * 0.74, h * 0.36);
      path.cubicTo(w * 0.80, h * 0.56, w * 0.78, h * 0.84, w * 0.66, h * 0.92);
      path.quadraticBezierTo(w * 0.50, h * 0.96, w * 0.34, h * 0.92);
      path.close();
      return path;
    }

    // Poised tropical bird with arched head, chest, folded wings & tail ribbon
    final tailBottom = hasLongTrain ? h * 0.96 : h * 0.90;
    path.moveTo(w * 0.36, tailBottom);
    path.cubicTo(w * 0.26, h * 0.82, w * 0.22, h * 0.56, w * 0.28, h * 0.34);
    path.cubicTo(w * 0.31, h * 0.18, w * 0.40, h * 0.10, w * 0.50, h * 0.10);
    path.cubicTo(w * 0.62, h * 0.10, w * 0.70, h * 0.19, w * 0.72, h * 0.34);
    path.cubicTo(w * 0.78, h * 0.54, w * 0.74, h * 0.78, w * 0.64, tailBottom);
    path.quadraticBezierTo(w * 0.50, h * 0.95, w * 0.36, tailBottom);
    path.close();
    return path;
  }

  static Path _buildWaterfowlSeabirdPath(
    WildlifeSpeciesEntry entry,
    Size size,
  ) {
    final w = size.width;
    final h = size.height;
    final path = Path();
    final isTallWader =
        entry.id == 'greater_flamingo' || entry.id == 'grey_crowned_crane';

    if (isTallWader) {
      // Graceful S-curved wader silhouette (Flamingo / Crowned Crane)
      path.moveTo(w * 0.34, h * 0.93);
      path.cubicTo(w * 0.22, h * 0.82, w * 0.24, h * 0.56, w * 0.38, h * 0.46);
      path.cubicTo(w * 0.44, h * 0.34, w * 0.38, h * 0.18, w * 0.46, h * 0.10);
      path.cubicTo(w * 0.54, h * 0.08, w * 0.60, h * 0.15, w * 0.58, h * 0.24);
      path.cubicTo(w * 0.55, h * 0.34, w * 0.64, h * 0.44, w * 0.74, h * 0.54);
      path.cubicTo(w * 0.82, h * 0.66, w * 0.76, h * 0.86, w * 0.64, h * 0.93);
      path.quadraticBezierTo(w * 0.50, h * 0.96, w * 0.34, h * 0.93);
      path.close();
      return path;
    }

    // Tuxedo seabird / Atlantic Puffin rounded vessel contour
    path.moveTo(w * 0.32, h * 0.93);
    path.cubicTo(w * 0.21, h * 0.80, w * 0.22, h * 0.50, w * 0.31, h * 0.34);
    path.cubicTo(w * 0.32, h * 0.17, w * 0.40, h * 0.10, w * 0.50, h * 0.10);
    path.cubicTo(w * 0.61, h * 0.10, w * 0.68, h * 0.18, w * 0.69, h * 0.34);
    path.cubicTo(w * 0.78, h * 0.50, w * 0.79, h * 0.80, w * 0.68, h * 0.93);
    path.quadraticBezierTo(w * 0.50, h * 0.96, w * 0.32, h * 0.93);
    path.close();
    return path;
  }

  static Path _buildArborealBearMarsupialPath(
    WildlifeSpeciesEntry entry,
    Size size,
  ) {
    final w = size.width;
    final h = size.height;
    final path = Path();
    final tallEars = entry.id == 'red_kangaroo';
    final bigRoundEars = entry.id == 'koala' || entry.id == 'giant_panda';

    path.moveTo(w * 0.26, h * 0.94);
    path.cubicTo(w * 0.18, h * 0.82, w * 0.20, h * 0.52, w * 0.30, h * 0.38);

    // Left ear
    if (tallEars) {
      path.cubicTo(w * 0.24, h * 0.24, w * 0.22, h * 0.08, w * 0.32, h * 0.07);
      path.cubicTo(w * 0.38, h * 0.08, w * 0.40, h * 0.16, w * 0.42, h * 0.20);
    } else if (bigRoundEars) {
      path.cubicTo(w * 0.16, h * 0.32, w * 0.16, h * 0.12, w * 0.28, h * 0.10);
      path.cubicTo(w * 0.35, h * 0.09, w * 0.39, h * 0.14, w * 0.41, h * 0.17);
    } else {
      path.cubicTo(w * 0.23, h * 0.24, w * 0.24, h * 0.11, w * 0.34, h * 0.11);
    }

    path.quadraticBezierTo(w * 0.50, h * 0.12, w * 0.59, h * 0.17);

    // Right ear
    if (tallEars) {
      path.cubicTo(w * 0.60, h * 0.12, w * 0.64, h * 0.06, w * 0.70, h * 0.08);
      path.cubicTo(w * 0.78, h * 0.11, w * 0.74, h * 0.28, w * 0.70, h * 0.38);
    } else if (bigRoundEars) {
      path.cubicTo(w * 0.61, h * 0.14, w * 0.65, h * 0.09, w * 0.72, h * 0.10);
      path.cubicTo(w * 0.84, h * 0.12, w * 0.84, h * 0.32, w * 0.70, h * 0.38);
    } else {
      path.cubicTo(w * 0.76, h * 0.11, w * 0.77, h * 0.24, w * 0.70, h * 0.38);
    }

    path.cubicTo(w * 0.80, h * 0.52, w * 0.82, h * 0.82, w * 0.74, h * 0.94);
    path.quadraticBezierTo(w * 0.50, h * 0.97, w * 0.26, h * 0.94);
    path.close();
    return path;
  }

  static Path _buildFelineCanidPath(WildlifeSpeciesEntry entry, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path();
    final isFennec = entry.displayPattern == 'oversized_ears';
    final earPeakY = isFennec ? h * 0.05 : h * 0.09;
    final earSpread = isFennec ? 0.18 : 0.25;

    path.moveTo(w * 0.28, h * 0.94);
    // Fluffy arched side tail
    path.cubicTo(w * 0.16, h * 0.90, w * 0.10, h * 0.72, w * 0.18, h * 0.58);
    path.cubicTo(w * 0.24, h * 0.52, w * 0.28, h * 0.58, w * 0.30, h * 0.64);
    // Neck & cheek
    path.cubicTo(w * 0.26, h * 0.52, w * 0.28, h * 0.38, w * 0.31, h * 0.31);
    // Left pointed ear
    path.cubicTo(w * earSpread, h * 0.22, w * earSpread, earPeakY, w * 0.33, h * 0.08);
    path.lineTo(w * 0.42, h * 0.16);
    path.quadraticBezierTo(w * 0.50, h * 0.14, w * 0.58, h * 0.16);
    // Right pointed ear
    path.lineTo(w * 0.67, h * 0.08);
    path.cubicTo(
      w * (1.0 - earSpread),
      earPeakY,
      w * (1.0 - earSpread),
      h * 0.22,
      w * 0.69,
      h * 0.31,
    );
    path.cubicTo(w * 0.75, h * 0.45, w * 0.78, h * 0.75, w * 0.72, h * 0.94);
    path.quadraticBezierTo(w * 0.50, h * 0.97, w * 0.28, h * 0.94);
    path.close();
    return path;
  }

  static Path _buildAquaticReptilePath(WildlifeSpeciesEntry entry, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path();
    // Rounded aquatic body with side flipper shoulders & tapered tail base
    path.moveTo(w * 0.34, h * 0.94);
    path.cubicTo(w * 0.22, h * 0.86, w * 0.16, h * 0.66, w * 0.20, h * 0.52);
    path.cubicTo(w * 0.24, h * 0.44, w * 0.29, h * 0.42, w * 0.31, h * 0.34);
    path.cubicTo(w * 0.31, h * 0.18, w * 0.39, h * 0.10, w * 0.50, h * 0.10);
    path.cubicTo(w * 0.61, h * 0.10, w * 0.69, h * 0.18, w * 0.69, h * 0.34);
    path.cubicTo(w * 0.71, h * 0.42, w * 0.76, h * 0.44, w * 0.80, h * 0.52);
    path.cubicTo(w * 0.84, h * 0.66, w * 0.78, h * 0.86, w * 0.66, h * 0.94);
    path.quadraticBezierTo(w * 0.50, h * 0.97, w * 0.34, h * 0.94);
    path.close();
    return path;
  }

  static Path _buildUngulatePath(WildlifeSpeciesEntry entry, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path();
    path.moveTo(w * 0.32, h * 0.94);
    path.cubicTo(w * 0.24, h * 0.76, w * 0.28, h * 0.50, w * 0.38, h * 0.38);
    path.cubicTo(w * 0.38, h * 0.20, w * 0.38, h * 0.10, w * 0.44, h * 0.08);
    path.quadraticBezierTo(w * 0.50, h * 0.07, w * 0.56, h * 0.08);
    path.cubicTo(w * 0.62, h * 0.10, w * 0.62, h * 0.20, w * 0.62, h * 0.38);
    path.cubicTo(w * 0.72, h * 0.50, w * 0.76, h * 0.76, w * 0.68, h * 0.94);
    path.quadraticBezierTo(w * 0.50, h * 0.96, w * 0.32, h * 0.94);
    path.close();
    return path;
  }

  // ---------------------------------------------------------------------------
  // PATTERN ACCENTS (UNDERLAY)
  // ---------------------------------------------------------------------------

  static void _drawPatternAccents(
    Canvas canvas,
    Size size,
    WildlifeSpeciesEntry entry,
  ) {
    final w = size.width;
    final h = size.height;
    switch (entry.displayPattern) {
      case 'macaw_tricolor':
        _fillPaint.color = entry.bellyColor.withValues(alpha: 0.9);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(w * 0.27, h * 0.55), width: w * 0.14, height: h * 0.22),
          _fillPaint,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(w * 0.73, h * 0.55), width: w * 0.14, height: h * 0.22),
          _fillPaint,
        );
        _fillPaint.color = entry.secondaryColor.withValues(alpha: 0.9);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(w * 0.28, h * 0.70), width: w * 0.12, height: h * 0.20),
          _fillPaint,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(w * 0.72, h * 0.70), width: w * 0.12, height: h * 0.20),
          _fillPaint,
        );
        break;
      case 'peacock_ocelli':
        for (int i = 0; i < 4; i++) {
          final cx = w * (0.28 + i * 0.14);
          final cy = h * (0.76 + (i.isEven ? 0.03 : -0.02));
          _fillPaint.color = const Color(0xFFFFD54F).withValues(alpha: 0.85);
          canvas.drawCircle(Offset(cx, cy), w * 0.042, _fillPaint);
          _fillPaint.color = const Color(0xFF0D47A1);
          canvas.drawCircle(Offset(cx, cy), w * 0.024, _fillPaint);
        }
        break;
      case 'panda_patches':
        // Classic giant panda charcoal shoulder harness
        _fillPaint.color = const Color(0xFF1E1E24);
        canvas.drawRect(
          Rect.fromLTWH(w * 0.16, h * 0.36, w * 0.68, h * 0.11),
          _fillPaint,
        );
        break;
      case 'owl_barred':
      case 'moss_mottled':
        _strokePaint
          ..color = entry.secondaryColor.withValues(alpha: 0.45)
          ..strokeWidth = 2.0;
        for (int row = 0; row < 3; row++) {
          final y = h * (0.48 + row * 0.10);
          canvas.drawLine(Offset(w * 0.36, y), Offset(w * 0.46, y + 3), _strokePaint);
          canvas.drawLine(Offset(w * 0.54, y + 3), Offset(w * 0.64, y), _strokePaint);
        }
        break;
      default:
        break;
    }
  }

  // ---------------------------------------------------------------------------
  // EXTERIOR DETAILS PER ARCHETYPE
  // ---------------------------------------------------------------------------

  static void _drawExoticBirdExterior(
    Canvas canvas,
    Size size,
    WildlifeSpeciesEntry entry,
    double time,
    bool reducedMotion,
  ) {
    final w = size.width;
    final h = size.height;

    // 1. Species Crest / Crown Plumes
    if (entry.id == 'indian_peacock' || entry.id == 'resplendent_quetzal') {
      _strokePaint
        ..color = entry.animal.accentColor
        ..strokeWidth = 2.0;
      for (final dx in [-0.04, 0.0, 0.04]) {
        canvas.drawLine(
          Offset(w * 0.50, h * 0.11),
          Offset(w * (0.50 + dx), h * 0.04),
          _strokePaint,
        );
        _fillPaint.color = entry.secondaryColor;
        canvas.drawCircle(Offset(w * (0.50 + dx), h * 0.035), 2.8, _fillPaint);
      }
    } else if (entry.id == 'snowy_owl') {
      // Soft facial disc
      _strokePaint
        ..color = entry.secondaryColor.withValues(alpha: 0.35)
        ..strokeWidth = 1.8;
      canvas.drawCircle(Offset(w * 0.43, h * 0.24), w * 0.065, _strokePaint);
      canvas.drawCircle(Offset(w * 0.57, h * 0.24), w * 0.065, _strokePaint);
    }

    // 2. Folded Wings Outline
    _strokePaint
      ..color = entry.secondaryColor.withValues(alpha: 0.55)
      ..strokeWidth = 2.0;
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.31, h * 0.58), width: w * 0.14, height: h * 0.26),
      math.pi * 0.4,
      math.pi * 1.1,
      false,
      _strokePaint,
    );
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.69, h * 0.58), width: w * 0.14, height: h * 0.26),
      -math.pi * 0.5,
      math.pi * 1.1,
      false,
      _strokePaint,
    );

    // 3. Storybook Eyes & Soft Blush
    _drawBlinkingStorybookEyes(
      canvas,
      Offset(w * 0.42, h * 0.23),
      Offset(w * 0.58, h * 0.23),
      entry.animal.accentColor,
      time,
      reducedMotion,
    );

    // 4. Tailored Bird Bill
    if (entry.id == 'keel_billed_toucan') {
      final bill = Path()
        ..moveTo(w * 0.50, h * 0.22)
        ..cubicTo(w * 0.72, h * 0.20, w * 0.78, h * 0.29, w * 0.68, h * 0.32)
        ..lineTo(w * 0.50, h * 0.28)
        ..close();
      _fillPaint.color = entry.beakOrMuzzleColor;
      canvas.drawPath(bill, _fillPaint);
      _fillPaint.color = const Color(0xFFFF6D00);
      canvas.drawCircle(Offset(w * 0.71, h * 0.27), 3.6, _fillPaint);
    } else if (entry.id == 'azure_kingfisher' ||
        entry.id == 'ruby_throated_hummingbird') {
      final needle = Path()
        ..moveTo(w * 0.48, h * 0.25)
        ..lineTo(w * 0.68, h * 0.27)
        ..lineTo(w * 0.48, h * 0.29)
        ..close();
      _fillPaint.color = entry.beakOrMuzzleColor;
      canvas.drawPath(needle, _fillPaint);
    } else {
      final beak = Path()
        ..moveTo(w * 0.47, h * 0.25)
        ..lineTo(w * 0.53, h * 0.25)
        ..lineTo(w * 0.50, h * 0.31)
        ..close();
      _fillPaint.color = entry.beakOrMuzzleColor;
      canvas.drawPath(beak, _fillPaint);
    }
  }

  static void _drawWaterfowlExterior(
    Canvas canvas,
    Size size,
    WildlifeSpeciesEntry entry,
    double time,
    bool reducedMotion,
  ) {
    final w = size.width;
    final h = size.height;

    // Signature Crest for Grey Crowned Crane
    if (entry.id == 'grey_crowned_crane') {
      _strokePaint
        ..color = const Color(0xFFFFD54F)
        ..strokeWidth = 2.0;
      for (int i = -2; i <= 2; i++) {
        canvas.drawLine(
          Offset(w * 0.51, h * 0.09),
          Offset(w * (0.51 + i * 0.03), h * 0.03),
          _strokePaint,
        );
      }
    }

    _drawBlinkingStorybookEyes(
      canvas,
      Offset(w * 0.45, h * 0.17),
      Offset(w * 0.56, h * 0.17),
      entry.animal.accentColor,
      time,
      reducedMotion,
    );

    // Distinct Wader / Puffin Bill
    final bill = Path()
      ..moveTo(w * 0.56, h * 0.17)
      ..lineTo(w * 0.69, h * 0.20)
      ..lineTo(w * 0.56, h * 0.22)
      ..close();
    _fillPaint.color = entry.beakOrMuzzleColor;
    canvas.drawPath(bill, _fillPaint);
  }

  static void _drawArborealBearExterior(
    Canvas canvas,
    Size size,
    WildlifeSpeciesEntry entry,
    double time,
    bool reducedMotion,
  ) {
    final w = size.width;
    final h = size.height;

    // Giant Panda dark eye patches
    if (entry.id == 'giant_panda') {
      _fillPaint.color = const Color(0xFF1E1E24);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(w * 0.42, h * 0.25), width: 14, height: 11),
        _fillPaint,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(w * 0.58, h * 0.25), width: 14, height: 11),
        _fillPaint,
      );
    }

    // Inner cream ear ovals
    _fillPaint.color = entry.bellyColor.withValues(alpha: 0.78);
    canvas.drawCircle(Offset(w * 0.30, h * 0.16), w * 0.04, _fillPaint);
    canvas.drawCircle(Offset(w * 0.70, h * 0.16), w * 0.04, _fillPaint);

    _drawBlinkingStorybookEyes(
      canvas,
      Offset(w * 0.42, h * 0.25),
      Offset(w * 0.58, h * 0.25),
      entry.animal.accentColor,
      time,
      reducedMotion,
      eyeFill: entry.id == 'giant_panda' ? Colors.white : const Color(0xFF1A1A2E),
    );

    // Koala big oval nose vs bear snout nose
    _fillPaint.color = entry.beakOrMuzzleColor;
    if (entry.id == 'koala') {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(w * 0.50, h * 0.30), width: 13, height: 16),
        _fillPaint,
      );
    } else {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(w * 0.50, h * 0.30), width: 9, height: 6),
        _fillPaint,
      );
    }
  }

  static void _drawFelineCanidExterior(
    Canvas canvas,
    Size size,
    WildlifeSpeciesEntry entry,
    double time,
    bool reducedMotion,
  ) {
    final w = size.width;
    final h = size.height;
    // Inner ear peach triangles
    _fillPaint.color = const Color(0xFFFFCCBC).withValues(alpha: 0.85);
    canvas.drawCircle(Offset(w * 0.32, h * 0.15), w * 0.032, _fillPaint);
    canvas.drawCircle(Offset(w * 0.68, h * 0.15), w * 0.032, _fillPaint);

    _drawBlinkingStorybookEyes(
      canvas,
      Offset(w * 0.43, h * 0.25),
      Offset(w * 0.57, h * 0.25),
      entry.animal.accentColor,
      time,
      reducedMotion,
    );

    _fillPaint.color = entry.beakOrMuzzleColor;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.50, h * 0.30), width: 8, height: 5.5),
      _fillPaint,
    );
  }

  static void _drawAquaticReptileExterior(
    Canvas canvas,
    Size size,
    WildlifeSpeciesEntry entry,
    double time,
    bool reducedMotion,
  ) {
    final w = size.width;
    final h = size.height;

    if (entry.displayPattern == 'dorsal_spines') {
      _fillPaint.color = const Color(0xFF81C784);
      for (int i = 0; i < 4; i++) {
        canvas.drawCircle(Offset(w * 0.50, h * (0.09 + i * 0.06)), 3.0, _fillPaint);
      }
    }

    _drawBlinkingStorybookEyes(
      canvas,
      Offset(w * 0.42, h * 0.24),
      Offset(w * 0.58, h * 0.24),
      entry.animal.accentColor,
      time,
      reducedMotion,
    );

    if (entry.id == 'platypus') {
      _fillPaint.color = entry.beakOrMuzzleColor;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(w * 0.50, h * 0.31), width: 22, height: 10),
          const Radius.circular(6),
        ),
        _fillPaint,
      );
    } else {
      _fillPaint.color = entry.beakOrMuzzleColor;
      canvas.drawCircle(Offset(w * 0.50, h * 0.30), 3.2, _fillPaint);
    }
  }

  static void _drawUngulateExterior(
    Canvas canvas,
    Size size,
    WildlifeSpeciesEntry entry,
    double time,
    bool reducedMotion,
  ) {
    final w = size.width;
    final h = size.height;
    _drawBlinkingStorybookEyes(
      canvas,
      Offset(w * 0.44, h * 0.16),
      Offset(w * 0.56, h * 0.16),
      entry.animal.accentColor,
      time,
      reducedMotion,
    );
    _fillPaint.color = entry.beakOrMuzzleColor;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.50, h * 0.21), width: 10, height: 6),
      _fillPaint,
    );
  }

  static void _drawBlinkingStorybookEyes(
    Canvas canvas,
    Offset leftEye,
    Offset rightEye,
    Color blushAccent,
    double time,
    bool reducedMotion, {
    Color eyeFill = const Color(0xFF1A1A2E),
  }) {
    final bool isBlinking = !reducedMotion && ((time * 0.62) % 4.1) < 0.17;
    if (isBlinking) {
      _strokePaint
        ..color = eyeFill
        ..strokeWidth = 2.0;
      canvas.drawLine(
        Offset(leftEye.dx - 3.5, leftEye.dy),
        Offset(leftEye.dx + 3.5, leftEye.dy),
        _strokePaint,
      );
      canvas.drawLine(
        Offset(rightEye.dx - 3.5, rightEye.dy),
        Offset(rightEye.dx + 3.5, rightEye.dy),
        _strokePaint,
      );
    } else {
      _fillPaint.color = eyeFill;
      canvas.drawCircle(leftEye, 3.6, _fillPaint);
      canvas.drawCircle(rightEye, 3.6, _fillPaint);
      // Warm glossy catchlights
      if (eyeFill != Colors.white) {
        canvas.drawCircle(leftEye + const Offset(-1.0, -1.0), 1.3, _catchlightPaint);
        canvas.drawCircle(rightEye + const Offset(-1.0, -1.0), 1.3, _catchlightPaint);
      } else {
        canvas.drawCircle(leftEye, 1.8, _eyePaint);
        canvas.drawCircle(rightEye, 1.8, _eyePaint);
      }
    }

    // Soft rosy cheek blush
    _blushPaint.color = blushAccent.withValues(alpha: 0.28);
    canvas.drawCircle(leftEye + const Offset(-6, 5), 4.2, _blushPaint);
    canvas.drawCircle(rightEye + const Offset(6, 5), 4.2, _blushPaint);
  }
}
