import 'dart:ui' as ui;
import 'package:aquawild/src/domain/models/beverage_type.dart';
import 'package:aquawild/src/domain/models/fluid_layer.dart';
import 'package:aquawild/src/presentation/widgets/animal_fluid/animal_fluid_vessel_painter.dart';
import 'package:aquawild/src/presentation/widgets/animal_fluid/fluid_shader_cache.dart';
import 'package:aquawild/src/presentation/widgets/animal_fluid/wave_column_solver.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Subphase 5.2.1: Luminous Stratified Fluid & Cached Shader Engine', () {
    test('FluidShaderCache bounds entries to maxEntries and serves warm hits', () {
      final cache = FluidShaderCache.instance..clear();

      for (int i = 0; i < 100; i++) {
        // Cycle over 10 repeated fluid strata bounds
        final top = (i % 10) * 20.0;
        cache.getOrCreateLinearStratumShader(
          topY: top,
          bottomY: 300.0,
          width: 280.0,
          bottomColor: const Color(0xFF00B0FF),
          middleColor: const Color(0xFF00E5FF),
          topColor: const Color(0x88FFFFFF),
        );
      }

      expect(cache.missCount, equals(10));
      expect(cache.hitCount, equals(90));
      expect(cache.length, lessThanOrEqualTo(FluidShaderCache.maxEntries));
    });

    test('shouldRepaint detects beverage composition swaps even when count and fill match', () {
      final solver = WaveColumnSolver(columnCount: 64);
      final waterPainter = AnimalFluidVesselPainter(
        animalId: 'red_panda',
        fillFraction: 0.6,
        stratifiedLayers: const [
          FluidLayer(
            beverage: BeverageType.pureWater,
            volumeMl: 250,
            fractionOfTotal: 1.0,
            relativeDensity: 1.0,
          ),
        ],
        waveSolver: solver,
        time: 1.0,
        accentColor: const Color(0xFFD84315),
      );

      final juicePainter = AnimalFluidVesselPainter(
        animalId: 'red_panda',
        fillFraction: 0.6,
        stratifiedLayers: const [
          FluidLayer(
            beverage: BeverageType.orangeJuice,
            volumeMl: 250,
            fractionOfTotal: 1.0,
            relativeDensity: 1.035,
          ),
        ],
        waveSolver: solver,
        time: 1.0,
        accentColor: const Color(0xFFD84315),
      );

      expect(waterPainter.shouldRepaint(waterPainter), isFalse);
      expect(juicePainter.shouldRepaint(waterPainter), isTrue);
    });

    testWidgets(
      'Renders luminous inclusions (ice, citrus yuzu, leaves, foam), cached shaders & < 8.3ms frame budget',
      (tester) async {
        FluidShaderCache.instance.clear();
        final solver = WaveColumnSolver(columnCount: 64);
        const multiLayers = [
          FluidLayer(
            beverage: BeverageType.latte,
            volumeMl: 180,
            fractionOfTotal: 0.25,
            relativeDensity: 1.028,
          ),
          FluidLayer(
            beverage: BeverageType.greenTea,
            volumeMl: 220,
            fractionOfTotal: 0.25,
            relativeDensity: 0.995,
          ),
          FluidLayer(
            beverage: BeverageType.kombucha,
            volumeMl: 200,
            fractionOfTotal: 0.25,
            relativeDensity: 1.018,
          ),
          FluidLayer(
            beverage: BeverageType.pureWater,
            volumeMl: 250,
            fractionOfTotal: 0.25,
            relativeDensity: 1.0,
          ),
        ];

        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        final stopwatch = Stopwatch()..start();

        for (int frame = 0; frame < 40; frame++) {
          solver.step(dt: 1.0);
          final painter = AnimalFluidVesselPainter(
            animalId: frame.isEven ? 'red_panda' : 'mallard_duck',
            fillFraction: 0.78,
            stratifiedLayers: multiLayers,
            waveSolver: solver,
            time: frame * 0.016,
            accentColor: const Color(0xFF00E5FF),
          );
          painter.paint(canvas, const Size(300, 345));
        }

        stopwatch.stop();
        final picture = recorder.endRecording();
        picture.dispose();

        final avgMs = stopwatch.elapsedMicroseconds / 40.0 / 1000.0;
        expect(avgMs, lessThan(8.3));
        expect(FluidShaderCache.instance.hitCount, greaterThan(0));

        // Verify Widget mount in both regular & reduced-motion modes
        for (final calm in [false, true]) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Center(
                  child: CustomPaint(
                    size: const Size(300, 345),
                    painter: AnimalFluidVesselPainter(
                      animalId: 'capybara',
                      fillFraction: 0.72,
                      stratifiedLayers: multiLayers,
                      waveSolver: solver,
                      time: 2.0,
                      accentColor: const Color(0xFF8D6E63),
                      reducedMotion: calm,
                    ),
                  ),
                ),
              ),
            ),
          );
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}
