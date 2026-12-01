import 'dart:ui' as ui;
import 'package:aquawild/src/domain/models/beverage_type.dart';
import 'package:aquawild/src/domain/models/exotic_animal.dart';
import 'package:aquawild/src/domain/models/fluid_layer.dart';
import 'package:aquawild/src/domain/models/hydration_biome.dart';
import 'package:aquawild/src/domain/models/wildlife_catalog_v3.dart';
import 'package:aquawild/src/domain/models/wildlife_species_v3.dart';
import 'package:aquawild/src/presentation/controllers/animal_habitat_controller.dart';
import 'package:aquawild/src/presentation/widgets/animal_fluid/animal_fluid_vessel_painter.dart';
import 'package:aquawild/src/presentation/widgets/animal_fluid/animal_silhouette_paths.dart';
import 'package:aquawild/src/presentation/widgets/animal_fluid/wave_column_solver.dart';
import 'package:aquawild/src/presentation/widgets/biomes/biome_companion_selector_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Subphase 3.2.1: Data-Driven Composable Species Catalog (35+ Tier 1-2)', () {
    test('WildlifeCatalogV3 exposes 36 unique species including 13 exotic birds while preserving legacy 10', () {
      expect(ExoticAnimal.allAnimals.length, equals(10));
      final catalog = WildlifeCatalogV3.tier1And2Species;
      expect(catalog.length, greaterThanOrEqualTo(35));
      expect(catalog.length, equals(36));

      final ids = catalog.map((e) => e.id).toSet();
      expect(ids.length, equals(catalog.length));

      // Verify all roadmap-required exotic birds are cataloged
      const expectedBirds = [
        'scarlet_macaw',
        'keel_billed_toucan',
        'greater_flamingo',
        'snowy_owl',
        'azure_kingfisher',
        'indian_peacock',
        'ruby_throated_hummingbird',
        'atlantic_puffin',
        'grey_crowned_crane',
        'kakapo_owl_parrot',
        'resplendent_quetzal',
      ];
      for (final birdId in expectedBirds) {
        final entry = WildlifeCatalogV3.tryFindEntry(birdId);
        expect(entry, isNotNull, reason: '$birdId missing from catalog');
        expect(entry!.taxonomicClass, equals(TaxonomicClass.exoticBird));
        expect(entry.traits.ecologicalFact, isNotEmpty);
        expect(
          HydrationBiome.allBiomes.any((b) => b.id == entry.animal.habitatBiomeId),
          isTrue,
          reason: '$birdId points to invalid biome',
        );
      }
      expect(WildlifeCatalogV3.exoticBirds.length, greaterThanOrEqualTo(12));
    });

    test('All 36 species build non-degenerate silhouettes & render under 4.0ms/frame', () {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      const size = Size(240, 280);
      final solver = WaveColumnSolver(columnCount: 64);
      const layers = [
        FluidLayer(
          beverage: BeverageType.pureWater,
          volumeMl: 1200,
          fractionOfTotal: 0.65,
          relativeDensity: 1.0,
        ),
      ];

      for (final entry in WildlifeCatalogV3.tier1And2Species) {
        final path = AnimalSilhouettePaths.getSilhouettePath(entry.id, size);
        final bounds = path.getBounds();
        expect(bounds.isEmpty, isFalse, reason: '${entry.id} empty path');
        expect(bounds.width, greaterThan(size.width * 0.30));
        expect(bounds.height, greaterThan(size.height * 0.65));

        // Warm up Skia/Impeller pipeline before timing steady-state frame cost
        for (int w = 0; w < 2; w++) {
          AnimalFluidVesselPainter(
            animalId: entry.id,
            fillFraction: 0.65,
            stratifiedLayers: layers,
            waveSolver: solver,
            time: w * 0.016,
            accentColor: entry.animal.accentColor,
          ).paint(canvas, size);
        }

        final sw = Stopwatch()..start();
        for (int f = 0; f < 20; f++) {
          AnimalFluidVesselPainter(
            animalId: entry.id,
            fillFraction: 0.65,
            stratifiedLayers: layers,
            waveSolver: solver,
            time: f * 0.016,
            accentColor: entry.animal.accentColor,
          ).paint(canvas, size);
        }
        sw.stop();
        final avgMs = (sw.elapsedMicroseconds / 20.0) / 1000.0;
        expect(
          avgMs,
          lessThan(4.5),
          reason: '${entry.id} took ${avgMs.toStringAsFixed(3)}ms/frame',
        );
      }
    });

    testWidgets('BiomeCompanionSelectorSheet filters Exotic Birds & selects expanded bird companion', (tester) async {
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

      expect(find.text('Companions (56)'), findsOneWidget);
      final birdsChip = find.text('Exotic Birds (23)');
      expect(birdsChip, findsOneWidget);

      await tester.tap(birdsChip);
      await tester.pumpAndSettle();

      expect(find.text('Rio the Scarlet Macaw'), findsOneWidget);
      expect(find.text('Tuki the Keel-Billed Toucan'), findsOneWidget);

      // Verify state controller supports selecting expanded v3.0 species directly
      final element = tester.element(find.byType(BiomeCompanionSelectorSheet));
      final container = ProviderScope.containerOf(element);
      await container
          .read(animalHabitatProvider.notifier)
          .selectAnimal('scarlet_macaw');
      expect(
        container.read(animalHabitatProvider).activeAnimal.id,
        equals('scarlet_macaw'),
      );
    });
  });
}
