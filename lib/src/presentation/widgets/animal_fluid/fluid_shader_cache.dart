import 'dart:collection';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// Bounded LRU cache for linear and radial GPU fluid gradients so
/// `AnimalFluidVesselPainter.paint()` avoids allocating `Shader` objects every frame
/// during 60/120 FPS animations across Skia, Impeller, and Web CanvasKit.
class FluidShaderCache {
  FluidShaderCache._();

  static final FluidShaderCache instance = FluidShaderCache._();

  static const int maxEntries = 64;
  final LinkedHashMap<int, ui.Shader> _cache = LinkedHashMap<int, ui.Shader>();

  int _hitCount = 0;
  int _missCount = 0;

  int get hitCount => _hitCount;
  int get missCount => _missCount;
  int get length => _cache.length;

  /// Clears all cached shaders and resets telemetry counters (useful in benchmarks/tests).
  void clear() {
    _cache.clear();
    _hitCount = 0;
    _missCount = 0;
  }

  /// Returns a cached vertical multi-stop gradient shader for a fluid stratum.
  /// Vertical bounds are quantized to 1px integer boundaries so subtle sub-pixel
  /// wave motion reuses warm GPU shaders cleanly with zero per-frame allocation.
  ui.Shader getOrCreateLinearStratumShader({
    required double topY,
    required double bottomY,
    required double width,
    required Color bottomColor,
    required Color middleColor,
    required Color topColor,
  }) {
    final double qTop = topY.roundToDouble();
    final double qBottom =
        (bottomY.roundToDouble() <= qTop) ? qTop + 1.0 : bottomY.roundToDouble();
    final double qWidth = width <= 1.0 ? 1.0 : width.roundToDouble();

    final int key = Object.hash(
      0x1A,
      qTop.toInt(),
      qBottom.toInt(),
      qWidth.toInt(),
      bottomColor.toARGB32(),
      middleColor.toARGB32(),
      topColor.toARGB32(),
    );

    final existing = _cache.remove(key);
    if (existing != null) {
      _cache[key] = existing;
      _hitCount++;
      return existing;
    }

    _missCount++;
    final shader = LinearGradient(
      begin: Alignment.bottomCenter,
      end: Alignment.topCenter,
      colors: [bottomColor, middleColor, topColor],
      stops: const [0.0, 0.55, 1.0],
    ).createShader(Rect.fromLTRB(0, qTop, qWidth, qBottom));

    _insertEvictingOldest(key, shader);
    return shader;
  }

  /// Returns a cached radial subsurface glow or meniscus shimmer shader.
  ui.Shader getOrCreateRadialGlowShader({
    required Offset center,
    required double radius,
    required Color innerColor,
    required Color outerColor,
  }) {
    final double qX = (center.dx / 2.0).roundToDouble() * 2.0;
    final double qY = (center.dy / 2.0).roundToDouble() * 2.0;
    final double qR = radius < 4.0 ? 4.0 : radius.roundToDouble();

    final int key = Object.hash(
      0x2B,
      qX.toInt(),
      qY.toInt(),
      qR.toInt(),
      innerColor.toARGB32(),
      outerColor.toARGB32(),
    );

    final existing = _cache.remove(key);
    if (existing != null) {
      _cache[key] = existing;
      _hitCount++;
      return existing;
    }

    _missCount++;
    final shader = RadialGradient(
      colors: [innerColor, outerColor],
    ).createShader(Rect.fromCircle(center: Offset(qX, qY), radius: qR));

    _insertEvictingOldest(key, shader);
    return shader;
  }

  void _insertEvictingOldest(int key, ui.Shader shader) {
    if (_cache.length >= maxEntries && _cache.isNotEmpty) {
      _cache.remove(_cache.keys.first);
    }
    _cache[key] = shader;
  }
}
