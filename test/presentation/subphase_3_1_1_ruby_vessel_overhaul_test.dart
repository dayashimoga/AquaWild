import 'dart:ui' as ui;
import 'package:aquawild/src/domain/models/beverage_type.dart';
import 'package:aquawild/src/domain/models/fluid_layer.dart';
import 'package:aquawild/src/presentation/widgets/animal_fluid/animal_fluid_vessel_painter.dart';
import 'package:aquawild/src/presentation/widgets/animal_fluid/animal_silhouette_paths.dart';
import 'package:aquawild/src/presentation/widgets/animal_fluid/wave_column_solver.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Subphase 3.1.1: Ruby Red Panda Storybook Vessel Overhaul Tests', () {
    test('Ruby organic silhouette path bounds remain cohesive and non-degenerate', () {
      const size = Size(300, 345);
      final path = AnimalSilhouettePaths.getSilhouettePath('red_panda', size);
      final bounds = path.getBounds();

      expect(bounds.width, greaterThan(size.width * 0.75));
      expect(bounds.height, greaterThan(size.height * 0.80));
      // Verify wide seated haunch taper exists in lower third vs narrow waist
      expect(path.contains(Offset(size.width * 0.78, size.height * 0.75)), isTrue);
      expect(path.contains(Offset(size.width * 0.50, size.height * 0.25)), isTrue);
    });

    test('Ruby vessel renders cleanly at 0%, 66% (luminous multi-layer), and 100% under 4.5ms/frame', () {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      const size = Size(320, 368);
      final solver = WaveColumnSolver(columnCount: 64);
      solver.splash(32, 16.0);
      solver.step(dt: 1.0);

      const layers = [
        FluidLayer(beverage: BeverageType.espresso, volumeMl: 150, fractionOfTotal: 0.2, relativeDensity: 1.04),
        FluidLayer(beverage: BeverageType.greenTea, volumeMl: 350, fractionOfTotal: 0.3, relativeDensity: 1.01),
        FluidLayer(beverage: BeverageType.pureWater, volumeMl: 700, fractionOfTotal: 0.5, relativeDensity: 1.00),
      ];

      for (final fill in [0.0, 0.66, 1.0]) {
        AnimalFluidVesselPainter(
          animalId: 'red_panda',
          fillFraction: fill,
          stratifiedLayers: fill == 0.0 ? const [] : layers,
          waveSolver: solver,
          time: 1.2,
          accentColor: const Color(0xFFD84315),
          interactionPulse: 0.4,
        ).paint(canvas, size);
      }

      final stopwatch = Stopwatch()..start();
      for (int f = 0; f < 30; f++) {
        AnimalFluidVesselPainter(
          animalId: 'red_panda',
          fillFraction: 0.66,
          stratifiedLayers: layers,
          waveSolver: solver,
          time: f * 0.016,
          accentColor: const Color(0xFFD84315),
        ).paint(canvas, size);
      }
      stopwatch.stop();

      final avgMs = (stopwatch.elapsedMicroseconds / 30.0) / 1000.0;
      expect(avgMs, lessThan(4.5),
          reason: 'Ruby vessel storybook overhaul took ${avgMs.toStringAsFixed(3)} ms/frame');
    });
  });
}
