import '../../domain/models/hydration_biome.dart';
import '../../domain/models/wildlife_catalog_v3.dart';
import '../../domain/models/wildlife_rotation_models.dart';
import '../../domain/models/wildlife_species_v3.dart';

/// Deterministic, timezone-safe wildlife rotation & migration engine.
/// Blends daily featured species, exotic visiting birds, weekly biome migrations,
/// seasonal affinity, hydration streak rarity boosts, and discovery freshness.
class WildlifeRotationScheduler {
  const WildlifeRotationScheduler();

  /// Normalizes any local/UTC [DateTime] to a pure calendar UTC midnight date
  /// so timezone offsets and DST shifts never trigger double or missed daily resets.
  DateTime normalizeCalendarDateUtc(DateTime input) {
    return DateTime.utc(input.year, input.month, input.day);
  }

  /// Computes ISO-8601 week number (`1..53`) deterministically for weekly biome migrations.
  int computeIsoWeekNumber(DateTime calendarDate) {
    final normalized = normalizeCalendarDateUtc(calendarDate);
    final jan1 = DateTime.utc(normalized.year, 1, 1);
    final daysSinceYearStart = normalized.difference(jan1).inDays;
    return ((daysSinceYearStart + jan1.weekday - 1) / 7).floor() + 1;
  }

  /// Resolves meteorological [SeasonWindow] cleanly from calendar month.
  SeasonWindow resolveSeason(DateTime calendarDate) {
    switch (calendarDate.month) {
      case 3:
      case 4:
      case 5:
        return SeasonWindow.spring;
      case 6:
      case 7:
      case 8:
        return SeasonWindow.summer;
      case 9:
      case 10:
      case 11:
        return SeasonWindow.autumn;
      default:
        return SeasonWindow.winter;
    }
  }

  /// Derives streak resonance tier boosting Rare/Mythic encounter odds:
  /// - Tier 0 (`0–2 days`): Balanced Common/Uncommon rotation
  /// - Tier 1 (`3–6 days`): Rare wildlife boost (+28 weight)
  /// - Tier 2 (`7+ days`): Mythic Sanctuary Resonance (+40 weight & guaranteed mythic chance)
  int computeStreakAffinityTier(int currentStreakDays) {
    if (currentStreakDays >= 7) return 2;
    if (currentStreakDays >= 3) return 1;
    return 0;
  }

  /// Computes the Monday 00:00 UTC anchor for a given calendar date's Mon–Sun collector week.
  DateTime resolveWeekStartMondayUtc(DateTime calendarDate) {
    final normalized = normalizeCalendarDateUtc(calendarDate);
    return normalized.subtract(Duration(days: normalized.weekday - 1));
  }

  /// Deterministic daily bird visitor selection for pool coexistence & sky ambience.
  WildlifeSpeciesEntry resolveDailyVisitingBird({
    required DateTime date,
    String? preferredBiomeId,
    int currentStreakDays = 0,
    Set<String> discoveredSpeciesIds = const {},
  }) {
    final utcDate = normalizeCalendarDateUtc(date);
    final birds = WildlifeCatalogV3.exoticBirds;
    final season = resolveSeason(utcDate);
    final tier = computeStreakAffinityTier(currentStreakDays);
    final seed = _dateHash(utcDate, salt: 31);

    return _pickWeightedSpecies(
      candidates: birds,
      seed: seed,
      activeSeason: season,
      targetBiomeId: preferredBiomeId ?? _weeklyBiome(utcDate).id,
      streakAffinityTier: tier,
      discoveredSpeciesIds: discoveredSpeciesIds,
    );
  }

