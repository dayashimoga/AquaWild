import 'dart:convert';
import 'package:aquawild/src/core/services/data_backup_service.dart';
import 'package:aquawild/src/core/services/predictive_analytics_service.dart';
import 'package:aquawild/src/data/repositories/local_hydration_repository.dart';
import 'package:aquawild/src/domain/models/beverage_type.dart';
import 'package:aquawild/src/domain/models/hydration_entry.dart';
import 'package:aquawild/src/presentation/controllers/analytics_controller.dart';
import 'package:aquawild/src/presentation/controllers/hydration_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Subphase 6.1.1: Historical Persistence, O(12) Rollups & SHA-256 Checksums', () {
    test('LocalHydrationRepository persists multi-year entries, builds O(12) rollups & survives deletion', () async {
      final prefs = await SharedPreferences.getInstance();
      final repo1 = LocalHydrationRepository(prefs);
      await repo1.setDailyBaseGoal(2000);

      final janEntry = HydrationEntry.create(
        id: 'jan-1',
        beverage: BeverageType.pureWater,
        volumeMl: 2100.0,
        timestamp: DateTime(2026, 1, 15, 10, 0),
      );
      final decEntry1 = HydrationEntry.create(
        id: 'dec-1',
        beverage: BeverageType.greenTea,
        volumeMl: 300.0,
        timestamp: DateTime(2026, 12, 1, 9, 0),
      );
      final decEntry2 = HydrationEntry.create(
        id: 'dec-2',
        beverage: BeverageType.pureWater,
        volumeMl: 500.0,
        timestamp: DateTime(2026, 12, 1, 13, 0),
      );

      await repo1.saveEntry(janEntry);
      await repo1.saveEntry(decEntry1);
      await repo1.saveEntry(decEntry2);

      // Re-instantiate fresh repository from persisted SharedPreferences
      final repo2 = LocalHydrationRepository(prefs);
      final range = await repo2.getEntriesInRange(
        DateTime(2026, 1, 1),
        DateTime(2026, 12, 31),
      );
      expect(range.length, equals(3));

      final janRollup = await repo2.getMonthlyRollup(2026, 1);
      expect(janRollup.dailyNetMlByDay[15], equals(2100.0));
      expect(janRollup.daysGoalAchieved, equals(1));

      final overview = await repo2.getYearlyOverview(2026);
      expect(overview.months.length, equals(12));
      expect(overview.totalGoalDaysAchieved, equals(1));
      expect(overview.topBeverageId, equals('pure_water'));

      // Deleting dec-1 updates both day entries and monthly rollup cleanly
      await repo2.deleteEntry('dec-1');
      final decRollup = await repo2.getMonthlyRollup(2026, 12);
      expect(decRollup.dailyNetMlByDay[1], equals(500.0));
      expect(decRollup.beverageTotalsMl.containsKey('green_tea'), isFalse);
    });

    test('Backfills MonthlyRollupRecord seamlessly from legacy SharedPreferences day keys', () async {
      final legacyEntry = HydrationEntry.create(
        id: 'legacy-1',
        beverage: BeverageType.coconutWater,
        volumeMl: 500.0,
        timestamp: DateTime(2026, 11, 20, 11, 0),
      );
      SharedPreferences.setMockInitialValues({
        'aquawild_entries_2026_11_20': jsonEncode([legacyEntry.toMap()]),
      });

      final prefs = await SharedPreferences.getInstance();
      final repo = LocalHydrationRepository(prefs);
      final novRollup = await repo.getMonthlyRollup(2026, 11);

      expect(novRollup.dailyNetMlByDay[20], equals(legacyEntry.netHydrationMl));
      expect(novRollup.beverageTotalsMl['coconut_water'], equals(500.0));
      expect(prefs.getString('aquawild_monthly_rollup_2026-11'), isNotNull);
    });

    test('PredictiveAnalyticsService never invents fake historical bars & AnalyticsNotifier reads real history', () async {
      final service = PredictiveAnalyticsService();
      final emptyBaseline = service.generateReport(
        todayEntries: const [],
        todayNetMl: 0.0,
        targetGoalMl: 2500.0,
      );
      expect(emptyBaseline.last7Days.length, equals(7));
      for (final d in emptyBaseline.last7Days) {
        expect(d.netHydrationMl, equals(0.0));
        expect(d.goalAchieved, isFalse);
      }

      final repo = LocalHydrationRepository();
      final now = DateTime.now();
      final yesterday = now.subtract(const Duration(days: 1));
      await repo.saveEntry(
        HydrationEntry.create(
          id: 'hist-yest',
          beverage: BeverageType.pureWater,
          volumeMl: 1200.0,
          timestamp: DateTime(yesterday.year, yesterday.month, yesterday.day, 14, 0),
        ),
      );

      final container = ProviderContainer(
        overrides: [hydrationRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      await container.read(analyticsProvider.notifier).refreshAnalytics();
      final analyticsState = container.read(analyticsProvider);
      final rolling = analyticsState.report!.last7Days;

      expect(rolling.length, equals(7));
      // Index 5 corresponds to yesterday
      expect(rolling[5].netHydrationMl, equals(1200.0));
      expect(analyticsState.currentMonthRollup, isNotNull);
      expect(analyticsState.currentYearOverview?.months.length, equals(12));
    });

    test('DataBackupService embeds SHA-256 checksums for JSON and CSV & rejects tampered payloads', () {
      final entries = [
        HydrationEntry.create(
          id: 'c-1',
          beverage: BeverageType.pureWater,
          volumeMl: 500,
          timestamp: DateTime(2026, 12, 1, 9, 30),
        ),
      ];

      final exportedJson = DataBackupService.exportToJson(
        entries: entries,
        dailyGoalMl: 2500,
        userXp: 450,
        activeAnimalId: 'red_panda',
        activeBiomeId: 'bamboo_misty_springs',
        streakDays: 4,
        longestStreakDays: 10,
        streakFreezes: 1,
        unlockedBadgeIds: ['first_sip'],
      );

      expect(DataBackupService.validateAndParseBackup(exportedJson), isNotNull);

      // Tamper with XP field without updating checksum -> rejected
      final tamperedJson = exportedJson.replaceFirst('"user_xp": 450', '"user_xp": 99999');
      expect(DataBackupService.validateAndParseBackup(tamperedJson), isNull);

      final exportedCsv = DataBackupService.exportToCsv(entries);
      expect(DataBackupService.verifyCsvChecksum(exportedCsv), isTrue);

      // Tamper with CSV volume -> fails verification
      final tamperedCsv = exportedCsv.replaceFirst(',500.0,', ',9500.0,');
      expect(DataBackupService.verifyCsvChecksum(tamperedCsv), isFalse);
    });
  });
}
