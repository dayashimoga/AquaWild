import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/plugins/content_plugin_registry.dart';
import 'animal_evolution_stage.dart';
import 'exotic_animal.dart';
import 'wildlife_catalog_tier3_v3.dart';
import 'wildlife_species_v3.dart';

/// Pairs a companion [ExoticAnimal] card with its rich v3.0 biological,
/// acoustic, seasonal, rarity, and vector archetype palette metadata.
class WildlifeSpeciesEntry {
  final ExoticAnimal animal;
  final WildlifeTraitSpec traits;
  final Color secondaryColor;
  final Color bellyColor;
  final Color beakOrMuzzleColor;
  final String? displayPattern;

  const WildlifeSpeciesEntry({
    required this.animal,
    required this.traits,
    required this.secondaryColor,
    required this.bellyColor,
    this.beakOrMuzzleColor = const Color(0xFFFFD54F),
    this.displayPattern,
  });

  String get id => animal.id;
  TaxonomicClass get taxonomicClass => traits.taxonomicClass;
  CreatureVectorArchetype get archetype => traits.archetype;
  SpeciesRarity get rarity => traits.rarity;
}

/// Centralized data-driven v3.0 catalog of 36+ Tier 1-2 wildlife & exotic bird species.
/// Preserves legacy `ExoticAnimal.allAnimals` (length 10) for backward compatibility
/// while powering the expanded Sanctuary, Composable Painters, Rotation & Field Guide.
class WildlifeCatalogV3 {
  WildlifeCatalogV3._();