  /// Generates a complete deterministic & personalized rotation snapshot for [date].
  WildlifeRotationSnapshot generateSchedule({
    required DateTime date,
    int currentStreakDays = 0,
    String? activeBiomeId,
    Set<String> discoveredSpeciesIds = const {},
    int personalizationSeed = 17,
  }) {
    final utcDate = normalizeCalendarDateUtc(date);
    final season = resolveSeason(utcDate);
    final isoWeek = computeIsoWeekNumber(utcDate);
    final migratingBiome = _weeklyBiome(utcDate);
    final affinityTier = computeStreakAffinityTier(currentStreakDays);
    final targetBiomeId = activeBiomeId ?? migratingBiome.id;

    final featured = _selectDailyFeatured(
      utcDate: utcDate,
      season: season,
      targetBiomeId: targetBiomeId,
      affinityTier: affinityTier,
      discoveredSpeciesIds: discoveredSpeciesIds,
      personalizationSeed: personalizationSeed,
    );

    final visitingBird = resolveDailyVisitingBird(
      date: utcDate,
      preferredBiomeId: targetBiomeId,
      currentStreakDays: currentStreakDays,
      discoveredSpeciesIds: discoveredSpeciesIds,
    );

    final rarePool = WildlifeCatalogV3.allV3Species
        .where(
          (e) =>
              e.rarity == SpeciesRarity.rare ||
              (affinityTier >= 2 && e.rarity == SpeciesRarity.mythic),
        )
        .toList(growable: false);

    final int rareTriggerMod = (_dateHash(utcDate, salt: 97 + personalizationSeed) % 10);
    final bool isRareWindow =
        affinityTier >= 2 || (affinityTier == 1 && rareTriggerMod < 6) || rareTriggerMod == 0;

    final WildlifeSpeciesEntry? bonusRare = (isRareWindow && rarePool.isNotEmpty)
        ? _pickWeightedSpecies(
            candidates: rarePool,
            seed: _dateHash(utcDate, salt: 149 + personalizationSeed),
            activeSeason: season,
            targetBiomeId: targetBiomeId,
            streakAffinityTier: affinityTier,
            discoveredSpeciesIds: discoveredSpeciesIds,
          )
        : null;

    final EncounterDiscoverySource source;
    if (featured.traits.preferredSeason == season) {
      source = EncounterDiscoverySource.seasonal;
    } else if (featured.animal.habitatBiomeId == migratingBiome.id) {
      source = EncounterDiscoverySource.weekly;
    } else if (featured.rarity == SpeciesRarity.rare ||
        featured.rarity == SpeciesRarity.mythic) {
      source = EncounterDiscoverySource.rareSpawn;
    } else {
      source = EncounterDiscoverySource.daily;
    }

    // Build 7-day forward forecast without repeating today's featured animal consecutively
    final List<WildlifeSpeciesEntry> forecast = [];
    String prevId = featured.id;
    for (int offset = 1; offset <= 7; offset++) {
      final futureDate = utcDate.add(Duration(days: offset));
      final futureSeason = resolveSeason(futureDate);
      final futureBiome = _weeklyBiome(futureDate).id;
      var pick = _selectDailyFeatured(
        utcDate: futureDate,
        season: futureSeason,
        targetBiomeId: activeBiomeId ?? futureBiome,
        affinityTier: affinityTier,
        discoveredSpeciesIds: discoveredSpeciesIds,
        personalizationSeed: personalizationSeed,
        excludedId: prevId,
      );
      prevId = pick.id;
      forecast.add(pick);
    }

    return WildlifeRotationSnapshot(
      utcCalendarDate: utcDate,
      isoWeekNumber: isoWeek,
      activeSeason: season,
      dailyFeaturedCompanion: featured,
      dailyVisitingBird: visitingBird,
      weeklyMigratingBiome: migratingBiome,
      streakAffinityTier: affinityTier,
      isRareOrMythicWindow: isRareWindow,
      bonusRareEncounter: bonusRare,
      discoverySource: source,
      upcoming7DayForecast: List.unmodifiable(forecast),
    );
  }

  WildlifeSpeciesEntry _selectDailyFeatured({
    required DateTime utcDate,
    required SeasonWindow season,
    required String targetBiomeId,
    required int affinityTier,
    required Set<String> discoveredSpeciesIds,
    required int personalizationSeed,
    String? excludedId,
  }) {
    final candidates = excludedId == null
        ? WildlifeCatalogV3.allV3Species
        : WildlifeCatalogV3.allV3Species
            .where((e) => e.id != excludedId)
            .toList(growable: false);
    return _pickWeightedSpecies(
      candidates: candidates,
      seed: _dateHash(utcDate, salt: personalizationSeed),
      activeSeason: season,
      targetBiomeId: targetBiomeId,
      streakAffinityTier: affinityTier,
      discoveredSpeciesIds: discoveredSpeciesIds,
    );
  }

  WildlifeSpeciesEntry _pickWeightedSpecies({
    required List<WildlifeSpeciesEntry> candidates,
    required int seed,
    required SeasonWindow activeSeason,
    required String targetBiomeId,
    required int streakAffinityTier,
    required Set<String> discoveredSpeciesIds,
  }) {
    if (candidates.isEmpty) return WildlifeCatalogV3.allV3Species.first;

    // Score each candidate and collect top-band finalists for rich deterministic variety
    final scored = <(WildlifeSpeciesEntry entry, int score)>[];
    for (final entry in candidates) {
      int weight = 10;
      if (entry.traits.preferredSeason == activeSeason) {
        weight += 30;
      } else if (entry.traits.preferredSeason == SeasonWindow.allYear) {
        weight += 10;
      }
      if (entry.animal.habitatBiomeId == targetBiomeId) {
        weight += 25;
      }
      if (!discoveredSpeciesIds.contains(entry.id)) {
        weight += 20;
      }
      switch (entry.rarity) {
        case SpeciesRarity.starter:
          weight += 6;
          break;
        case SpeciesRarity.common:
          weight += 12;
          break;
        case SpeciesRarity.uncommon:
          weight += 14;
          break;
        case SpeciesRarity.rare:
          weight += streakAffinityTier >= 1 ? 28 : 4;
          break;
        case SpeciesRarity.mythic:
          weight += streakAffinityTier >= 2 ? 40 : -4;
          break;
      }
      scored.add((entry, weight));
    }

    scored.sort((a, b) => b.$2.compareTo(a.$2));
    final finalistPoolSize = (scored.length / 3).ceil().clamp(3, 12);
    final finalists = scored.take(finalistPoolSize).toList(growable: false);
    return finalists[seed.abs() % finalists.length].$1;
  }

  HydrationBiome _weeklyBiome(DateTime utcDate) {
    final week = computeIsoWeekNumber(utcDate);
    const biomes = HydrationBiome.allBiomes;
    return biomes[(utcDate.year + week) % biomes.length];
  }

  int _dateHash(DateTime utcDate, {int salt = 0}) {
    final dayCode = utcDate.year * 10000 + utcDate.month * 100 + utcDate.day;
    int hash = dayCode ^ (salt * 2654435761);
    hash = ((hash >> 16) ^ hash) * 0x45d9f3b;
    hash = ((hash >> 16) ^ hash) * 0x45d9f3b;
    return (hash >> 16) ^ hash;
  }
}
