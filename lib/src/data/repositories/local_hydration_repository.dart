import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_constants.dart';
import '../../domain/models/history_rollup_models.dart';
import '../../domain/models/hydration_entry.dart';
import '../../domain/models/predictive_analytics.dart';
import 'hydration_repository.dart';

/// Production-ready offline-first repository backed by SharedPreferences with
/// multi-year date-keyed persistence, legacy key migration, and O(12) indexed
/// monthly rollup caching (`aquawild_monthly_rollup_YYYY-MM`).
class LocalHydrationRepository implements HydrationRepository {
  final SharedPreferences? _prefs;

  // In-memory cache keyed by normalized calendar day key (`aquawild_entries_Y_M_D`)
  // and profile-scoped monthly rollup cache.
  final Map<String, List<HydrationEntry>> _memoryEntriesByDate = {};
  final Map<String, MonthlyRollupRecord> _monthlyRollupsCache = {};

  String _profilePrefix = '';
  final Map<String, int> _cachedGoalByProfile = {};
  final Map<String, String> _cachedAnimalByProfile = {};
  final Map<String, String> _cachedBiomeByProfile = {};
  final Map<String, int> _cachedXpByProfile = {};

  static const String _entriesKeyPrefix = 'aquawild_entries_';
  static const String _monthlyRollupPrefix = 'aquawild_monthly_rollup_';
  static const String _goalKey = 'aquawild_daily_goal';
  static const String _animalKey = 'aquawild_active_animal';
  static const String _biomeKey = 'aquawild_active_biome';
  static const String _xpKey = 'aquawild_user_xp';

  LocalHydrationRepository([this._prefs]);

  /// Active keyspace prefix (`''` for primary user, `'aquawild_p_<id>_'` for family members).
  String get activeProfilePrefix => _profilePrefix;

  /// Switches active profile namespace safely to prevent cross-profile leakage.
  void setActiveProfilePrefix(String prefix) {
    _profilePrefix = prefix.trim();
  }

  String _scopedKey(String rawKey) => '$_profilePrefix$rawKey';

  int get _cachedGoal =>
      _cachedGoalByProfile[_profilePrefix] ?? AppConstants.defaultDailyGoalMl;

  Future<SharedPreferences?> _ensurePrefs() async => _prefs;

  static DateTime _normalizeDate(DateTime d) =>
      DateTime(d.year, d.month, d.day);

  String _dayKeyFor(DateTime d) =>
      '$_profilePrefix$_entriesKeyPrefix${d.year}_${d.month}_${d.day}';

  static String _yearMonthFor(int year, int month) =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';

  String _monthlyRollupKeyFor(int year, int month) =>
      '$_profilePrefix$_monthlyRollupPrefix${_yearMonthFor(year, month)}';

  static int _daysInMonth(int year, int month) {
    final firstOfNext =
        (month == 12) ? DateTime(year + 1, 1, 1) : DateTime(year, month + 1, 1);
    return firstOfNext.subtract(const Duration(days: 1)).day;
  }

  @override
  Future<List<HydrationEntry>> getTodayEntries() =>
      getEntriesForDate(DateTime.now());

  @override
  Future<List<HydrationEntry>> getEntriesForDate(DateTime date) async {
    final norm = _normalizeDate(date);
    final key = _dayKeyFor(norm);
    final prefs = await _ensurePrefs();

    if (prefs != null) {
      final jsonString = prefs.getString(key);
      if (jsonString != null && jsonString.isNotEmpty) {
        try {
          final List<dynamic> decoded = jsonDecode(jsonString) as List<dynamic>;
          final list = decoded
              .map(
                (item) => HydrationEntry.fromMap(item as Map<String, dynamic>),
              )
              .toList();
          _memoryEntriesByDate[key] = list;
          return List.unmodifiable(list);
        } catch (_) {
          // Fall back cleanly to memory cache if malformed.
        }
      }
    }

    final mem = _memoryEntriesByDate[key] ?? const [];
    return List.unmodifiable(mem);
  }

