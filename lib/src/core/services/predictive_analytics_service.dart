import 'package:aquawild/src/domain/models/hydration_entry.dart';
import 'package:aquawild/src/domain/models/predictive_analytics.dart';

/// Aggregates authentic historical logs into circadian curves, multi-day rolling trends,
/// and dehydration risk forecasts (with zero simulated past data stubs).
class PredictiveAnalyticsService {
  /// Generates a predictive analytics report based on user entries, daily target,
  /// and authentic persisted historical daily summaries.
  PredictiveAnalyticsReport generateReport({
    required List<HydrationEntry> todayEntries,
    required double todayNetMl,
    required double targetGoalMl,
    List<DailyHydrationSummary>? pastWeekSummaries,
  }) {
    final now = DateTime.now();

    // 1. Build authentic 7-day rolling window (real history or zeroed baseline)
    final weekSummaries = (pastWeekSummaries != null && pastWeekSummaries.isNotEmpty)
        ? pastWeekSummaries
        : _buildAuthenticBaselineWeek(now, todayEntries.length, todayNetMl, targetGoalMl);

    // 2. Build 24-hour circadian hourly buckets
    final hourlyBuckets = List.generate(24, (hour) {
      final hourEntries = todayEntries.where((e) => e.timestamp.hour == hour);
      final vol = hourEntries.fold<double>(0.0, (s, e) => s + e.netHydrationMl);
      return HourlyIntakeBucket(hour: hour, volumeMl: vol);
    });

    // 3. Beverage category volume map
    final categoryMap = <String, double>{};
    for (final e in todayEntries) {
      final cat = e.beverage.category.name;
      categoryMap[cat] = (categoryMap[cat] ?? 0.0) + e.volumeMl;
    }

    // 4. Weekly average over active days (or total window when active days == 0)
    final activeSummaries =
        weekSummaries.where((d) => d.netHydrationMl > 0 || d.drinksCount > 0).toList();
    final weeklyAvg = activeSummaries.isEmpty
        ? 0.0
        : activeSummaries.fold<double>(0.0, (s, d) => s + d.netHydrationMl) /
            activeSummaries.length;

    // 5. Predictive End-of-Day (EOD) Forecast
    // Active waking window is assumed 07:00 to 23:00 (16 hours).
    final currentHour = now.hour;
    final elapsedActiveHours = (currentHour - 7).clamp(1, 16);
    final hourlyPace = todayNetMl / elapsedActiveHours;
    final remainingActiveHours = (23 - currentHour).clamp(0, 16);
    final predictedEod = todayNetMl + (hourlyPace * remainingActiveHours);

    // 6. Dehydration Risk Index (0.0 to 1.0)
    final deficitRatio =
        (targetGoalMl - predictedEod) / (targetGoalMl > 0 ? targetGoalMl : 1.0);
    final riskScore = deficitRatio.clamp(0.0, 1.0);

    String insight;
    if (riskScore < 0.2) {
      insight =
          'Flawless pacing! Your projected intake meets or exceeds your metabolic hydration target.';
    } else if (riskScore < 0.5) {
      insight =
          'Moderate momentum. Sipping 250ml every 90 minutes will safely maintain equilibrium.';
    } else {
      insight =
          'Elevated deficit detected. Your current intake pace lags behind circadian requirements. Prioritize rehydration!';
    }

    return PredictiveAnalyticsReport(
      last7Days: weekSummaries,
      todayHourlyDistribution: hourlyBuckets,
      categoryVolumeMap: categoryMap,
      weeklyAverageMl: weeklyAvg,
      predictedEodIntakeMl: predictedEod,
      dehydrationRiskScore: riskScore,
      predictiveInsight: insight,
    );
  }

  List<DailyHydrationSummary> _buildAuthenticBaselineWeek(
    DateTime now,
    int todayDrinksCount,
    double todayNet,
    double target,
  ) {
    return List.generate(7, (i) {
      final date = now.subtract(Duration(days: 6 - i));
      if (i == 6) {
        return DailyHydrationSummary(
          date: date,
          netHydrationMl: todayNet,
          targetGoalMl: target,
          drinksCount: todayDrinksCount,
          goalAchieved: target > 0 && todayNet >= target,
        );
      }
      return DailyHydrationSummary(
        date: date,
        netHydrationMl: 0.0,
        targetGoalMl: target,
        drinksCount: 0,
        goalAchieved: false,
      );
    });
  }
}
