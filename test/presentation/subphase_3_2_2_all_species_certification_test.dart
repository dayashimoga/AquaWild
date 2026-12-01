import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:aquawild/src/core/services/bio_acoustic_synthesizer.dart';
import 'package:aquawild/src/domain/models/beverage_type.dart';
import 'package:aquawild/src/domain/models/fluid_layer.dart';
import 'package:aquawild/src/domain/models/hydration_biome.dart';
import 'package:aquawild/src/domain/models/wildlife_catalog_v3.dart';
import 'package:aquawild/src/presentation/widgets/animal_fluid/animal_fluid_vessel_painter.dart';
import 'package:aquawild/src/presentation/widgets/animal_fluid/animal_silhouette_paths.dart';
import 'package:aquawild/src/presentation/widgets/animal_fluid/species_accessory_painter.dart';
import 'package:aquawild/src/presentation/widgets/animal_fluid/wave_column_solver.dart';
import 'package:aquawild/src/presentation/widgets/biomes/biome_companion_selector_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Subphase 3.2.2: 56-Species Wildlife & Bird Certification + Bio-Acoustics + Accessories', () {
    test('Complete catalog exposes 56 unique wildlife species including 23 exotic birds', () {
      final catalog = WildlifeCatalogV3.allV3Species;
      expect(catalog.length, greaterThanOrEqualTo(55));
      expect(catalog.length, equals(56));

      final ids = catalog.map((e) => e.id).toSet();
      expect(ids.length, equals(catalog.length));

      expect(WildlifeCatalogV3.exoticBirds.length, equals(23));
      for (final entry in catalog) {
        expect(entry.animal.name, isNotEmpty);
        expect(entry.animal.scientificName, isNotEmpty);
        expect(entry.traits.ecologicalFact, isNotEmpty);
        expect(entry.traits.acousticCallProfile, isNotEmpty);
        expect(entry.animal.avatarEmoji, isNotEmpty);
        expect(
          HydrationBiome.allBiomes.any((b) => b.id == entry.animal.habitatBiomeId),
          isTrue,
          reason: '${entry.id} biome ${entry.animal.habitatBiomeId} must exist',
        );
      }
    });

    test('All 9 personality accessories paint cleanly with zero errors across sizes', () {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      const size = Size(240, 280);

      for (final accessoryId in SpeciesAccessoryPainter.supportedAccessories) {
        final painted = SpeciesAccessoryPainter.tryDrawAccessory(
          canvas,
          size,
          accessoryId,
          time: 0.42,
        );
        expect(painted, isTrue, reason: '$accessoryId failed to paint');
      }
      expect(SpeciesAccessoryPainter.tryDrawAccessory(canvas, size, null), isFalse);
    });

    test('BioAcousticSynthesizer generates non-clipping harmonic PCM & respects mute/cooldown across all 56 species', () async {
      final synth = BioAcousticSynthesizer(
        cooldown: const Duration(milliseconds: 250),
      );

      for (final entry in WildlifeCatalogV3.allV3Species) {
        final preset = synth.resolvePreset(entry.id);
        expect(preset.baseFrequencyHz, greaterThan(100));
        expect(preset.peakFrequencyHz, greaterThanOrEqualTo(preset.baseFrequencyHz));

        final pcm = synth.synthesizeWaveformPcm(speciesId: entry.id, sampleRate: 16000);
        expect(pcm.length, greaterThan(1000));

        double sumSq = 0.0;
        for (final s in pcm) {
          expect(s, inInclusiveRange(-1.0, 1.0));
          sumSq += s * s;
        }
        final rms = math.sqrt(sumSq / pcm.length);
        expect(rms, greaterThan(0.05), reason: '${entry.id} synthesized silent waveform');
      }

      // Play once, verify rapid cooldown throttles immediately, then verify mute suppression
      expect(await synth.playSpeciesCall('scarlet_macaw'), isTrue);
      expect(await synth.playSpeciesCall('scarlet_macaw'), isFalse);

      synth.cooldown = Duration.zero;
      synth.isMuted = true;
      expect(await synth.playSpeciesCall('scarlet_macaw'), isFalse);
    });

    test('All 56 species silhouettes & vessel painters stay strictly under 4.5ms/frame steady-state', () {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      const size = Size(240, 280);
      final solver = WaveColumnSolver(columnCount: 64);
      const layers = [
        FluidLayer(
          beverage: BeverageType.pureWater,
          volumeMl: 1100,
          fractionOfTotal: 0.55,
          relativeDensity: 1.0,
        ),
        FluidLayer(
          beverage: BeverageType.coconutWater,
          volumeMl: 500,
          fractionOfTotal: 0.25,
          relativeDensity: 1.02,
        ),
      ];

      for (final entry in WildlifeCatalogV3.allV3Species) {
        final path = AnimalSilhouettePaths.getSilhouettePath(entry.id, size);
        final bounds = path.getBounds();
        expect(bounds.isEmpty, isFalse, reason: '${entry.id} empty path');
        expect(bounds.width, greaterThan(size.width * 0.30));
        expect(bounds.height, greaterThan(size.height * 0.65));

        // 2-frame Skia/Impeller warm-up
        for (int w = 0; w < 2; w++) {
          AnimalFluidVesselPainter(
            animalId: entry.id,
            fillFraction: 0.80,
            stratifiedLayers: layers,
            waveSolver: solver,
            time: w * 0.016,
            accentColor: entry.animal.accentColor,
          ).paint(canvas, size);
        }

        final sw = Stopwatch()..start();
        for (int f = 0; f < 15; f++) {
          AnimalFluidVesselPainter(
            animalId: entry.id,
            fillFraction: 0.80,
            stratifiedLayers: layers,
            waveSolver: solver,
            time: f * 0.016,
            accentColor: entry.animal.accentColor,
          ).paint(canvas, size);
        }
        sw.stop();
        final avgMs = (sw.elapsedMicroseconds / 15.0) / 1000.0;
        expect(
          avgMs,
          lessThan(4.5),
          reason: '${entry.id} exceeded debug budget: ${avgMs.toStringAsFixed(3)}ms',
        );
      }
    });

    testWidgets('BiomeCompanionSelectorSheet triggers active companion Sanctuary Call audio button cleanly', (tester) async {
      tester.view.physicalSize = const Size(1200, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(body: BiomeCompanionSelectorSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final soundButton = find.byIcon(Icons.volume_up_rounded);
      expect(soundButton, findsOneWidget);
      await tester.tap(soundButton);
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });
}
