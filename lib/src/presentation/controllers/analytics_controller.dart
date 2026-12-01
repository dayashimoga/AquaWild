import 'dart:async';
import 'package:aquawild/src/core/services/predictive_analytics_service.dart';
import 'package:aquawild/src/domain/models/history_rollup_models.dart';
import 'package:aquawild/src/domain/models/predictive_analytics.dart';
import 'package:aquawild/src/presentation/controllers/hydration_controller.dart';
import 'package:aquawild/src/presentation/controllers/weather_activity_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// State of authentic multi-horizon and predictive analytics reports.
class AnalyticsState {
  final bool isLoading;
  final PredictiveAnalyticsReport? report;
  final MonthlyRollupRecord? currentMonthRollup;
  final YearlyHydrationOverview? currentYearOverview;

  const AnalyticsState({
    this.isLoading = false,
    this.report,
    this.currentMonthRollup,
    this.currentYearOverview,
  });

  AnalyticsState copyWith({
    bool? isLoading,
    PredictiveAnalyticsReport? report,
    MonthlyRollupRecord? currentMonthRollup,
    YearlyHydrationOverview? currentYearOverview,
  }) {
    return AnalyticsState(
      isLoading: isLoading ?? this.isLoading,
      report: report ?? this.report,
      currentMonthRollup: currentMonthRollup ?? this.currentMonthRollup,
      currentYearOverview: currentYearOverview ?? this.currentYearOverview,
    );
  }
}

/// Riverpod 3 Notifier managing predictive reports, authentic multi-day rolling trends,
/// and indexed O(12) monthly/yearly historical rollups.
class AnalyticsNotifier extends Notifier<AnalyticsState> {
  late final PredictiveAnalyticsService _service;

  @override
  AnalyticsState build() {
    _service = PredictiveAnalyticsService();
    // Auto-refresh whenever today's entries or goal change.
    ref.listen(hydrationProvider, (_, _) {
      unawaited(refreshAnalytics());
    });
    Future.microtask(refreshAnalytics);
    return const AnalyticsState();
  }

  /// Recalculates predictive report immediately and enriches with authentic persisted
  /// historical daily summaries, monthly rollup, and yearly overview.
  Future<void> refreshAnalytics() async {
    final hydration = ref.read(hydrationProvider);
    final weather = ref.read(weatherActivityNotifierProvider);
    final repo = ref.read(hydrationRepositoryProvider);

    // Emit immediate baseline report so initial UI frames never block on async storage.
    final immediate = _service.generateReport(
      todayEntries: hydration.entries,
      todayNetMl: hydration.goal.netHydrationMl,
      targetGoalMl: weather.dynamicTargetMl,
    );
    state = state.copyWith(isLoading: true, report: immediate);

    final now = DateTime.now();
    final rollingWeek = await repo.getRollingDailySummaries(
      days: 7,
      anchorDate: now,
      defaultTargetGoalMl: weather.dynamicTargetMl,
    );
    if (!ref.mounted) return;

    final monthRollup = await repo.getMonthlyRollup(now.year, now.month);
    if (!ref.mounted) return;

    final yearOverview = await repo.getYearlyOverview(now.year);
    if (!ref.mounted) return;

    final updatedReport = _service.generateReport(
      todayEntries: hydration.entries,
      todayNetMl: hydration.goal.netHydrationMl,
      targetGoalMl: weather.dynamicTargetMl,
      pastWeekSummaries: rollingWeek,
    );

    state = AnalyticsState(
      isLoading: false,
      report: updatedReport,
      currentMonthRollup: monthRollup,
      currentYearOverview: yearOverview,
    );
  }
}

/// Provider for Predictive & Historical Analytics.
final analyticsProvider =
    NotifierProvider<AnalyticsNotifier, AnalyticsState>(() {
  return AnalyticsNotifier();
});
