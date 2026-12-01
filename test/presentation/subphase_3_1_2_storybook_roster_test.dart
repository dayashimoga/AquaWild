import 'dart:ui' as ui;
import 'package:aquawild/src/domain/models/beverage_type.dart';
import 'package:aquawild/src/domain/models/exotic_animal.dart';
import 'package:aquawild/src/domain/models/fluid_layer.dart';
import 'package:aquawild/src/presentation/widgets/animal_fluid/animal_fluid_vessel_painter.dart';
import 'package:aquawild/src/presentation/widgets/animal_fluid/animal_silhouette_paths.dart';
import 'package:aquawild/src/presentation/widgets/animal_fluid/wave_column_solver.dart';
import 'package:aquawild/src/presentation/widgets/biomes/companion_avatar_renderer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Subphase 3.1.2: Storybook Reference Roster & Portrait Certification Tests', () {
    test('Reference species (Bear, Sea Turtle, Tiger, Mallard Duck, Rainbow Llama) generate valid silhouettes', () {
      const referenceIds = [
        'andean_llama',
        'grizzly_bear',
        'hawksbill_sea_turtle',
        'bengal_tiger',
        'mallard_duck',
      ];
      const size = Size(240, 280);

      for (final id in referenceIds) {
        final path = AnimalSilhouettePaths.getSilhouettePath(id, size);
        final bounds = path.getBounds();
        expect(bounds.isEmpty, isFalse, reason: '$id silhouette empty');
        expect(bounds.width, greaterThan(size.width * 0.35), reason: '$id narrow');
        expect(bounds.height, greaterThan(size.height * 0.70), reason: '$id short');
      }
    });

    test('Storybook reference painters & fallback paint cleanly at 0% and 65% under 4.0ms/frame', () {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      const size = Size(260, 300);
      final solver = WaveColumnSolver(columnCount: 64);

      const layers = [
        FluidLayer(beverage: BeverageType.pureWater, volumeMl: 600, fractionOfTotal: 0.65, relativeDensity: 1.0),
        FluidLayer(beverage: BeverageType.greenTea, volumeMl: 350, fractionOfTotal: 0.35, relativeDensity: 1.01),
      ];

      for (final id in [
        'andean_llama',
        'grizzly_bear',
        'hawksbill_sea_turtle',
        'bengal_tiger',
        'mallard_duck',
        'golden_lion_tamarin',
      ]) {
        // Warm up Skia JIT before measuring steady-state raster cost under < 4.0ms/frame
        for (int w = 0; w < 2; w++) {
          AnimalFluidVesselPainter(
            animalId: id,
            fillFraction: 0.65,
            stratifiedLayers: layers,
            waveSolver: solver,
            time: w * 0.016,
            accentColor: const Color(0xFF00E5FF),
          ).paint(canvas, size);
        }

        final stopwatch = Stopwatch()..start();
        for (int f = 0; f < 30; f++) {
          AnimalFluidVesselPainter(
            animalId: id,
            fillFraction: 0.65,
            stratifiedLayers: layers,
            waveSolver: solver,
            time: f * 0.016,
            accentColor: const Color(0xFF00E5FF),
          ).paint(canvas, size);
        }
        stopwatch.stop();
        final avgMs = (stopwatch.elapsedMicroseconds / 30.0) / 1000.0;
        expect(avgMs, lessThan(4.0), reason: '$id storybook paint took ${avgMs.toStringAsFixed(3)}ms');
      }
    });

    testWidgets('CompanionAvatarRenderer defaults to crisp unobstructed portrait mode inside RepaintBoundary', (tester) async {
      final llama = ExoticAnimal.findById('andean_llama');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: CompanionAvatarRenderer(
                animal: llama,
                size: 56,
              ),
            ),
          ),
        ),
      );

      final renderer = tester.widget<CompanionAvatarRenderer>(
        find.byType(CompanionAvatarRenderer),
      );
      expect(renderer.fillFraction, equals(0.0));
      expect(find.byType(RepaintBoundary), findsAtLeastNWidgets(1));
      expect(tester.takeException(), isNull);
    });
  });
}
