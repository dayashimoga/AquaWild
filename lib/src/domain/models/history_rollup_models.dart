/// Time horizon selector for authentic multi-horizon hydration insights.
enum AnalyticsTimeHorizon {
  daily,
  weekly,
  monthly,
  yearly,
}

/// O(1) per-month indexed aggregate record replacing simulated 7-day stubs.
class MonthlyRollupRecord {
  final String yearMonth; // Canonical YYYY-MM format (e.g. '2026-12')
  final Map<int, double> dailyNetMlByDay; // Day 1..31 -> Net ml consumed
  final Map<int, double> dailyTargetMlByDay; // Day 1..31 -> Target ml
  final Map<String, double> beverageTotalsMl; // Beverage ID -> Raw ml

  const MonthlyRollupRecord({
    required this.yearMonth,
    this.dailyNetMlByDay = const {},
    this.dailyTargetMlByDay = const {},
    this.beverageTotalsMl = const {},
  });

  double get totalMonthNetMl =>
      dailyNetMlByDay.values.fold(0.0, (sum, v) => sum + v);

  int get activeDaysCount =>
      dailyNetMlByDay.values.where((v) => v > 0.0).length;

  int get daysGoalAchieved {
    int count = 0;
    for (final entry in dailyNetMlByDay.entries) {
      final target = dailyTargetMlByDay[entry.key] ?? 2500.0;
      if (target > 0 && entry.value >= target) {
        count++;
      }
    }
    return count;
  }

  double get averageDailyNetMl =>
      activeDaysCount == 0 ? 0.0 : totalMonthNetMl / activeDaysCount;

  MonthlyRollupRecord copyWith({
    String? yearMonth,
    Map<int, double>? dailyNetMlByDay,
    Map<int, double>? dailyTargetMlByDay,
    Map<String, double>? beverageTotalsMl,
  }) {
    return MonthlyRollupRecord(
      yearMonth: yearMonth ?? this.yearMonth,
      dailyNetMlByDay: dailyNetMlByDay ?? this.dailyNetMlByDay,
      dailyTargetMlByDay: dailyTargetMlByDay ?? this.dailyTargetMlByDay,
      beverageTotalsMl: beverageTotalsMl ?? this.beverageTotalsMl,
    );
  }

  Map<String, dynamic> toMap() => {
        'yearMonth': yearMonth,
        'dailyNetMlByDay':
            dailyNetMlByDay.map((k, v) => MapEntry(k.toString(), v)),
        'dailyTargetMlByDay':
            dailyTargetMlByDay.map((k, v) => MapEntry(k.toString(), v)),
        'beverageTotalsMl': beverageTotalsMl,
      };

  factory MonthlyRollupRecord.fromMap(Map<String, dynamic> map) {
    Map<int, double> parseDayMap(dynamic raw) {
      if (raw is! Map) return const {};
      final result = <int, double>{};
      for (final entry in raw.entries) {
        final day = int.tryParse(entry.key.toString());
        final val = (entry.value as num?)?.toDouble();
        if (day != null && day >= 1 && day <= 31 && val != null && val >= 0) {
          result[day] = val;
        }
      }
      return result;
    }

    final rawBevs = map['beverageTotalsMl'];
    final bevMap = <String, double>{};
    if (rawBevs is Map) {
      for (final entry in rawBevs.entries) {
        final val = (entry.value as num?)?.toDouble();
        if (val != null && val >= 0) {
          bevMap[entry.key.toString()] = val;
        }
      }
    }

    return MonthlyRollupRecord(
      yearMonth: map['yearMonth'] as String? ?? '2026-01',
      dailyNetMlByDay: parseDayMap(map['dailyNetMlByDay']),
      dailyTargetMlByDay: parseDayMap(map['dailyTargetMlByDay']),
      beverageTotalsMl: bevMap,
    );
  }
}

/// O(12)-backed annual summary constructed from 12 MonthlyRollupRecord instances.
class YearlyHydrationOverview {
  final int year;
  final List<MonthlyRollupRecord> months;
  final int bestStreakDays;

  const YearlyHydrationOverview({
    required this.year,
    required this.months,
    this.bestStreakDays = 0,
  });

  double get totalYearNetMl =>
      months.fold(0.0, (sum, m) => sum + m.totalMonthNetMl);

  int get totalGoalDaysAchieved =>
      months.fold(0, (sum, m) => sum + m.daysGoalAchieved);

  String? get topBeverageId {
    final totals = <String, double>{};
    for (final m in months) {
      for (final entry in m.beverageTotalsMl.entries) {
        totals[entry.key] = (totals[entry.key] ?? 0.0) + entry.value;
      }
    }
    if (totals.isEmpty) return null;
    return totals.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
  }
}
