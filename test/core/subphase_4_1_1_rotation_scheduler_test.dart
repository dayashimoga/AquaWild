import 'package:aquawild/src/core/services/wildlife_rotation_scheduler.dart';
import 'package:aquawild/src/domain/models/wildlife_catalog_v3.dart';
import 'package:aquawild/src/domain/models/wildlife_rotation_models.dart';
import 'package:aquawild/src/domain/models/wildlife_species_v3.dart';
import 'package:aquawild/src/presentation/controllers/wildlife_rotation_controller.dart';
import 'package:aquawild/src/presentation/widgets/pool/interactive_pool_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Subphase 4.1.1: Deterministic & Personalized Wildlife Rotation Engine', () {
    const scheduler = WildlifeRotationScheduler();

    test('Same calendar day produces identical snapshot regardless of time-of-day (timezone/midnight safe)', () {
      final morning = DateTime(2026, 7, 15, 0, 5);
      final lateNight = DateTime(2026, 7, 15, 23, 55);

      final snapA = scheduler.generateSchedule(
        date: morning,
        currentStreakDays: 4,
        activeBiomeId: 'kelp_forest_lagoon',
      );
      final snapB = scheduler.generateSchedule(
        date: lateNight,
        currentStreakDays: 4,
        activeBiomeId: 'kelp_forest_lagoon',
      );

      expect(snapA.utcDateKey, equals('2026-07-15'));
      expect(snapA.utcDateKey, equals(snapB.utcDateKey));
      expect(
        snapA.dailyFeaturedCompanion.id,
        equals(snapB.dailyFeaturedCompanion.id),
      );
      expect(snapA.dailyVisitingBird.id, equals(snapB.dailyVisitingBird.id));
      expect(
        snapA.weeklyMigratingBiome.id,
        equals(snapB.weeklyMigratingBiome.id),
      );
      expect(snapA.bonusRareEncounter?.id, equals(snapB.bonusRareEncounter?.id));

      // JSON round-trip validation
      final roundTrip = WildlifeRotationSnapshot.fromJson(snapA.toJson());
      expect(roundTrip.utcDateKey, equals(snapA.utcDateKey));
      expect(
        roundTrip.dailyFeaturedCompanion.id,
        equals(snapA.dailyFeaturedCompanion.id),
      );
      expect(
        roundTrip.dailyVisitingBird.id,
        equals(snapA.dailyVisitingBird.id),
      );
    });

    test('Seasons, weekly biome migrations, streak affinity tiers & 7-day forecast behave deterministically', () {
      expect(
        scheduler.resolveSeason(DateTime(2026, 1, 12)),
        equals(SeasonWindow.winter),
      );
      expect(
        scheduler.resolveSeason(DateTime(2026, 4, 12)),
        equals(SeasonWindow.spring),
      );
      expect(
        scheduler.resolveSeason(DateTime(2026, 7, 12)),
        equals(SeasonWindow.summer),
      );
      expect(
        scheduler.resolveSeason(DateTime(2026, 10, 12)),
        equals(SeasonWindow.autumn),
      );

      final baseSnap = scheduler.generateSchedule(
        date: DateTime(2026, 5, 4),
        currentStreakDays: 0,
      );
      final mythicSnap = scheduler.generateSchedule(
        date: DateTime(2026, 5, 4),
        currentStreakDays: 9,
      );

      expect(baseSnap.streakAffinityTier, equals(0));
      expect(mythicSnap.streakAffinityTier, equals(2));
      expect(mythicSnap.isRareOrMythicWindow, isTrue);
      expect(mythicSnap.bonusRareEncounter, isNotNull);

      // 7-day forecast has zero consecutive repeats
      expect(mythicSnap.upcoming7DayForecast.length, equals(7));
      String prevId = mythicSnap.dailyFeaturedCompanion.id;
      for (final upcoming in mythicSnap.upcoming7DayForecast) {
        expect(
          upcoming.id,
          isNot(equals(prevId)),
          reason: 'Forecast should not repeat $prevId consecutively',
        );
        prevId = upcoming.id;
      }

      // Different weeks rotate habitats
      final nextWeekSnap = scheduler.generateSchedule(
        date: DateTime(2026, 5, 11),
      );
      expect(
        nextWeekSnap.isoWeekNumber,
        greaterThan(baseSnap.isoWeekNumber),
      );
    });

    test('WildlifeRotationNotifier records discoveries into Mon-Sun album and persists cleanly', () async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);

      // Allow initial Future.microtask load to settle
      await Future<void>.delayed(Duration.zero);

      final thursday = DateTime.utc(2026, 12, 3); // Weekday 4 (Thu)
      final notifier = container.read(wildlifeRotationProvider.notifier);
      notifier.refreshForDate(thursday);

      await notifier.recordDiscovery(
        'scarlet_macaw',
        source: EncounterDiscoverySource.seasonal,
        timestamp: thursday,
      );

      final state = container.read(wildlifeRotationProvider);
      expect(state.discoveredSpeciesIds, contains('scarlet_macaw'));
      final thuSlot = state.weeklyAlbum.slots.firstWhere((s) => s.dayOfWeek == 4);
      expect(thuSlot.isCollected, isTrue);
      expect(thuSlot.speciesId, equals('scarlet_macaw'));
      expect(thuSlot.discoverySource, equals(EncounterDiscoverySource.seasonal));

      // Verify persistence survives a fresh ProviderContainer
      final container2 = ProviderContainer();
      addTearDown(container2.dispose);
      await container2.read(wildlifeRotationProvider.notifier).loadPersistedRotation();
      final restored = container2.read(wildlifeRotationProvider);
      expect(restored.discoveredSpeciesIds, contains('scarlet_macaw'));
    });

    testWidgets('InteractivePoolView accepts dynamic rotated bird plumage & semantics cleanly', (tester) async {
      final macaw = WildlifeCatalogV3.tryFindEntry('scarlet_macaw');
      expect(macaw, isNotNull);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: InteractivePoolView(visitingBird: macaw),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.bySemanticsLabel(RegExp(r'Visiting Rio the Scarlet Macaw')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