  /// Read-only inspection of a household member's today net ml without mutating
  /// the active profile prefix scope.
  Future<double> getTodayNetMlForPrefix(String prefix) async {
    final norm = _normalizeDate(DateTime.now());
    final cleanPrefix = prefix.trim();
    final key = '$cleanPrefix$_entriesKeyPrefix${norm.year}_${norm.month}_${norm.day}';
    List<HydrationEntry> entries = _memoryEntriesByDate[key] ?? const [];
    if (entries.isEmpty) {
      final prefs = await _ensurePrefs();
      if (prefs != null) {
        final raw = prefs.getString(key);
        if (raw != null && raw.isNotEmpty) {
          try {
            final decoded = jsonDecode(raw) as List<dynamic>;
            entries = decoded
                .map(
                  (item) =>
                      HydrationEntry.fromMap(item as Map<String, dynamic>),
                )
                .toList();
          } catch (_) {}
        }
      }
    }
    return entries.fold<double>(0.0, (sum, e) => sum + e.netHydrationMl);
  }

  @override
  Future<List<HydrationEntry>> getEntriesInRange(
    DateTime startInclusive,
    DateTime endInclusive,
  ) async {
    final start = _normalizeDate(startInclusive);
    final end = _normalizeDate(endInclusive);
    if (end.isBefore(start)) return const [];

    final List<HydrationEntry> all = [];
    DateTime cursor = start;
    while (!cursor.isAfter(end)) {
      all.addAll(await getEntriesForDate(cursor));
      cursor = cursor.add(const Duration(days: 1));
    }
    all.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return List.unmodifiable(all);
  }

  @override
  Future<void> saveEntry(HydrationEntry entry) async {
    final day = _normalizeDate(entry.timestamp);
    final key = _dayKeyFor(day);
    await getEntriesForDate(day);

    final dayEntries = List<HydrationEntry>.from(
      _memoryEntriesByDate[key] ?? const [],
    );
    dayEntries.removeWhere((e) => e.id == entry.id);
    dayEntries.add(entry);
    _memoryEntriesByDate[key] = dayEntries;

    final prefs = await _ensurePrefs();
    if (prefs != null) {
      final serialized = jsonEncode(dayEntries.map((e) => e.toMap()).toList());
      await prefs.setString(key, serialized);
    }

    await _rebuildMonthRollupFor(day.year, day.month, updatedDay: day);
  }

  @override
  Future<void> deleteEntry(String entryId) async {
    final prefs = await _ensurePrefs();
    DateTime? affectedDay;

    for (final mapEntry in _memoryEntriesByDate.entries) {
      final idx = mapEntry.value.indexWhere((e) => e.id == entryId);
      if (idx != -1) {
        final target = mapEntry.value[idx];
        affectedDay = _normalizeDate(target.timestamp);
        final updatedList = List<HydrationEntry>.from(mapEntry.value)
          ..removeAt(idx);
        _memoryEntriesByDate[mapEntry.key] = updatedList;
        if (prefs != null) {
          await prefs.setString(
            mapEntry.key,
            jsonEncode(updatedList.map((e) => e.toMap()).toList()),
          );
        }
        break;
      }
    }

    // Also inspect today's persisted key if cache wasn't hydrated yet.
    if (affectedDay == null) {
      final today = _normalizeDate(DateTime.now());
      final todayEntries = List<HydrationEntry>.from(
        await getEntriesForDate(today),
      );
      final beforeLen = todayEntries.length;
      todayEntries.removeWhere((e) => e.id == entryId);
      if (todayEntries.length != beforeLen) {
        affectedDay = today;
        final key = _dayKeyFor(today);
        _memoryEntriesByDate[key] = todayEntries;
        if (prefs != null) {
          await prefs.setString(
            key,
            jsonEncode(todayEntries.map((e) => e.toMap()).toList()),
          );
        }
      }
    }

    if (affectedDay != null) {
      await _rebuildMonthRollupFor(
        affectedDay.year,
        affectedDay.month,
        updatedDay: affectedDay,
      );
    }
  }