  static const List<WildlifeSpeciesEntry> _coreEntries = [
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'red_panda',
        name: 'Ruby the Red Panda',
        scientificName: 'Ailurus fulgens',
        lore: 'Playful cloud-forest guardian who lounges serenely in highland springs.',
        habitatBiomeId: 'bamboo_misty_springs',
        unlockXp: 0,
        accentColor: Color(0xFFD84315),
        defaultCapacityMl: 2500,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'Himalayan Temperate Cloud Forests',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'red_panda',
        taxonomicClass: TaxonomicClass.mammal,
        archetype: CreatureVectorArchetype.arborealPandaBear,
        supportedGaits: [
          WildlifeGait.walking,
          WildlifeGait.resting,
          WildlifeGait.observing,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.starter,
        acousticCallProfile: 'soft_trill_squeak',
        ecologicalFact:
            'Red pandas use their ringed tails like warm blankets in chilly mountain mist.',
        conservationStatus: 'Endangered',
      ),
      secondaryColor: Color(0xFF3E2723),
      bellyColor: Color(0xFFFFF8E7),
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'capybara',
        name: 'Cappy the Capybara',
        scientificName: 'Hydrochoerus hydrochaeris',
        lore: 'The undisputed zen master of hot springs, radiating tranquility and balanced hydration.',
        habitatBiomeId: 'thermal_yuzu_onsen',
        unlockXp: 0,
        accentColor: Color(0xFF8D6E63),
        defaultCapacityMl: 2600,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'South American Wetland Basins',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'capybara',
        taxonomicClass: TaxonomicClass.mammal,
        archetype: CreatureVectorArchetype.arborealPandaBear,
        supportedGaits: [
          WildlifeGait.swimming,
          WildlifeGait.walking,
          WildlifeGait.resting,
          WildlifeGait.observing,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.starter,
        acousticCallProfile: 'zen_purr_click',
        ecologicalFact:
            'Capybaras are semi-aquatic grazers that can nap peacefully while submerged to their noses.',
        signatureAccessory: 'onsen_towel',
      ),
      secondaryColor: Color(0xFF5D4037),
      bellyColor: Color(0xFFD7CCC8),
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'axolotl',
        name: 'Lottie the Axolotl',
        scientificName: 'Ambystoma mexicanum',
        lore: 'Mystic ancient water spirit whose feathery gills shimmer with bioluminescence.',
        habitatBiomeId: 'bioluminescent_cenote',
        unlockXp: 0,
        accentColor: Color(0xFFF48FB1),
        defaultCapacityMl: 2400,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'Lake Xochimilco Subsurface Canals',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'axolotl',
        taxonomicClass: TaxonomicClass.amphibian,
        archetype: CreatureVectorArchetype.aquaticAmphibian,
        supportedGaits: [
          WildlifeGait.swimming,
          WildlifeGait.resting,
          WildlifeGait.observing,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.starter,
        acousticCallProfile: 'bubble_chime',
        ecologicalFact:
            'Axolotls absorb oxygen directly through their luminous external feathery gills.',
        conservationStatus: 'Critically Endangered',
      ),
      secondaryColor: Color(0xFFFF4081),
      bellyColor: Color(0xFFFCE4EC),
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'sea_otter',
        name: 'Ollie the Sea Otter',
        scientificName: 'Enhydra lutris',
        lore: 'Ebullient kelp-dweller who floats on waves holding precious stones and refreshing drops.',
        habitatBiomeId: 'kelp_forest_lagoon',
        unlockXp: 1300,
        accentColor: Color(0xFF4DB6AC),
        defaultCapacityMl: 2500,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'Pacific Coastal Giant Kelp Forests',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'sea_otter',
        taxonomicClass: TaxonomicClass.mammal,
        archetype: CreatureVectorArchetype.aquaticAmphibian,
        supportedGaits: [
          WildlifeGait.swimming,
          WildlifeGait.resting,
          WildlifeGait.observing,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.uncommon,
        acousticCallProfile: 'playful_otter_whistle',
        ecologicalFact:
            'Sea otters hold paws while drifting in kelp forests so they stay together overnight.',
        conservationStatus: 'Endangered',
      ),
      secondaryColor: Color(0xFF795548),
      bellyColor: Color(0xFFFFF3E0),
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'andean_llama',
        name: 'Luna the Andean Llama',
        scientificName: 'Lama glama',
        lore: 'Stoic high-altitude explorer thriving across mountain mists and glacial brooks.',
        habitatBiomeId: 'andean_cloud_oasis',
        unlockXp: 2000,
        accentColor: Color(0xFFFFB74D),
        defaultCapacityMl: 2800,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'High Altiplano Andean Plateau',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'andean_llama',
        taxonomicClass: TaxonomicClass.mammal,
        archetype: CreatureVectorArchetype.ungulateCamelid,
        supportedGaits: [
          WildlifeGait.walking,
          WildlifeGait.resting,
          WildlifeGait.observing,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.uncommon,
        acousticCallProfile: 'warm_hum',
        ecologicalFact:
            'Andean llamas efficiently conserve moisture across windswept 4,000-meter ridges.',
        signatureAccessory: 'rainbow_blanket',
      ),
      secondaryColor: Color(0xFF00B8E6),
      bellyColor: Color(0xFFFAF6EE),
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'arctic_fox',
        name: 'Freya the Arctic Fox',
        scientificName: 'Vulpes lagopus',
        lore: 'Fleet tundra runner with a snow-white coat reflecting aurora borealis ripples.',
        habitatBiomeId: 'aurora_glacier',
        unlockXp: 2800,
        accentColor: Color(0xFFE0F7FA),
        defaultCapacityMl: 2400,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'Subpolar Tundra & Sea Ice',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'arctic_fox',
        taxonomicClass: TaxonomicClass.mammal,
        archetype: CreatureVectorArchetype.felineCarnivore,
        supportedGaits: [
          WildlifeGait.walking,
          WildlifeGait.resting,
          WildlifeGait.observing,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.uncommon,
        preferredSeason: SeasonWindow.winter,
        acousticCallProfile: 'crisp_tundra_yip',
        ecologicalFact:
            'Thick winter fur coats keep Arctic foxes cozy even when glacier winds drop far below zero.',
      ),
      secondaryColor: Color(0xFFB2EBF2),
      bellyColor: Color(0xFFFFFFFF),
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'emperor_penguin',
        name: 'Percy the Emperor Penguin',
        scientificName: 'Aptenodytes forsteri',
        lore: 'Noble deep-diver traversing frigid waters with hydrodynamic grace.',
        habitatBiomeId: 'aurora_glacier',
        unlockXp: 3700,
        accentColor: Color(0xFFFFD54F),
        defaultCapacityMl: 2600,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'Antarctic Coastal Pack Ice',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'emperor_penguin',
        taxonomicClass: TaxonomicClass.exoticBird,
        archetype: CreatureVectorArchetype.waterfowlSeabird,
        supportedGaits: [
          WildlifeGait.swimming,
          WildlifeGait.walking,
          WildlifeGait.resting,
          WildlifeGait.observing,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.rare,
        preferredSeason: SeasonWindow.winter,
        acousticCallProfile: 'penguin_trumpet',
        ecologicalFact:
            'Emperor penguins compress microscopic air bubbles in their feathers to rocket out of icy water.',
        conservationStatus: 'Near Threatened',
      ),
      secondaryColor: Color(0xFF1F2A38),
      bellyColor: Color(0xFFFFFFFF),
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'bottlenose_dolphin',
        name: 'Echo the Dolphin',
        scientificName: 'Tursiops truncatus',
        lore: 'Joyous marine acrobat communicating through crystal-clear acoustic wave rings.',
        habitatBiomeId: 'kelp_forest_lagoon',
        unlockXp: 4800,
        accentColor: Color(0xFF4FC3F7),
        defaultCapacityMl: 2700,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'Warm Pelagic Waters & Coral Lagoons',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'bottlenose_dolphin',
        taxonomicClass: TaxonomicClass.aquatic,
        archetype: CreatureVectorArchetype.aquaticAmphibian,
        supportedGaits: [
          WildlifeGait.swimming,
          WildlifeGait.observing,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.rare,
        acousticCallProfile: 'dolphin_sonar_whistle',
        ecologicalFact:
            'Dolphins absorb virtually all their water intake cleanly through metabolizing marine nutrients.',
      ),
      secondaryColor: Color(0xFF0288D1),
      bellyColor: Color(0xFFE1F5FE),
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'blue_ringed_octopus',
        name: 'Octavia the Octopus',
        scientificName: 'Hapalochlaena lunulata',
        lore: 'Enigmatic deep-reef guardian pulsing with neon blue rings when hydrated.',
        habitatBiomeId: 'bioluminescent_cenote',
        unlockXp: 6000,
        accentColor: Color(0xFF00E5FF),
        defaultCapacityMl: 2500,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'Indo-Pacific Tide Pools & Reefs',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'blue_ringed_octopus',
        taxonomicClass: TaxonomicClass.aquatic,
        archetype: CreatureVectorArchetype.aquaticAmphibian,
        supportedGaits: [
          WildlifeGait.swimming,
          WildlifeGait.resting,
          WildlifeGait.observing,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.mythic,
        acousticCallProfile: 'abyssal_pulse_chime',
        ecologicalFact:
            'Iridescent rings flash across its mantle in less than 150 milliseconds using specialized reflector cells.',
      ),
      secondaryColor: Color(0xFFFFCA28),
      bellyColor: Color(0xFFB2EBF2),
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'snow_leopard',
        name: 'Kira the Snow Leopard',
        scientificName: 'Panthera uncia',
        lore: 'The Ghost of the Mountains sipping glacial meltwater atop crystalline peaks.',
        habitatBiomeId: 'aurora_glacier',
        unlockXp: 7500,
        accentColor: Color(0xFFB0BEC5),
        defaultCapacityMl: 3000,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'Central Asian Rugged Glacial Crags',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'snow_leopard',
        taxonomicClass: TaxonomicClass.mammal,
        archetype: CreatureVectorArchetype.felineCarnivore,
        supportedGaits: [
          WildlifeGait.walking,
          WildlifeGait.resting,
          WildlifeGait.observing,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.mythic,
        preferredSeason: SeasonWindow.winter,
        acousticCallProfile: 'alpine_chuff',
        ecologicalFact:
            'A snow leopard’s dense rosette-patterned tail can span nearly the entire length of its body.',
        conservationStatus: 'Vulnerable',
      ),
      secondaryColor: Color(0xFF546E7A),
      bellyColor: Color(0xFFECEFF1),
    ),
  ];

  /// 26 Tier 1-2 expanded wildlife & exotic bird species (Total roster: 36 species).
  static const List<WildlifeSpeciesEntry> _expandedTier1And2Entries = [
    // --- 4 Editorial Reference Characters ---
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'grizzly_bear',
        name: 'Barnaby the Explorer Bear',
        scientificName: 'Ursus arctos horribilis',
        lore: 'Gentle woodland trailblazer sporting his signature teal adventurer cap.',
        habitatBiomeId: 'bamboo_misty_springs',
        unlockXp: 0,
        accentColor: Color(0xFF9C7258),
        defaultCapacityMl: 2800,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'Pacific Northwest Cedar Rivers',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'grizzly_bear',
        taxonomicClass: TaxonomicClass.mammal,
        archetype: CreatureVectorArchetype.arborealPandaBear,
        supportedGaits: [
          WildlifeGait.walking,
          WildlifeGait.resting,
          WildlifeGait.observing,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.starter,
        acousticCallProfile: 'friendly_bear_hum',
        ecologicalFact:
            'River-foraging bears stay cool by lounging in clear alpine currents between salmon runs.',
        signatureAccessory: 'teal_explorer_cap',
      ),
      secondaryColor: Color(0xFF0E7C6B),
      bellyColor: Color(0xFFC5A188),
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'hawksbill_sea_turtle',
        name: 'Coral the Sea Turtle',
        scientificName: 'Eretmochelys imbricata',
        lore: 'Graceful reef voyager gliding beneath sunlit lagoons with a crimson hexagonal shell.',
        habitatBiomeId: 'kelp_forest_lagoon',
        unlockXp: 450,
        accentColor: Color(0xFF4CD3A1),
        defaultCapacityMl: 2600,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'Indo-Pacific Tropical Coral Lagoons',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'hawksbill_sea_turtle',
        taxonomicClass: TaxonomicClass.reptile,
        archetype: CreatureVectorArchetype.aquaticAmphibian,
        supportedGaits: [
          WildlifeGait.swimming,
          WildlifeGait.resting,
          WildlifeGait.observing,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.common,
        preferredSeason: SeasonWindow.summer,
        acousticCallProfile: 'gentle_current_chime',
        ecologicalFact:
            'Hawksbill sea turtles help keep coral reefs thriving by pruning marine sponges.',
        conservationStatus: 'Critically Endangered',
        signatureAccessory: 'crimson_hexagon_shell',
      ),
      secondaryColor: Color(0xFFE53E24),
      bellyColor: Color(0xFFA7F3D0),
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'bengal_tiger',
        name: 'Raja the Bengal Tiger',
        scientificName: 'Panthera tigris tigris',
        lore: 'Poised river-forest sentinel peering back under a crisp cerulean cap.',
        habitatBiomeId: 'bamboo_misty_springs',
        unlockXp: 1600,
        accentColor: Color(0xFFE57428),
        defaultCapacityMl: 2900,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'Sundarbans Tidal Mangroves & Rivers',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'bengal_tiger',
        taxonomicClass: TaxonomicClass.mammal,
        archetype: CreatureVectorArchetype.felineCarnivore,
        supportedGaits: [
          WildlifeGait.walking,
          WildlifeGait.swimming,
          WildlifeGait.observing,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.rare,
        acousticCallProfile: 'warm_tiger_prusten',
        ecologicalFact:
            'Unlike most felines, Bengal tigers love swimming across wide mangrove rivers to cool down.',
        conservationStatus: 'Endangered',
        signatureAccessory: 'teal_cap',
      ),
      secondaryColor: Color(0xFF1A1A2E),
      bellyColor: Color(0xFFFFF8E7),
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'mallard_duck',
        name: 'Henri the Mallard Duck',
        scientificName: 'Anas platyrhynchos',
        lore: 'Charming pond connoisseur paddling calmly in a signature crimson French beret.',
        habitatBiomeId: 'thermal_yuzu_onsen',
        unlockXp: 300,
        accentColor: Color(0xFF155E4B),
        defaultCapacityMl: 2400,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'Temperate Lotus Ponds & Reed Marshes',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'mallard_duck',
        taxonomicClass: TaxonomicClass.exoticBird,
        archetype: CreatureVectorArchetype.waterfowlSeabird,
        supportedGaits: [
          WildlifeGait.swimming,
          WildlifeGait.flying,
          WildlifeGait.walking,
          WildlifeGait.resting,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.common,
        preferredSeason: SeasonWindow.spring,
        acousticCallProfile: 'soft_mallard_quack',
        ecologicalFact:
            'Waterproof feather oils keep mallards buoyant and dry even during hours of diving.',
        signatureAccessory: 'red_french_beret',
      ),
      secondaryColor: Color(0xFF153E7E),
      bellyColor: Color(0xFFF3EFE6),
      beakOrMuzzleColor: Color(0xFFF2C94C),
    ),

    // --- 11 Exotic Birds (Phase 3.2 Roadmap Spec) ---
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'scarlet_macaw',
        name: 'Rio the Scarlet Macaw',
        scientificName: 'Ara macao',
        lore: 'Radiant rainforest canopy flyer flashing scarlet, cobalt, and sunlit gold wings.',
        habitatBiomeId: 'andean_cloud_oasis',
        unlockXp: 650,
        accentColor: Color(0xFFE53935),
        defaultCapacityMl: 2500,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'Amazonian Emergent Canopy & Clay Licks',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'scarlet_macaw',
        taxonomicClass: TaxonomicClass.exoticBird,
        archetype: CreatureVectorArchetype.exoticPerchingBird,
        supportedGaits: [
          WildlifeGait.flying,
          WildlifeGait.observing,
          WildlifeGait.resting,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.uncommon,
        preferredSeason: SeasonWindow.summer,
        acousticCallProfile: 'macaw_canopy_call',
        ecologicalFact:
            'Scarlet macaws visit riverbanks daily for mineral-rich clay that aids their nutrition.',
        signatureAccessory: 'gold_wing_bar',
      ),
      secondaryColor: Color(0xFF1E88E5),
      bellyColor: Color(0xFFFFCA28),
      beakOrMuzzleColor: Color(0xFFFFF8E1),
      displayPattern: 'macaw_tricolor',
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'keel_billed_toucan',
        name: 'Tuki the Keel-Billed Toucan',
        scientificName: 'Ramphastos sulfuratus',
        lore: 'Cheerful tropical fruit-taster with a citrus-hued crescent bill.',
        habitatBiomeId: 'andean_cloud_oasis',
        unlockXp: 350,
        accentColor: Color(0xFFFFB300),
        defaultCapacityMl: 2450,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'Neotropical Rainforest Canopy',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'keel_billed_toucan',
        taxonomicClass: TaxonomicClass.exoticBird,
        archetype: CreatureVectorArchetype.exoticPerchingBird,
        supportedGaits: [
          WildlifeGait.flying,
          WildlifeGait.observing,
          WildlifeGait.resting,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.common,
        preferredSeason: SeasonWindow.spring,
        acousticCallProfile: 'toucan_croak_trill',
        ecologicalFact:
            'A toucan’s vibrant bill is honeycomb-hollow and radiates excess heat on humid afternoons.',
        conservationStatus: 'Near Threatened',
        signatureAccessory: 'rainbow_toucan_bill',
      ),
      secondaryColor: Color(0xFF1F2430),
      bellyColor: Color(0xFFFFEE58),
      beakOrMuzzleColor: Color(0xFF76FF03),
      displayPattern: 'toucan_bib',
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'greater_flamingo',
        name: 'Flora the Greater Flamingo',
        scientificName: 'Phoenicopterus roseus',
        lore: 'Poised coral-pink wader balancing gracefully beside mirrored thermal shallows.',
        habitatBiomeId: 'thermal_yuzu_onsen',
        unlockXp: 500,
        accentColor: Color(0xFFFF6F91),
        defaultCapacityMl: 2600,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'Brackish Lagoons & Mineral Salt Flats',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'greater_flamingo',
        taxonomicClass: TaxonomicClass.exoticBird,
        archetype: CreatureVectorArchetype.waterfowlSeabird,
        supportedGaits: [
          WildlifeGait.walking,
          WildlifeGait.flying,
          WildlifeGait.resting,
          WildlifeGait.observing,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.common,
        preferredSeason: SeasonWindow.summer,
        acousticCallProfile: 'flamingo_lagoon_honk',
        ecologicalFact:
            'Flamingos get their sunset coral plumage naturally from beta-carotene in lagoon algae.',
        signatureAccessory: 's_neck_crest',
      ),
      secondaryColor: Color(0xFFD81B60),
      bellyColor: Color(0xFFFFCDD2),
      beakOrMuzzleColor: Color(0xFFFF8A80),
      displayPattern: 'flamingo_grace',
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'snowy_owl',
        name: 'Hedda the Snowy Owl',
        scientificName: 'Bubo scandiacus',
        lore: 'Silent arctic navigator gliding effortlessly on moonlit tundra gusts.',
        habitatBiomeId: 'aurora_glacier',
        unlockXp: 1900,
        accentColor: Color(0xFFECEFF1),
        defaultCapacityMl: 2550,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'Arctic Circumpolar Tundra',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'snowy_owl',
        taxonomicClass: TaxonomicClass.exoticBird,
        archetype: CreatureVectorArchetype.exoticPerchingBird,
        supportedGaits: [
          WildlifeGait.flying,
          WildlifeGait.observing,
          WildlifeGait.resting,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.rare,
        preferredSeason: SeasonWindow.winter,
        acousticCallProfile: 'snowy_owl_hoot',
        ecologicalFact:
            'Serrated wing feathers allow snowy owls to fly nearly silently across icy plains.',
        conservationStatus: 'Vulnerable',
        signatureAccessory: 'owl_tufts',
      ),
      secondaryColor: Color(0xFF90A4AE),
      bellyColor: Color(0xFFFFFFFF),
      beakOrMuzzleColor: Color(0xFF37474F),
      displayPattern: 'owl_barred',
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'azure_kingfisher',
        name: 'Zuri the Azure Kingfisher',
        scientificName: 'Ceyx azureus',
        lore: 'Jewel-toned creek diver who flashes cobalt wings above clear sanctuary pools.',
        habitatBiomeId: 'bamboo_misty_springs',
        unlockXp: 250,
        accentColor: Color(0xFF1565C0),
        defaultCapacityMl: 2350,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'Clear Mountain Streams & Mangrove Creeks',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'azure_kingfisher',
        taxonomicClass: TaxonomicClass.exoticBird,
        archetype: CreatureVectorArchetype.exoticPerchingBird,
        supportedGaits: [
          WildlifeGait.flying,
          WildlifeGait.observing,
          WildlifeGait.resting,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.common,
        preferredSeason: SeasonWindow.spring,
        acousticCallProfile: 'kingfisher_pip_whistle',
        ecologicalFact:
            'Kingfishers wear transparent diving eyelids to spot tiny minnows beneath ripples.',
        signatureAccessory: 'dagger_bill',
      ),
      secondaryColor: Color(0xFF26C6DA),
      bellyColor: Color(0xFFFF8F00),
      beakOrMuzzleColor: Color(0xFF263238),
      displayPattern: 'kingfisher_crest',
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'indian_peacock',
        name: 'Mayur the Indian Peacock',
        scientificName: 'Pavo cristatus',
        lore: 'Regal emerald-and-sapphire plumage keeper celebrating monsoon freshness.',
        habitatBiomeId: 'bamboo_misty_springs',
        unlockXp: 2200,
        accentColor: Color(0xFF00ACC1),
        defaultCapacityMl: 2800,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'Tropical Monsoon Forests & Riverbanks',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'indian_peacock',
        taxonomicClass: TaxonomicClass.exoticBird,
        archetype: CreatureVectorArchetype.exoticPerchingBird,
        supportedGaits: [
          WildlifeGait.walking,
          WildlifeGait.observing,
          WildlifeGait.resting,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.rare,
        preferredSeason: SeasonWindow.spring,
        acousticCallProfile: 'peacock_fanfare',
        ecologicalFact:
            'Microscopic crystal lattices create a peacock feather’s emerald and sapphire iridescence.',
        signatureAccessory: 'royal_aigrette_crown',
      ),
      secondaryColor: Color(0xFF1B5E20),
      bellyColor: Color(0xFF0D47A1),
      beakOrMuzzleColor: Color(0xFFFFD54F),
      displayPattern: 'peacock_ocelli',
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'ruby_throated_hummingbird',
        name: 'Pip the Hummingbird',
        scientificName: 'Archilochus colubris',
        lore: 'Tiny hovering jewel beating wings effortlessly over misty nectar blossoms.',
        habitatBiomeId: 'andean_cloud_oasis',
        unlockXp: 850,
        accentColor: Color(0xFF2E7D32),
        defaultCapacityMl: 2200,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'Mountain Wildflower Meadows',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'ruby_throated_hummingbird',
        taxonomicClass: TaxonomicClass.exoticBird,
        archetype: CreatureVectorArchetype.exoticPerchingBird,
        supportedGaits: [
          WildlifeGait.flying,
          WildlifeGait.observing,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.uncommon,
        preferredSeason: SeasonWindow.summer,
        acousticCallProfile: 'hummingbird_wing_hum',
        ecologicalFact:
            'Hummingbirds are the only birds capable of sustained backward and upside-down hovering flight.',
        signatureAccessory: 'ruby_gorget',
      ),
      secondaryColor: Color(0xFFE91E63),
      bellyColor: Color(0xFFE8F5E9),
      beakOrMuzzleColor: Color(0xFF212121),
      displayPattern: 'hummingbird_gorget',
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'atlantic_puffin',
        name: 'Finn the Atlantic Puffin',
        scientificName: 'Fratercula arctica',
        lore: 'Sea-clown diver sporting crisp sea-tuxedo feathers and a bright orange striped bill.',
        habitatBiomeId: 'kelp_forest_lagoon',
        unlockXp: 1100,
        accentColor: Color(0xFFFF7043),
        defaultCapacityMl: 2450,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'North Atlantic Basalt Sea Cliffs',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'atlantic_puffin',
        taxonomicClass: TaxonomicClass.exoticBird,
        archetype: CreatureVectorArchetype.waterfowlSeabird,
        supportedGaits: [
          WildlifeGait.swimming,
          WildlifeGait.flying,
          WildlifeGait.walking,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.uncommon,
        preferredSeason: SeasonWindow.autumn,
        acousticCallProfile: 'puffin_sea_purr',
        ecologicalFact:
            'Atlantic puffins dive up to 60 meters deep using their wings like underwater paddles.',
        conservationStatus: 'Vulnerable',
        signatureAccessory: 'striped_puffin_bill',
      ),
      secondaryColor: Color(0xFF212832),
      bellyColor: Color(0xFFFAFAFA),
      beakOrMuzzleColor: Color(0xFFFF6D00),
      displayPattern: 'puffin_tuxedo',
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'grey_crowned_crane',
        name: 'Kibo the Crowned Crane',
        scientificName: 'Balearica regulorum',
        lore: 'Graceful savanna dancer crowned with a radiant golden sunburst plume.',
        habitatBiomeId: 'thermal_yuzu_onsen',
        unlockXp: 2400,
        accentColor: Color(0xFFFFCA28),
        defaultCapacityMl: 2700,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'East African Highland Marshes',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'grey_crowned_crane',
        taxonomicClass: TaxonomicClass.exoticBird,
        archetype: CreatureVectorArchetype.waterfowlSeabird,
        supportedGaits: [
          WildlifeGait.walking,
          WildlifeGait.flying,
          WildlifeGait.observing,
          WildlifeGait.resting,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.rare,
        preferredSeason: SeasonWindow.autumn,
        acousticCallProfile: 'crane_wetland_bugle',
        ecologicalFact:
            'Crowned cranes are among the very few cranes able to perch securely in treetops overnight.',
        conservationStatus: 'Endangered',
        signatureAccessory: 'golden_sunburst_crown',
      ),
      secondaryColor: Color(0xFF607D8B),
      bellyColor: Color(0xFFF5F5F5),
      beakOrMuzzleColor: Color(0xFF37474F),
      displayPattern: 'crane_crest',
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'kakapo_owl_parrot',
        name: 'Kiri the Kakapo',
        scientificName: 'Strigops habroptilus',
        lore: 'Moss-green nocturnal forest parrot radiating gentle island resilience.',
        habitatBiomeId: 'bamboo_misty_springs',
        unlockXp: 3200,
        accentColor: Color(0xFF7CB342),
        defaultCapacityMl: 2600,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'Southern Island Temperate Fern Sanctuaries',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'kakapo_owl_parrot',
        taxonomicClass: TaxonomicClass.exoticBird,
        archetype: CreatureVectorArchetype.exoticPerchingBird,
        supportedGaits: [
          WildlifeGait.walking,
          WildlifeGait.resting,
          WildlifeGait.observing,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.mythic,
        acousticCallProfile: 'kakapo_deep_boom',
        ecologicalFact:
            'Every wild kakapo is lovingly tracked and named on predator-free sanctuary islands.',
        conservationStatus: 'Critically Endangered',
        signatureAccessory: 'owl_face_disc',
      ),
      secondaryColor: Color(0xFF33691E),
      bellyColor: Color(0xFFC5E1A5),
      beakOrMuzzleColor: Color(0xFFE6EE9C),
      displayPattern: 'moss_mottled',
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'resplendent_quetzal',
        name: 'Quetzal the Emerald Bird',
        scientificName: 'Pharomachrus mocinno',
        lore: 'Cloud-forest spirit shimmering with emerald crests and streaming tail ribbons.',
        habitatBiomeId: 'andean_cloud_oasis',
        unlockXp: 3500,
        accentColor: Color(0xFF00C853),
        defaultCapacityMl: 2650,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'Mesoamerican Montane Cloud Forests',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'resplendent_quetzal',
        taxonomicClass: TaxonomicClass.exoticBird,
        archetype: CreatureVectorArchetype.exoticPerchingBird,
        supportedGaits: [
          WildlifeGait.flying,
          WildlifeGait.observing,
          WildlifeGait.resting,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.mythic,
        preferredSeason: SeasonWindow.spring,
        acousticCallProfile: 'quetzal_cloud_flute',
        ecologicalFact:
            'Resplendent quetzals thrive in damp cloud-forest canopies draped in mosses and bromeliads.',
        conservationStatus: 'Near Threatened',
        signatureAccessory: 'emerald_plume_crest',
      ),
      secondaryColor: Color(0xFFD50000),
      bellyColor: Color(0xFF00BFA5),
      beakOrMuzzleColor: Color(0xFFFFD600),
      displayPattern: 'quetzal_crest',
    ),

    // --- 11 Diverse Tier 1-2 Land & Marine Wildlife ---
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'koala',
        name: 'Koa the Koala',
        scientificName: 'Phascolarctos cinereus',
        lore: 'Sleepy eucalyptus-treetop marsupial getting nearly all moisture from fresh leaves.',
        habitatBiomeId: 'bamboo_misty_springs',
        unlockXp: 400,
        accentColor: Color(0xFF90A4AE),
        defaultCapacityMl: 2300,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'Eastern Australian Eucalyptus Woodlands',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'koala',
        taxonomicClass: TaxonomicClass.mammal,
        archetype: CreatureVectorArchetype.arborealPandaBear,
        supportedGaits: [
          WildlifeGait.resting,
          WildlifeGait.observing,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.common,
        acousticCallProfile: 'koala_soft_bellow',
        ecologicalFact:
            'Koala comes from a Dharug word meaning “no drink” because leaves hydrate them all day.',
        conservationStatus: 'Vulnerable',
      ),
      secondaryColor: Color(0xFF455A64),
      bellyColor: Color(0xFFECEFF1),
      beakOrMuzzleColor: Color(0xFF263238),
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'giant_panda',
        name: 'Bao the Giant Panda',
        scientificName: 'Ailuropoda melanoleuca',
        lore: 'Gentle bamboo-grove guardian munching crisp stalks beside misty brooks.',
        habitatBiomeId: 'bamboo_misty_springs',
        unlockXp: 900,
        accentColor: Color(0xFFE0E0E0),
        defaultCapacityMl: 2700,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'Sichuan Highland Bamboo Forests',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'giant_panda',
        taxonomicClass: TaxonomicClass.mammal,
        archetype: CreatureVectorArchetype.arborealPandaBear,
        supportedGaits: [
          WildlifeGait.walking,
          WildlifeGait.resting,
          WildlifeGait.observing,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.uncommon,
        acousticCallProfile: 'panda_bleat',
        ecologicalFact:
            'Giant pandas drink fresh alpine spring water multiple times daily alongside juicy shoots.',
        conservationStatus: 'Vulnerable',
      ),
      secondaryColor: Color(0xFF1E1E24),
      bellyColor: Color(0xFFFFFFFF),
      beakOrMuzzleColor: Color(0xFF1E1E24),
      displayPattern: 'panda_patches',
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'fennec_fox',
        name: 'Pippin the Fennec Fox',
        scientificName: 'Vulpes zerda',
        lore: 'Alert desert-oasis listener with oversized acoustic ears and warm sandy fur.',
        habitatBiomeId: 'andean_cloud_oasis',
        unlockXp: 550,
        accentColor: Color(0xFFFFCC80),
        defaultCapacityMl: 2350,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'North African Desert Springs',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'fennec_fox',
        taxonomicClass: TaxonomicClass.mammal,
        archetype: CreatureVectorArchetype.felineCarnivore,
        supportedGaits: [
          WildlifeGait.walking,
          WildlifeGait.observing,
          WildlifeGait.resting,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.common,
        preferredSeason: SeasonWindow.summer,
        acousticCallProfile: 'fennec_chirp',
        ecologicalFact:
            'Huge 15cm ears radiate heat away cleanly while catching the softest desert breeze.',
      ),
      secondaryColor: Color(0xFFE65100),
      bellyColor: Color(0xFFFFF8E1),
      beakOrMuzzleColor: Color(0xFF3E2723),
      displayPattern: 'oversized_ears',
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'platypus',
        name: 'Puddle the Platypus',
        scientificName: 'Ornithorhynchus anatinus',
        lore: 'Whimsical bill-diving creek explorer sensing ripples with eyes closed underwater.',
        habitatBiomeId: 'thermal_yuzu_onsen',
        unlockXp: 1000,
        accentColor: Color(0xFF8D6E63),
        defaultCapacityMl: 2500,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'Tasmanian & Eastern Australian Freshwater Creeks',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'platypus',
        taxonomicClass: TaxonomicClass.mammal,
        archetype: CreatureVectorArchetype.aquaticAmphibian,
        supportedGaits: [
          WildlifeGait.swimming,
          WildlifeGait.walking,
          WildlifeGait.resting,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.uncommon,
        acousticCallProfile: 'platypus_brook_growl',
        ecologicalFact:
            'A platypus fur coat glows subtly teal-green under ultraviolet moonlight.',
        conservationStatus: 'Near Threatened',
      ),
      secondaryColor: Color(0xFF455A64),
      bellyColor: Color(0xFFD7CCC8),
      beakOrMuzzleColor: Color(0xFF546E7A),
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'harp_seal',
        name: 'Nori the Harp Seal Pup',
        scientificName: 'Pagophilus groenlandicus',
        lore: 'Snowball-fluffy ice pup gliding serenely between glistening fjord floes.',
        habitatBiomeId: 'aurora_glacier',
        unlockXp: 600,
        accentColor: Color(0xFFE1F5FE),
        defaultCapacityMl: 2500,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'North Atlantic & Arctic Pack Ice',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'harp_seal',
        taxonomicClass: TaxonomicClass.mammal,
        archetype: CreatureVectorArchetype.aquaticAmphibian,
        supportedGaits: [
          WildlifeGait.swimming,
          WildlifeGait.resting,
          WildlifeGait.observing,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.common,
        preferredSeason: SeasonWindow.winter,
        acousticCallProfile: 'seal_pup_trill',
        ecologicalFact:
            'Fluffy lanugo fur traps sunlight right against the pup’s skin for warmth on pack ice.',
      ),
      secondaryColor: Color(0xFF90CAF9),
      bellyColor: Color(0xFFFFFFFF),
      beakOrMuzzleColor: Color(0xFF1A1A2E),
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'green_iguana',
        name: 'Iggy the Green Iguana',
        scientificName: 'Iguana iguana',
        lore: 'Sun-warmed river-branch climber swimming swiftly across misty lagoons.',
        habitatBiomeId: 'bioluminescent_cenote',
        unlockXp: 950,
        accentColor: Color(0xFF4CAF50),
        defaultCapacityMl: 2500,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'Central American Rainforest Rivers',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'green_iguana',
        taxonomicClass: TaxonomicClass.reptile,
        archetype: CreatureVectorArchetype.aquaticAmphibian,
        supportedGaits: [
          WildlifeGait.swimming,
          WildlifeGait.resting,
          WildlifeGait.observing,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.uncommon,
        preferredSeason: SeasonWindow.summer,
        acousticCallProfile: 'iguana_leaf_rustle',
        ecologicalFact:
            'Green iguanas can hold their breath underwater for up to 30 minutes beside river roots.',
      ),
      secondaryColor: Color(0xFF00897B),
      bellyColor: Color(0xFFA5D6A7),
      beakOrMuzzleColor: Color(0xFF2E7D32),
      displayPattern: 'dorsal_spines',
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'red_kangaroo',
        name: 'Roo the Red Kangaroo',
        scientificName: 'Osphranter rufus',
        lore: 'Bounding outback wanderer conserving water across shimmering sunset plains.',
        habitatBiomeId: 'andean_cloud_oasis',
        unlockXp: 1200,
        accentColor: Color(0xFFD84315),
        defaultCapacityMl: 2800,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'Australian Arid Grasslands & Billabongs',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'red_kangaroo',
        taxonomicClass: TaxonomicClass.mammal,
        archetype: CreatureVectorArchetype.arborealPandaBear,
        supportedGaits: [
          WildlifeGait.walking,
          WildlifeGait.observing,
          WildlifeGait.resting,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.uncommon,
        preferredSeason: SeasonWindow.autumn,
        acousticCallProfile: 'kangaroo_soft_cluck',
        ecologicalFact:
            'Elastic tendon springs in kangaroo legs recycle 70% of each bound into effortless stride.',
      ),
      secondaryColor: Color(0xFFBF360C),
      bellyColor: Color(0xFFFFE0B2),
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'manatee',
        name: 'Momo the Manatee',
        scientificName: 'Trichechus manatus',
        lore: 'Gentle spring-water sea cow drifting peacefully through seagrass sunbeams.',
        habitatBiomeId: 'kelp_forest_lagoon',
        unlockXp: 1400,
        accentColor: Color(0xFF78909C),
        defaultCapacityMl: 2900,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'Warm Crystal Springs & Coastal Estuaries',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'manatee',
        taxonomicClass: TaxonomicClass.aquatic,
        archetype: CreatureVectorArchetype.aquaticAmphibian,
        supportedGaits: [
          WildlifeGait.swimming,
          WildlifeGait.resting,
          WildlifeGait.observing,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.uncommon,
        acousticCallProfile: 'manatee_squeak_chirp',
        ecologicalFact:
            'Manatees gather every winter in crystal-clear warm freshwater springs to sip and stay cozy.',
        conservationStatus: 'Vulnerable',
      ),
      secondaryColor: Color(0xFF455A64),
      bellyColor: Color(0xFFCFD8DC),
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'golden_lion_tamarin',
        name: 'Sol the Golden Lion Tamarin',
        scientificName: 'Leontopithecus rosalia',
        lore: 'Radiant mane-crowned monkey leaping through sunlit Atlantic rainforest canopies.',
        habitatBiomeId: 'bioluminescent_cenote',
        unlockXp: 1800,
        accentColor: Color(0xFFFFA726),
        defaultCapacityMl: 2500,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'Brazilian Atlantic Coastal Rainforests',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'golden_lion_tamarin',
        taxonomicClass: TaxonomicClass.mammal,
        archetype: CreatureVectorArchetype.arborealPandaBear,
        supportedGaits: [
          WildlifeGait.walking,
          WildlifeGait.observing,
          WildlifeGait.resting,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.rare,
        acousticCallProfile: 'tamarin_trill_whistle',
        ecologicalFact:
            'Tamarins quench thirst from rain pools collected naturally inside tree bromeliads.',
        conservationStatus: 'Endangered',
      ),
      secondaryColor: Color(0xFFFF7043),
      bellyColor: Color(0xFFFFECB3),
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'reticulated_giraffe',
        name: 'Zara the Reticulated Giraffe',
        scientificName: 'Giraffa camelopardalis',
        lore: 'Sky-high acacia guardian whose mosaic coat shimmers at golden-hour watering holes.',
        habitatBiomeId: 'andean_cloud_oasis',
        unlockXp: 2100,
        accentColor: Color(0xFFE65100),
        defaultCapacityMl: 3000,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'East African Savanna Acacia Oases',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'reticulated_giraffe',
        taxonomicClass: TaxonomicClass.mammal,
        archetype: CreatureVectorArchetype.ungulateCamelid,
        supportedGaits: [
          WildlifeGait.walking,
          WildlifeGait.observing,
          WildlifeGait.resting,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.rare,
        acousticCallProfile: 'giraffe_night_hum',
        ecologicalFact:
            'Every giraffe’s reticulated chestnut coat pattern is as unique as a human fingerprint.',
        conservationStatus: 'Endangered',
      ),
      secondaryColor: Color(0xFF8D3A13),
      bellyColor: Color(0xFFFFF3E0),
    ),
    WildlifeSpeciesEntry(
      animal: ExoticAnimal(
        id: 'arctic_narwhal',
        name: 'Finneas the Arctic Narwhal',
        scientificName: 'Monodon monoceros',
        lore: 'Unicorn of the glacial sea gliding beneath northern lights with an ivory spiral horn.',
        habitatBiomeId: 'aurora_glacier',
        unlockXp: 3000,
        accentColor: Color(0xFF80DEEA),
        defaultCapacityMl: 2900,
        evolutionStages: AnimalEvolutionStage.defaultStages,
        nativeHabitat: 'High Arctic Glacial Fjords',
      ),
      traits: WildlifeTraitSpec(
        speciesId: 'arctic_narwhal',
        taxonomicClass: TaxonomicClass.aquatic,
        archetype: CreatureVectorArchetype.aquaticAmphibian,
        supportedGaits: [
          WildlifeGait.swimming,
          WildlifeGait.observing,
          WildlifeGait.reacting,
        ],
        rarity: SpeciesRarity.mythic,
        preferredSeason: SeasonWindow.winter,
        acousticCallProfile: 'narwhal_fjord_echo',
        ecologicalFact:
            'A narwhal’s spiral tusk contains millions of sensory nerve endings reading ocean salinity.',
        conservationStatus: 'Near Threatened',
      ),
      secondaryColor: Color(0xFF26A69A),
      bellyColor: Color(0xFFE0F7FA),
    ),
  ];

  /// Complete Tier 1-2 static catalog (`36` species: `10` core + `4` storybook reference + `11` exotic birds + `11` wildlife).
  static final List<WildlifeSpeciesEntry> tier1And2Species = List.unmodifiable([
    ..._coreEntries,
    ..._expandedTier1And2Entries,
  ]);

  /// Complete Tier 1-3 v3.0 static catalog (`56` species: `36` Tier 1-2 + `20` Tier 3 birds & wildlife).
  static final List<WildlifeSpeciesEntry> allV3Species = List.unmodifiable([
    ...tier1And2Species,
    ...WildlifeCatalogTier3V3.entries,
  ]);

  /// Convenience list of all [ExoticAnimal] cards in the complete 56-species v3.0 catalog.
  static final List<ExoticAnimal> allAnimals = List.unmodifiable(
    allV3Species.map((e) => e.animal),
  );

  /// All exotic bird species (`23` birds across Tier 1-3).
  static final List<WildlifeSpeciesEntry> exoticBirds = List.unmodifiable(
    allV3Species.where((e) => e.traits.isBird),
  );

  /// Finds any v3.0 species entry by [id], or `null` if not found.
  static WildlifeSpeciesEntry? tryFindEntry(String id) {
    for (final entry in allV3Species) {
      if (entry.id == id) return entry;
    }
    return null;
  }

  /// Resolves an [ExoticAnimal] across the 56-species catalog (with `red_panda` fallback).
  static ExoticAnimal findAnimalById(String id) {
    final entry = tryFindEntry(id);
    if (entry != null) return entry.animal;
    return ExoticAnimal.findById(id);
  }

  /// Resolves [WildlifeTraitSpec] for any species id, synthesizing a safe default if dynamically added.
  static WildlifeTraitSpec findTraitSpec(String id) {
    return tryFindEntry(id)?.traits ??
        WildlifeTraitSpec(
          speciesId: id,
          taxonomicClass: TaxonomicClass.mammal,
          archetype: CreatureVectorArchetype.arborealPandaBear,
          supportedGaits: const [
            WildlifeGait.walking,
            WildlifeGait.observing,
            WildlifeGait.resting,
            WildlifeGait.reacting,
          ],
          rarity: SpeciesRarity.common,
          acousticCallProfile: 'soft_chirp',
          ecologicalFact: 'Sanctuary guardian thriving on balanced daily hydration.',
        );
  }

  /// Filters species by taxonomic class (when [taxonomicClass] is null, returns all 56).
  static List<WildlifeSpeciesEntry> filterByTaxonomy([TaxonomicClass? taxonomicClass]) {
    if (taxonomicClass == null) return allV3Species;
    return allV3Species
        .where((entry) => entry.taxonomicClass == taxonomicClass)
        .toList(growable: false);
  }
}

/// Composed v3.0 Riverpod catalog merging all 56 static species + dynamic ContentPlugins.
final wildlifeCatalogProvider = Provider<List<WildlifeSpeciesEntry>>((ref) {
  final registry = ref.watch(contentPluginRegistryProvider);
  final result = List<WildlifeSpeciesEntry>.from(WildlifeCatalogV3.allV3Species);
  final seen = result.map((e) => e.id).toSet();

  for (final pluginCompanion in registry.allCompanions) {
    if (seen.add(pluginCompanion.id)) {
      result.add(
        WildlifeSpeciesEntry(
          animal: pluginCompanion,
          traits: WildlifeCatalogV3.findTraitSpec(pluginCompanion.id),
          secondaryColor: pluginCompanion.accentColor.withValues(alpha: 0.72),
          bellyColor: const Color(0xFFFFF8E7),
        ),
      );
    }
  }
  return List.unmodifiable(result);
});
