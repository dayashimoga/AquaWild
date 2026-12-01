import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/wildlife_rotation_scheduler.dart';
import '../../domain/models/wildlife_catalog_v3.dart';
import '../../domain/models/wildlife_rotation_models.dart';
import '../../domain/models/wildlife_species_v3.dart';
import 'biome_controller.dart';
import 'gamification_controller.dart';
import 'hydration_controller.dart';

/// Immutable UI & sync state managing daily/weekly/seasonal wildlife rotation,
/// discovered species collection sets, and the Monday–Sunday collector album.
class WildlifeRotationState {
  final WildlifeRotationSnapshot currentRotation;
  final WeeklyCollectionAlbum weeklyAlbum;
  final Set<String> discoveredSpeciesIds;
  final Set<int> triggeredMilestonesToday;
  final SanctuaryEncounterEvent? pendingEncounter;
  final bool isLoading;

  const WildlifeRotationState({
    required this.currentRotation,
    required this.weeklyAlbum,
    required this.discoveredSpeciesIds,
    this.triggeredMilestonesToday = const {},
    this.pendingEncounter,
    this.isLoading = false,
  });

  int get discoveredCount => discoveredSpeciesIds.length;
  int get totalCatalogCount => WildlifeCatalogV3.allV3Species.length;

  WildlifeRotationState copyWith({
    WildlifeRotationSnapshot? currentRotation,
    WeeklyCollectionAlbum? weeklyAlbum,
    Set<String>? discoveredSpeciesIds,
    Set<int>? triggeredMilestonesToday,
    SanctuaryEncounterEvent? pendingEncounter,
    bool clearPendingEncounter = false,
    bool? isLoading,
  }) {
    return WildlifeRotationState(
      currentRotation: currentRotation ?? this.currentRotation,
      weeklyAlbum: weeklyAlbum ?? this.weeklyAlbum,
      discoveredSpeciesIds: discoveredSpeciesIds ?? this.discoveredSpeciesIds,
      triggeredMilestonesToday:
          triggeredMilestonesToday ?? this.triggeredMilestonesToday,
      pendingEncounter: clearPendingEncounter
          ? null
          : (pendingEncounter ?? this.pendingEncounter),
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

/// Riverpod 3 Notifier driving deterministic + streak-personalized wildlife rotations
/// and persisting weekly collector album stamps across sessions.
class WildlifeRotationNotifier extends Notifier<WildlifeRotationState> {
  static const String _discoveredPrefsKey = 'v3_discovered_species_ids';
  static const String _albumPrefsPrefix = 'v3_weekly_album_';
  static const String _milestonesPrefsPrefix = 'v3_triggered_milestones_';
  static const List<int> _milestoneThresholds = [25, 50, 100];

  final WildlifeRotationScheduler _scheduler = const WildlifeRotationScheduler();
  DateTime? _overrideDate;

  @override
  WildlifeRotationState build() {
    ref.listen(gamificationProvider, (prev, next) {
      if (prev?.streak.currentStreakDays != next.streak.currentStreakDays) {
        _recomputeSchedule(
          streakDays: next.streak.currentStreakDays,
          activeBiomeId: ref.read(biomeProvider).activeBiome.id,
        );
      }
    });

    ref.listen(biomeProvider, (prev, next) {
      if (prev?.activeBiome.id != next.activeBiome.id) {
        _recomputeSchedule(
          streakDays: ref.read(gamificationProvider).streak.currentStreakDays,
          activeBiomeId: next.activeBiome.id,
        );
      }
    });

    ref.listen(hydrationProvider, (prev, next) {
      if (prev != null && next.entries.length > prev.entries.length) {
        evaluateHydrationMilestone(next.goal.progressPercent);
      }
    });

    final now = _overrideDate ?? DateTime.now();
    const initialDiscovered = {'red_panda', 'capybara', 'axolotl', 'grizzly_bear'};
    final initialSnapshot = _scheduler.generateSchedule(
      date: now,
      discoveredSpeciesIds: initialDiscovered,
    );
    final initialAlbum = _buildEmptyAlbum(_scheduler.resolveWeekStartMondayUtc(now));

    Future.microtask(() => loadPersistedRotation());

    return WildlifeRotationState(
      currentRotation: initialSnapshot,
      weeklyAlbum: initialAlbum,
      discoveredSpeciesIds: initialDiscovered,
    );
  }

  /// Loads discovered species & current Monday–Sunday collector album safely.
  Future<void> loadPersistedRotation() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted) return;

      final savedIds = prefs.getStringList(_discoveredPrefsKey);
      final persistedDiscovered = savedIds?.toSet() ?? const <String>{};
      final mergedDiscovered = <String>{
        ...persistedDiscovered,
        ...state.discoveredSpeciesIds,
      };

      final weekMonday =
          _scheduler.resolveWeekStartMondayUtc(_overrideDate ?? DateTime.now());
      final weekKey = _albumKeyForMonday(weekMonday);
      final rawAlbum = prefs.getString(weekKey);
      final WeeklyCollectionAlbum? persistedAlbum = rawAlbum != null
          ? WeeklyCollectionAlbum.fromMap(
              jsonDecode(rawAlbum) as Map<String, dynamic>,
            )
          : null;

      // Merge persisted stamps without ever erasing newer in-memory collected stamps
      final WeeklyCollectionAlbum baseMemoryAlbum = state.weeklyAlbum;
      final WeeklyCollectionAlbum nextAlbum =
          _mergeAlbums(baseMemoryAlbum, persistedAlbum);

      final dateKey = _scheduler
          .normalizeCalendarDateUtc(_overrideDate ?? DateTime.now())
          .toIso8601String()
          .substring(0, 10);
      final savedMilestones = prefs.getStringList('$_milestonesPrefsPrefix$dateKey');
      final mergedMilestones = <int>{
        ...state.triggeredMilestonesToday,
        ...(savedMilestones?.map(int.tryParse).whereType<int>() ?? const []),
      };

      if (!ref.mounted) return;
      state = state.copyWith(
        discoveredSpeciesIds: mergedDiscovered,
        weeklyAlbum: nextAlbum,
        triggeredMilestonesToday: mergedMilestones,
      );
      _recomputeSchedule(
        streakDays: ref.read(gamificationProvider).streak.currentStreakDays,
        activeBiomeId: ref.read(biomeProvider).activeBiome.id,
      );
    } catch (_) {
      // Safe no-op in tests where SharedPreferences channel isn't initialized
    }
  }

