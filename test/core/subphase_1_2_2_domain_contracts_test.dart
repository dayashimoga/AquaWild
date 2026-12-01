import 'package:aquawild/src/domain/models/ar_sanctuary_models.dart';
import 'package:aquawild/src/domain/models/family_profile_models.dart';
import 'package:aquawild/src/domain/models/history_rollup_models.dart';
import 'package:aquawild/src/domain/models/wildlife_species_v3.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Subphase 1.2.2 v3.0 Domain Contracts & Schema Serialization Tests', () {
    test('WildlifeTraitSpec & WeeklyCollectionAlbum serialize and track Mon–Sun slots', () {
      const trait = WildlifeTraitSpec(
        speciesId: 'scarlet_macaw',
        taxonomicClass: TaxonomicClass.exoticBird,
        archetype: CreatureVectorArchetype.exoticPerchingBird,
        supportedGaits: [
          WildlifeGait.flying,
          WildlifeGait.observing,
          WildlifeGait.resting,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.uncommon,
        preferredSeason: SeasonWindow.summer,
        acousticCallProfile: 'macaw_harmonic_call',
        ecologicalFact: 'Scarlet Macaws mimic rainforest river sounds.',
        conservationStatus: 'Least Concern',
        signatureAccessory: 'tropical_crown_plume',
      );

      final roundTripTrait = WildlifeTraitSpec.fromMap(trait.toMap());
      expect(roundTripTrait.speciesId, equals('scarlet_macaw'));
      expect(roundTripTrait.isBird, isTrue);
      expect(roundTripTrait.supportsGait(WildlifeGait.flying), isTrue);
      expect(roundTripTrait.supportsGait(WildlifeGait.swimming), isFalse);
      expect(roundTripTrait.signatureAccessory, equals('tropical_crown_plume'));

      final album = WeeklyCollectionAlbum(
        weekStartMonday: DateTime(2026, 11, 30),
        slots: [
          WeeklyCollectionStamp(
            dayOfWeek: 1,
            speciesId: 'andean_llama',
            earnedAt: DateTime(2026, 11, 30, 14),
          ),
          WeeklyCollectionStamp(
            dayOfWeek: 2,
            speciesId: 'scarlet_macaw',
            rarity: SpeciesRarity.uncommon,
            discoverySource: EncounterDiscoverySource.weekly,
            earnedAt: DateTime(2026, 12, 1, 12),
          ),
          const WeeklyCollectionStamp(dayOfWeek: 3), // Uncollected Wed
        ],
      );

      final roundTripAlbum = WeeklyCollectionAlbum.fromMap(album.toMap());
      expect(roundTripAlbum.collectedCount, equals(2));
      expect(roundTripAlbum.slots[2].isCollected, isFalse);
      expect(roundTripAlbum.slots[2].weekdayLabel, equals('Wed'));
      expect(roundTripAlbum.completionFraction, closeTo(2 / 3, 0.001));
    });

    test('MonthlyRollupRecord & YearlyHydrationOverview compute O(12) rollups cleanly', () {
      const nov = MonthlyRollupRecord(
        yearMonth: '2026-11',
        dailyNetMlByDay: {1: 2600, 2: 1800, 3: 2550},
        dailyTargetMlByDay: {1: 2500, 2: 2500, 3: 2500},
        beverageTotalsMl: {'pure_water': 4500, 'green_tea': 2450},
      );
      const dec = MonthlyRollupRecord(
        yearMonth: '2026-12',
        dailyNetMlByDay: {1: 2700},
        dailyTargetMlByDay: {1: 2500},
        beverageTotalsMl: {'green_tea': 2700},
      );

      final parsedNov = MonthlyRollupRecord.fromMap(nov.toMap());
      expect(parsedNov.totalMonthNetMl, equals(6950.0));
      expect(parsedNov.daysGoalAchieved, equals(2));
      expect(parsedNov.activeDaysCount, equals(3));

      final overview = YearlyHydrationOverview(
        year: 2026,
        months: [parsedNov, dec],
        bestStreakDays: 14,
      );
      expect(overview.totalYearNetMl, equals(9650.0));
      expect(overview.totalGoalDaysAchieved, equals(3));
      expect(overview.topBeverageId, equals('green_tea'));
    });

    test('FamilyMemberProfile enforces COPPA kid privacy & SharedFamilyPond computes progress', () {
      const kid = FamilyMemberProfile(
        id: 'kid_1',
        displayName: 'Maya',
        ageGroup: FamilyAgeGroup.kid,
        dailyTargetMl: 1400,
        isLocalOnly: true,
      );
      final adult = FamilyMemberProfile.fromMap(const {
        'id': 'parent_1',
        'displayName': 'Alex',
        'ageGroup': 'adult',
      });

      expect(kid.ageGroup.allowCaffeinatedBeverages, isFalse);
      expect(kid.ageGroup.allowExternalLlmPrompts, isFalse);
      expect(kid.enforcesKidPrivacyLock, isTrue);
      expect(kid.storageKeyPrefix, equals('aquawild_p_kid_1_'));
      expect(adult.dailyTargetMl, equals(2500));
      expect(adult.enforcesKidPrivacyLock, isFalse);

      final pond = SharedFamilyPondState(
        members: [kid, adult],
        dailyProgressByMemberId: {'kid_1': 1.0, 'parent_1': 0.5},
      );
      expect(pond.combinedFamilyProgressFraction, closeTo(0.75, 0.001));
      expect(pond.membersCompletedCount, equals(1));
    });

    test('AR Spatial contracts clamp scale bounds and serialize round-trip cleanly', () {
      const anchor = ArAnchorTransform(
        speciesId: 'mallard_duck',
        scale: 9.5, // Out of range, should clamp to 3.0
        yawRadians: 1.57,
        offsetX: 0.25,
      );
      expect(anchor.scale, equals(3.0));

      final parsedAnchor = ArAnchorTransform.fromMap(anchor.toMap());
      expect(parsedAnchor.speciesId, equals('mallard_duck'));
      expect(parsedAnchor.offsetX, equals(0.25));

      final plane = ArSurfacePlane.fromMap(
        const ArSurfacePlane(
          planeId: 'table_1',
          centerX: 0.1,
          centerY: -0.2,
          extentWidthMeters: 1.5,
          extentDepthMeters: 0.9,
        ).toMap(),
      );
      expect(plane.extentWidthMeters, equals(1.5));

      final light = ArLightEstimate.fromMap(
        const ArLightEstimate(ambientLux: 850.0, colorTemperatureKelvin: 6100)
            .toMap(),
      );
      expect(light.ambientLux, equals(850.0));
    });
  });
}
