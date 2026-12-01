import 'dart:ui' as ui;
import 'package:aquawild/src/presentation/widgets/pool/pool_water_simulation_painter.dart';
import 'package:aquawild/src/presentation/widgets/pool/ripple_emitter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Subphase 2.2.1: Organic Sanctuary Diorama Habitat Tests', () {
    test('PoolWaterSimulationPainter renders lush diorama under < 2.0ms/frame budget', () {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      const size = Size(412, 892);
      final ripples = [
        WaterRipple(origin: const Offset(180, 320), startTimeSeconds: 0.1, maxRadius: 180.0),
      ];

      // Warm-up pass (populates shader cache)
      PoolWaterSimulationPainter(time: 0.5, ripples: ripples).paint(canvas, size);

      final stopwatch = Stopwatch()..start();
      for (int f = 0; f < 100; f++) {
        PoolWaterSimulationPainter(
          time: f * 0.016,
          ripples: ripples,
        ).paint(canvas, size);
      }
      stopwatch.stop();

      final avgMs = (stopwatch.elapsedMicroseconds / 100.0) / 1000.0;
      expect(avgMs, lessThan(2.0),
          reason: 'Diorama raster took ${avgMs.toStringAsFixed(3)} ms/frame (must stay < 2.0ms)');
    });

    test('Custom biome palette triggers shouldRepaint correctly', () {
      const p1 = <WaterRipple>[];
      final a = PoolWaterSimulationPainter(
        time: 1.0,
        ripples: p1,
        waterShallowColor: const Color(0xFF00796B),
      );
      final b = PoolWaterSimulationPainter(
        time: 1.0,
        ripples: p1,
        waterShallowColor: const Color(0xFF00B4D8),
      );
      expect(a.shouldRepaint(b), isTrue);
    });

    test('Reduced motion renders tranquil static diorama cleanly without errors', () {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      const size = Size(390, 844);

      PoolWaterSimulationPainter(
        time: 4.5,
        ripples: const [],
        reducedMotion: true,
      ).paint(canvas, size);
    });
  });
}
