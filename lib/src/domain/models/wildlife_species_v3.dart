/// Taxonomic classification grouping animals and exotic birds across ecosystems.
enum TaxonomicClass {
  mammal,
  exoticBird,
  aquatic,
  amphibian,
  reptile,
}

/// All 6 autonomous and user-interactive locomotion/behavioral gaits.
enum WildlifeGait {
  walking,
  flying,
  swimming,
  resting,
  observing,
  reacting,
}

/// Rarity weighting used by the intelligent daily/weekly/seasonal rotation engine.
enum SpeciesRarity {
  starter,
  common,
  uncommon,
  rare,
  mythic,
}

/// Composable storybook vector rendering archetype driving 55+ illustrated species.
enum CreatureVectorArchetype {
  arborealPandaBear,
  ungulateCamelid,
  felineCarnivore,
  exoticPerchingBird,
  waterfowlSeabird,
  aquaticAmphibian,
}

/// Ecological seasons governing migration availability.
enum SeasonWindow {
  spring,
  summer,
  autumn,
  winter,
  allYear,
}

/// Extended v3.0 biological, behavioral, acoustic, and vector trait contract for a species.
class WildlifeTraitSpec {
  final String speciesId;
  final TaxonomicClass taxonomicClass;
  final CreatureVectorArchetype archetype;
  final List<WildlifeGait> supportedGaits;
  final SpeciesRarity rarity;
  final SeasonWindow preferredSeason;
  final String acousticCallProfile;
  final String ecologicalFact;
  final String conservationStatus;
  final String? signatureAccessory;

  const WildlifeTraitSpec({
    required this.speciesId,
    required this.taxonomicClass,
    required this.archetype,
    required this.supportedGaits,
    required this.rarity,
    this.preferredSeason = SeasonWindow.allYear,
    required this.acousticCallProfile,
    required this.ecologicalFact,
    this.conservationStatus = 'Least Concern',
    this.signatureAccessory,
  });

  bool supportsGait(WildlifeGait gait) => supportedGaits.contains(gait);
  bool get isBird => taxonomicClass == TaxonomicClass.exoticBird;

  Map<String, dynamic> toMap() => {
        'speciesId': speciesId,
        'taxonomicClass': taxonomicClass.name,
        'archetype': archetype.name,
        'supportedGaits': supportedGaits.map((g) => g.name).toList(),
        'rarity': rarity.name,
        'preferredSeason': preferredSeason.name,
        'acousticCallProfile': acousticCallProfile,
        'ecologicalFact': ecologicalFact,
        'conservationStatus': conservationStatus,
        'signatureAccessory': signatureAccessory,
      };

  factory WildlifeTraitSpec.fromMap(Map<String, dynamic> map) {
    final rawGaits = (map['supportedGaits'] as List<dynamic>? ?? [])
        .map((e) => WildlifeGait.values.firstWhere(
              (g) => g.name == e.toString(),
              orElse: () => WildlifeGait.observing,
            ))
        .toList();

    return WildlifeTraitSpec(
      speciesId: map['speciesId'] as String? ?? 'red_panda',
      taxonomicClass: TaxonomicClass.values.firstWhere(
        (c) => c.name == map['taxonomicClass'],
        orElse: () => TaxonomicClass.mammal,
      ),
      archetype: CreatureVectorArchetype.values.firstWhere(
        (a) => a.name == map['archetype'],
        orElse: () => CreatureVectorArchetype.arborealPandaBear,
      ),
      supportedGaits:
          rawGaits.isEmpty ? const [WildlifeGait.observing] : rawGaits,
      rarity: SpeciesRarity.values.firstWhere(
        (r) => r.name == map['rarity'],
        orElse: () => SpeciesRarity.common,
      ),
      preferredSeason: SeasonWindow.values.firstWhere(
        (s) => s.name == map['preferredSeason'],
        orElse: () => SeasonWindow.allYear,
      ),
      acousticCallProfile: map['acousticCallProfile'] as String? ?? 'soft_chirp',
      ecologicalFact: map['ecologicalFact'] as String? ?? '',
      conservationStatus:
          map['conservationStatus'] as String? ?? 'Least Concern',
      signatureAccessory: map['signatureAccessory'] as String?,
    );
  }
}

/// Source trigger for how a wildlife visitor appeared in a user's sanctuary.
enum EncounterDiscoverySource {
  daily,
  weekly,
  seasonal,
  rareSpawn,
  manual,
}

/// Represents an earned or rotating stamp slot in the Mon–Sun "You're Collecting Animals" strip.
class WeeklyCollectionStamp {
  final int dayOfWeek; // 1 = Mon .. 7 = Sun
  final String? speciesId;
  final SpeciesRarity rarity;
  final EncounterDiscoverySource discoverySource;
  final DateTime? earnedAt;

  const WeeklyCollectionStamp({
    required this.dayOfWeek,
    this.speciesId,
    this.rarity = SpeciesRarity.common,
    this.discoverySource = EncounterDiscoverySource.daily,
    this.earnedAt,
  });

  bool get isCollected => speciesId != null && speciesId!.isNotEmpty;

  String get weekdayLabel {
    const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final idx = (dayOfWeek - 1).clamp(0, 6);
    return labels[idx];
  }

  Map<String, dynamic> toMap() => {
        'dayOfWeek': dayOfWeek,
        'speciesId': speciesId,
        'rarity': rarity.name,
        'discoverySource': discoverySource.name,
        'earnedAt': earnedAt?.toIso8601String(),
      };

  factory WeeklyCollectionStamp.fromMap(Map<String, dynamic> map) {
    return WeeklyCollectionStamp(
      dayOfWeek: (map['dayOfWeek'] as num?)?.toInt().clamp(1, 7) ?? 1,
      speciesId: map['speciesId'] as String?,
      rarity: SpeciesRarity.values.firstWhere(
        (r) => r.name == map['rarity'],
        orElse: () => SpeciesRarity.common,
      ),
      discoverySource: EncounterDiscoverySource.values.firstWhere(
        (d) => d.name == map['discoverySource'],
        orElse: () => EncounterDiscoverySource.daily,
      ),
      earnedAt: map['earnedAt'] != null
          ? DateTime.tryParse(map['earnedAt'].toString())
          : null,
    );
  }
}

/// 7-day Monday-to-Sunday collector album matching the reference wildlife album loop.
class WeeklyCollectionAlbum {
  final DateTime weekStartMonday;
  final List<WeeklyCollectionStamp> slots;

  const WeeklyCollectionAlbum({
    required this.weekStartMonday,
    required this.slots,
  });

  int get collectedCount => slots.where((s) => s.isCollected).length;
  double get completionFraction =>
      slots.isEmpty ? 0.0 : (collectedCount / slots.length).clamp(0.0, 1.0);

  Map<String, dynamic> toMap() => {
        'weekStartMonday': weekStartMonday.toIso8601String(),
        'slots': slots.map((s) => s.toMap()).toList(),
      };

  factory WeeklyCollectionAlbum.fromMap(Map<String, dynamic> map) {
    final parsedSlots = (map['slots'] as List<dynamic>? ?? [])
        .map((e) => WeeklyCollectionStamp.fromMap(e as Map<String, dynamic>))
        .toList();
    return WeeklyCollectionAlbum(
      weekStartMonday: DateTime.tryParse(map['weekStartMonday']?.toString() ?? '') ??
          DateTime.now(),
      slots: parsedSlots,
    );
  }
}