  /// Recomputes today's rotation cleanly for a specific calendar date (DST/midnight safe).
  void refreshForDate(DateTime calendarDate) {
    _overrideDate = calendarDate;
    final weekMonday = _scheduler.resolveWeekStartMondayUtc(calendarDate);
    final sameWeek =
        state.weeklyAlbum.weekStartMonday.year == weekMonday.year &&
            state.weeklyAlbum.weekStartMonday.month == weekMonday.month &&
            state.weeklyAlbum.weekStartMonday.day == weekMonday.day;
    if (!sameWeek) {
      state = state.copyWith(
        weeklyAlbum: _buildEmptyAlbum(weekMonday),
        triggeredMilestonesToday: const {},
        clearPendingEncounter: true,
      );
    } else {
      state = state.copyWith(
        triggeredMilestonesToday: const {},
        clearPendingEncounter: true,
      );
    }
    _recomputeSchedule(
      streakDays: ref.read(gamificationProvider).streak.currentStreakDays,
      activeBiomeId: ref.read(biomeProvider).activeBiome.id,
    );
  }

  /// Coalesced milestone evaluator (25% / 50% / 100%) preventing notification fatigue.
  Future<SanctuaryEncounterEvent?> evaluateHydrationMilestone(
    int progressPercent, {
    DateTime? timestamp,
  }) async {
    final newlyCrossed = _milestoneThresholds
        .where(
          (m) =>
              progressPercent >= m &&
              !state.triggeredMilestonesToday.contains(m),
        )
        .toList(growable: false);

    if (newlyCrossed.isEmpty) return null;

    // Emit ONLY the highest newly crossed milestone event to eliminate spam
    final highest = newlyCrossed.last;
    final rotation = state.currentRotation;
    final now = _scheduler.normalizeCalendarDateUtc(
      timestamp ?? _overrideDate ?? DateTime.now(),
    );

    final WildlifeSpeciesEntry encounterSpecies;
    final EncounterDiscoverySource source;
    if (highest >= 100) {
      encounterSpecies =
          rotation.bonusRareEncounter ?? rotation.dailyFeaturedCompanion;
      source = rotation.isRareOrMythicWindow
          ? EncounterDiscoverySource.rareSpawn
          : rotation.discoverySource;
    } else if (highest >= 50) {
      encounterSpecies = rotation.dailyFeaturedCompanion;
      source = rotation.discoverySource;
    } else {
      encounterSpecies = rotation.dailyVisitingBird;
      source = EncounterDiscoverySource.daily;
    }

    final event = SanctuaryEncounterEvent(
      milestonePercent: highest,
      species: encounterSpecies,
      discoverySource: source,
      triggeredAt: now,
    );

    final updatedMilestones = Set<int>.from(state.triggeredMilestonesToday)
      ..addAll(newlyCrossed);
    state = state.copyWith(
      triggeredMilestonesToday: updatedMilestones,
      pendingEncounter: event,
    );

    await recordDiscovery(
      encounterSpecies.id,
      source: source,
      timestamp: now,
    );

    try {
      final prefs = await SharedPreferences.getInstance();
      final dateKey = rotation.utcDateKey;
      await prefs.setStringList(
        '$_milestonesPrefsPrefix$dateKey',
        updatedMilestones.map((e) => e.toString()).toList(growable: false),
      );
    } catch (_) {}

    return event;
  }

