import '../../domain/models/history_rollup_models.dart';
import '../../domain/models/hydration_entry.dart';
import '../../domain/models/predictive_analytics.dart';

/// Contract for persistent hydration storage, multi-year historical rollups,
/// and user progression.
abstract class HydrationRepository {
  Future<List<HydrationEntry>> getTodayEntries();
  Future<List<HydrationEntry>> getEntriesForDate(DateTime date);
  Future<List<HydrationEntry>> getEntriesInRange(
    DateTime startInclusive,
    DateTime endInclusive,
  );
  Future<MonthlyRollupRecord> getMonthlyRollup(int year, int month);
  Future<YearlyHydrationOverview> getYearlyOverview(int year);
  Future<List<DailyHydrationSummary>> getRollingDailySummaries({
    int days = 7,
    DateTime? anchorDate,
    double defaultTargetGoalMl = 2500.0,
  });

  Future<void> saveEntry(HydrationEntry entry);
  Future<void> deleteEntry(String entryId);
  Future<void> clearTodayEntries();

  Future<int> getDailyBaseGoal();
  Future<void> setDailyBaseGoal(int goalMl);

  Future<String> getSelectedAnimalId();
  Future<void> setSelectedAnimalId(String animalId);

  Future<String> getSelectedBiomeId();
  Future<void> setSelectedBiomeId(String biomeId);

  Future<int> getUserXp();
  Future<void> addXp(int xp);
}
