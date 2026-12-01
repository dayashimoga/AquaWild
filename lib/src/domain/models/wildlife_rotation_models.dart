import 'hydration_biome.dart';
import 'wildlife_catalog_v3.dart';
import 'wildlife_species_v3.dart';

/// Immutable snapshot capturing today's deterministic & personalized wildlife rotation,
/// weekly habitat migration, seasonal resonance, streak-boosted rare spawns, and 7-day forecast.
class WildlifeRotationSnapshot {
  final DateTime utcCalendarDate;
  final int isoWeekNumber;
  final SeasonWindow activeSeason;
  final WildlifeSpeciesEntry dailyFeaturedCompanion;
  final WildlifeSpeciesEntry dailyVisitingBird;
  final HydrationBiome weeklyMigratingBiome;
  final int streakAffinityTier; // 0 = baseline, 1 = 3+ days Rare boost, 2 = 7+ days Mythic resonance
  final bool isRareOrMythicWindow;
  final WildlifeSpeciesEntry? bonusRareEncounter;
  final EncounterDiscoverySource discoverySource;
  final List<WildlifeSpeciesEntry> upcoming7DayForecast;

  const WildlifeRotationSnapshot({
    required this.utcCalendarDate,
    required this.isoWeekNumber,
    required this.activeSeason,
    required this.dailyFeaturedCompanion,
    required this.dailyVisitingBird,
    required this.weeklyMigratingBiome,
    required this.streakAffinityTier,
    required this.isRareOrMythicWindow,
    this.bonusRareEncounter,
    required this.discoverySource,
    required this.upcoming7DayForecast,
  });

  String get utcDateKey {
    final m = utcCalendarDate.month.toString().padLeft(2, '0');
    final d = utcCalendarDate.day.toString().padLeft(2, '0');
    return '${utcCalendarDate.year}-$m-$d';
  }

  String get affinityTierLabel {
    switch (streakAffinityTier) {
      case 2:
        return 'Mythic Sanctuary Resonance (7d+ Streak)';
      case 1:
        return 'Rare Encounter Boost (3d+ Streak)';
      default:
        return 'Balanced Daily Migration';
    }
  }

  Map<String, dynamic> toJson() => {
        'utcCalendarDate': utcDateKey,
        'isoWeekNumber': isoWeekNumber,
        'activeSeason': activeSeason.name,
        'dailyFeaturedCompanionId': dailyFeaturedCompanion.id,
        'dailyVisitingBirdId': dailyVisitingBird.id,
        'weeklyMigratingBiomeId': weeklyMigratingBiome.id,
        'streakAffinityTier': streakAffinityTier,
        'isRareOrMythicWindow': isRareOrMythicWindow,
        'bonusRareEncounterId': bonusRareEncounter?.id,
        'discoverySource': discoverySource.name,
        'upcoming7DayIds': upcoming7DayForecast.map((e) => e.id).toList(),
      };

  factory WildlifeRotationSnapshot.fromJson(Map<String, dynamic> json) {
    final parsedDate = DateTime.tryParse(json['utcCalendarDate']?.toString() ?? '') ??
        DateTime.now().toUtc();
    final utcDate = DateTime.utc(parsedDate.year, parsedDate.month, parsedDate.day);

    final forecastIds = (json['upcoming7DayIds'] as List<dynamic>? ?? [])
        .map((e) => WildlifeCatalogV3.tryFindEntry(e.toString()))
        .whereType<WildlifeSpeciesEntry>()
        .toList(growable: false);

    return WildlifeRotationSnapshot(
      utcCalendarDate: utcDate,
      isoWeekNumber: (json['isoWeekNumber'] as num?)?.toInt() ?? 1,
      activeSeason: SeasonWindow.values.firstWhere(
        (s) => s.name == json['activeSeason'],
        orElse: () => SeasonWindow.spring,
      ),
      dailyFeaturedCompanion: WildlifeCatalogV3.tryFindEntry(
            json['dailyFeaturedCompanionId']?.toString() ?? '',
          ) ??
          WildlifeCatalogV3.allV3Species.first,
      dailyVisitingBird: WildlifeCatalogV3.tryFindEntry(
            json['dailyVisitingBirdId']?.toString() ?? '',
          ) ??
          WildlifeCatalogV3.exoticBirds.first,
      weeklyMigratingBiome: HydrationBiome.findById(
        json['weeklyMigratingBiomeId']?.toString() ?? HydrationBiome.allBiomes.first.id,
      ),
      streakAffinityTier: (json['streakAffinityTier'] as num?)?.toInt() ?? 0,
      isRareOrMythicWindow: json['isRareOrMythicWindow'] as bool? ?? false,
      bonusRareEncounter: json['bonusRareEncounterId'] != null
          ? WildlifeCatalogV3.tryFindEntry(json['bonusRareEncounterId'].toString())
          : null,
      discoverySource: EncounterDiscoverySource.values.firstWhere(
        (d) => d.name == json['discoverySource'],
        orElse: () => EncounterDiscoverySource.daily,
      ),
      upcoming7DayForecast: forecastIds,
    );
  }
}

/// Sanctuary milestone encounter event fired at 25%, 50%, or 100% daily hydration.
class SanctuaryEncounterEvent {
  final int milestonePercent; // 25, 50, or 100
  final WildlifeSpeciesEntry species;
  final EncounterDiscoverySource discoverySource;
  final DateTime triggeredAt;

  const SanctuaryEncounterEvent({
    required this.milestonePercent,
    required this.species,
    required this.discoverySource,
    required this.triggeredAt,
  });

  bool get isRareOrMythic =>
      species.rarity == SpeciesRarity.rare ||
      species.rarity == SpeciesRarity.mythic;

  String get milestoneTitle {
    switch (milestonePercent) {
      case 100:
        return isRareOrMythic
            ? '100% Peak Oasis — Rare Sighting!'
            : '100% Daily Hydration — Sanctuary Peak!';
      case 50:
        return '50% Midday Balance — Companion Arrived!';
      default:
        return '25% Morning Ripple — Visitor Spotted!';
    }
  }
}