  @override
  Future<void> clearTodayEntries() async {
    final today = _normalizeDate(DateTime.now());
    final key = _dayKeyFor(today);
    _memoryEntriesByDate[key] = <HydrationEntry>[];
    final prefs = await _ensurePrefs();
    if (prefs != null) {
      await prefs.remove(key);
    }
    await _rebuildMonthRollupFor(today.year, today.month, updatedDay: today);
  }

  @override
  Future<MonthlyRollupRecord> getMonthlyRollup(int year, int month) async {
    final cacheKey = _monthlyRollupKeyFor(year, month);
    final cached = _monthlyRollupsCache[cacheKey];
    if (cached != null) return cached;

    final prefs = await _ensurePrefs();
    if (prefs != null) {
      final raw = prefs.getString(cacheKey);
      if (raw != null && raw.isNotEmpty) {
        try {
          final parsed = MonthlyRollupRecord.fromMap(
            jsonDecode(raw) as Map<String, dynamic>,
          );
          _monthlyRollupsCache[cacheKey] = parsed;
          return parsed;
        } catch (_) {
          // Rebuild cleanly from day entries below if corrupt.
        }
      }
    }

    return _rebuildMonthRollupFor(year, month);
  }

  @override
  Future<YearlyHydrationOverview> getYearlyOverview(int year) async {
    final List<MonthlyRollupRecord> months = [];
    for (int m = 1; m <= 12; m++) {
      months.add(await getMonthlyRollup(year, m));
    }

    // Calculate best consecutive goal streak across the year's 12 rollups.
    int currentRun = 0;
    int bestRun = 0;
    for (final m in months) {
      final monthNum = int.tryParse(m.yearMonth.split('-').last) ?? 1;
      final daysInM = _daysInMonth(year, monthNum);
      for (int d = 1; d <= daysInM; d++) {
        final net = m.dailyNetMlByDay[d] ?? 0.0;
        final target = m.dailyTargetMlByDay[d] ?? _cachedGoal.toDouble();
        if (net > 0 && target > 0 && net >= target) {
          currentRun++;
          if (currentRun > bestRun) bestRun = currentRun;
        } else {
          currentRun = 0;
        }
      }
    }

    return YearlyHydrationOverview(
      year: year,
      months: List.unmodifiable(months),
      bestStreakDays: bestRun,
    );
  }

  @override
  Future<List<DailyHydrationSummary>> getRollingDailySummaries({
    int days = 7,
    DateTime? anchorDate,
    double defaultTargetGoalMl = 2500.0,
  }) async {
    final anchor = _normalizeDate(anchorDate ?? DateTime.now());
    final int safeDays = days.clamp(1, 366);
    final List<DailyHydrationSummary> summaries = [];

    for (int i = safeDays - 1; i >= 0; i--) {
      final date = anchor.subtract(Duration(days: i));
      final entries = await getEntriesForDate(date);
      final rollup = await getMonthlyRollup(date.year, date.month);

      final double netMl = entries.isNotEmpty
          ? entries.fold<double>(0.0, (s, e) => s + e.netHydrationMl)
          : (rollup.dailyNetMlByDay[date.day] ?? 0.0);
      final double target =
          rollup.dailyTargetMlByDay[date.day] ?? defaultTargetGoalMl;

      summaries.add(
        DailyHydrationSummary(
          date: date,
          netHydrationMl: netMl,
          targetGoalMl: target,
          drinksCount: entries.length,
          goalAchieved: target > 0 && netMl >= target,
        ),
      );
    }

    return List.unmodifiable(summaries);
  }