  /// Dismisses the active celebration encounter modal cleanly.
  void dismissPendingEncounter() {
    state = state.copyWith(clearPendingEncounter: true);
  }

  /// Records a wildlife/bird sighting into discovered history & stamps today's Mon–Sun slot.
  Future<void> recordDiscovery(
    String speciesId, {
    EncounterDiscoverySource source = EncounterDiscoverySource.daily,
    DateTime? timestamp,
  }) async {
    final now = _scheduler.normalizeCalendarDateUtc(
      timestamp ?? _overrideDate ?? DateTime.now(),
    );
    final dayOfWeek = now.weekday; // 1 = Mon .. 7 = Sun
    final entry = WildlifeCatalogV3.tryFindEntry(speciesId);
    final rarity = entry?.rarity ?? SpeciesRarity.common;

    final updatedDiscovered = Set<String>.from(state.discoveredSpeciesIds)
      ..add(speciesId);

    final updatedSlots = state.weeklyAlbum.slots.map((slot) {
      if (slot.dayOfWeek == dayOfWeek) {
        return WeeklyCollectionStamp(
          dayOfWeek: dayOfWeek,
          speciesId: speciesId,
          rarity: rarity,
          discoverySource: source,
          earnedAt: now,
        );
      }
      return slot;
    }).toList(growable: false);

    final updatedAlbum = WeeklyCollectionAlbum(
      weekStartMonday: state.weeklyAlbum.weekStartMonday,
      slots: updatedSlots,
    );

    state = state.copyWith(
      discoveredSpeciesIds: updatedDiscovered,
      weeklyAlbum: updatedAlbum,
    );
    _recomputeSchedule(
      streakDays: ref.read(gamificationProvider).streak.currentStreakDays,
      activeBiomeId: ref.read(biomeProvider).activeBiome.id,
    );

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _discoveredPrefsKey,
        updatedDiscovered.toList(growable: false),
      );
      await prefs.setString(
        _albumKeyForMonday(updatedAlbum.weekStartMonday),
        jsonEncode(updatedAlbum.toMap()),
      );
    } catch (_) {}
  }

  void _recomputeSchedule({
    required int streakDays,
    required String activeBiomeId,
  }) {
    if (!ref.mounted) return;
    final date = _overrideDate ?? DateTime.now();
    final updated = _scheduler.generateSchedule(
      date: date,
      currentStreakDays: streakDays,
      activeBiomeId: activeBiomeId,
      discoveredSpeciesIds: state.discoveredSpeciesIds,
    );
    state = state.copyWith(currentRotation: updated);
  }

  WeeklyCollectionAlbum _mergeAlbums(
    WeeklyCollectionAlbum memoryAlbum,
    WeeklyCollectionAlbum? persistedAlbum,
  ) {
    if (persistedAlbum == null) return memoryAlbum;
    final sameWeek =
        memoryAlbum.weekStartMonday.year ==
            persistedAlbum.weekStartMonday.year &&
        memoryAlbum.weekStartMonday.month ==
            persistedAlbum.weekStartMonday.month &&
        memoryAlbum.weekStartMonday.day == persistedAlbum.weekStartMonday.day;
    if (!sameWeek) return memoryAlbum;

    final mergedSlots = List.generate(7, (idx) {
      final day = idx + 1;
      final memSlot = memoryAlbum.slots.firstWhere(
        (s) => s.dayOfWeek == day,
        orElse: () => WeeklyCollectionStamp(dayOfWeek: day),
      );
      if (memSlot.isCollected) return memSlot;
      return persistedAlbum.slots.firstWhere(
        (s) => s.dayOfWeek == day,
        orElse: () => memSlot,
      );
    }, growable: false);

    return WeeklyCollectionAlbum(
      weekStartMonday: memoryAlbum.weekStartMonday,
      slots: mergedSlots,
    );
  }

  WeeklyCollectionAlbum _buildEmptyAlbum(DateTime mondayUtc) {
    return WeeklyCollectionAlbum(
      weekStartMonday: mondayUtc,
      slots: List.generate(
        7,
        (idx) => WeeklyCollectionStamp(dayOfWeek: idx + 1),
        growable: false,
      ),
    );
  }

  String _albumKeyForMonday(DateTime mondayUtc) {
    final m = mondayUtc.month.toString().padLeft(2, '0');
    final d = mondayUtc.day.toString().padLeft(2, '0');
    return '$_albumPrefsPrefix${mondayUtc.year}-$m-$d';
  }
}

final wildlifeRotationProvider =
    NotifierProvider<WildlifeRotationNotifier, WildlifeRotationState>(
  WildlifeRotationNotifier.new,
);