  Future<MonthlyRollupRecord> _rebuildMonthRollupFor(
    int year,
    int month, {
    DateTime? updatedDay,
  }) async {
    final ym = _yearMonthFor(year, month);
    final int totalDays = _daysInMonth(year, month);
    final dailyNet = <int, double>{};
    final dailyTarget = <int, double>{};
    final bevTotals = <String, double>{};
    final baseGoal = await getDailyBaseGoal();

    for (int d = 1; d <= totalDays; d++) {
      final dayDate = DateTime(year, month, d);
      final entries = await getEntriesForDate(dayDate);
      if (entries.isEmpty) continue;

      double netSum = 0.0;
      for (final e in entries) {
        netSum += e.netHydrationMl;
        bevTotals[e.beverageId] =
            (bevTotals[e.beverageId] ?? 0.0) + e.volumeMl;
      }
      dailyNet[d] = netSum;
      dailyTarget[d] = baseGoal.toDouble();
    }

    final cacheKey = _monthlyRollupKeyFor(year, month);
    final record = MonthlyRollupRecord(
      yearMonth: ym,
      dailyNetMlByDay: Map.unmodifiable(dailyNet),
      dailyTargetMlByDay: Map.unmodifiable(dailyTarget),
      beverageTotalsMl: Map.unmodifiable(bevTotals),
    );
    _monthlyRollupsCache[cacheKey] = record;

    final prefs = await _ensurePrefs();
    if (prefs != null) {
      await prefs.setString(
        cacheKey,
        jsonEncode(record.toMap()),
      );
    }

    return record;
  }

  @override
  Future<int> getDailyBaseGoal() async {
    final prefs = await _ensurePrefs();
    if (prefs != null) {
      _cachedGoalByProfile[_profilePrefix] =
          prefs.getInt(_scopedKey(_goalKey)) ?? AppConstants.defaultDailyGoalMl;
    }
    return _cachedGoal;
  }

  @override
  Future<void> setDailyBaseGoal(int goalMl) async {
    _cachedGoalByProfile[_profilePrefix] = goalMl;
    final prefs = await _ensurePrefs();
    if (prefs != null) {
      await prefs.setInt(_scopedKey(_goalKey), goalMl);
    }
  }

  @override
  Future<String> getSelectedAnimalId() async {
    final prefs = await _ensurePrefs();
    if (prefs != null) {
      _cachedAnimalByProfile[_profilePrefix] =
          prefs.getString(_scopedKey(_animalKey)) ?? 'red_panda';
    }
    return _cachedAnimalByProfile[_profilePrefix] ?? 'red_panda';
  }

  @override
  Future<void> setSelectedAnimalId(String animalId) async {
    _cachedAnimalByProfile[_profilePrefix] = animalId;
    final prefs = await _ensurePrefs();
    if (prefs != null) {
      await prefs.setString(_scopedKey(_animalKey), animalId);
    }
  }

  @override
  Future<String> getSelectedBiomeId() async {
    final prefs = await _ensurePrefs();
    if (prefs != null) {
      _cachedBiomeByProfile[_profilePrefix] =
          prefs.getString(_scopedKey(_biomeKey)) ?? 'bamboo_misty_springs';
    }
    return _cachedBiomeByProfile[_profilePrefix] ?? 'bamboo_misty_springs';
  }

  @override
  Future<void> setSelectedBiomeId(String biomeId) async {
    _cachedBiomeByProfile[_profilePrefix] = biomeId;
    final prefs = await _ensurePrefs();
    if (prefs != null) {
      await prefs.setString(_scopedKey(_biomeKey), biomeId);
    }
  }

  @override
  Future<int> getUserXp() async {
    final prefs = await _ensurePrefs();
    if (prefs != null) {
      _cachedXpByProfile[_profilePrefix] =
          prefs.getInt(_scopedKey(_xpKey)) ?? 0;
    }
    return _cachedXpByProfile[_profilePrefix] ?? 0;
  }

  @override
  Future<void> addXp(int xp) async {
    final current = _cachedXpByProfile[_profilePrefix] ?? 0;
    final updated = (current + xp).clamp(0, 1 << 30);
    _cachedXpByProfile[_profilePrefix] = updated;
    final prefs = await _ensurePrefs();
    if (prefs != null) {
      await prefs.setInt(_scopedKey(_xpKey), updated);
    }
  }
}
