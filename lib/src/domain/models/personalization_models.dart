import 'package:flutter/material.dart';

/// Circadian & manual biome atmosphere harmony palettes.
enum BiomeHarmonyPreset {
  adaptiveAuto(
    label: 'Adaptive Circadian',
    subtitle: 'Shifts smoothly across Dawn, Daylight, and Starlight hours',
    iconEmoji: '🕰️',
  ),
  daylightMist(
    label: 'Daylight Mist',
    subtitle: 'Crisp sunlit mineral blues and sparkling canopy highlights',
    iconEmoji: '☀️',
  ),
  goldenDawn(
    label: 'Golden Dawn',
    subtitle: 'Warm amber horizon glow balanced with highland springs',
    iconEmoji: '🌅',
  ),
  starlightNight(
    label: 'Starlight Night',
    subtitle: 'Deep bioluminescent indigo gentle on evening eyes',
    iconEmoji: '🌙',
  );

  final String label;
  final String subtitle;
  final String iconEmoji;

  const BiomeHarmonyPreset({
    required this.label,
    required this.subtitle,
    required this.iconEmoji,
  });

  /// Resolves the active effective harmony preset for a local clock hour `0..23`.
  BiomeHarmonyPreset resolveEffectivePreset({DateTime? clock}) {
    if (this != BiomeHarmonyPreset.adaptiveAuto) return this;
    final hour = (clock ?? DateTime.now()).hour;
    if (hour >= 5 && hour < 10) return BiomeHarmonyPreset.goldenDawn;
    if (hour >= 10 && hour < 18) return BiomeHarmonyPreset.daylightMist;
    return BiomeHarmonyPreset.starlightNight;
  }

  /// High-contrast surface & backdrop colors aligned to the effective harmony.
  List<Color> resolveBackdropColors({DateTime? clock}) {
    switch (resolveEffectivePreset(clock: clock)) {
      case BiomeHarmonyPreset.daylightMist:
        return const [Color(0xFF0A2444), Color(0xFF0F3B5F), Color(0xFF071A30)];
      case BiomeHarmonyPreset.goldenDawn:
        return const [Color(0xFF1F1D3A), Color(0xFF2D2A4A), Color(0xFF0E1832)];
      case BiomeHarmonyPreset.starlightNight:
      case BiomeHarmonyPreset.adaptiveAuto:
        return const [Color(0xFF060E1F), Color(0xFF0A1931), Color(0xFF030814)];
    }
  }

  Color resolveAccentColor({DateTime? clock}) {
    switch (resolveEffectivePreset(clock: clock)) {
      case BiomeHarmonyPreset.daylightMist:
        return const Color(0xFF00E5FF);
      case BiomeHarmonyPreset.goldenDawn:
        return const Color(0xFFFFB703);
      case BiomeHarmonyPreset.starlightNight:
      case BiomeHarmonyPreset.adaptiveAuto:
        return const Color(0xFF4DD0E1);
    }
  }
}

/// Unlockable headwear, scarves, and charms rendered directly on Sanctuary companions.
class CompanionAccessoryItem {
  final String id;
  final String title;
  final String description;
  final int unlockXp;
  final String iconEmoji;
  final String categoryLabel;

  const CompanionAccessoryItem({
    required this.id,
    required this.title,
    required this.description,
    required this.unlockXp,
    required this.iconEmoji,
    required this.categoryLabel,
  });

  bool isUnlockedForXp(int userXp, {Set<String> bonusUnlockedIds = const {}}) {
    return userXp >= unlockXp || bonusUnlockedIds.contains(id);
  }

  static const List<CompanionAccessoryItem> catalog = [
    CompanionAccessoryItem(
      id: 'striped_scarf',
      title: 'Highland Striped Scarf',
      description: 'Cozy misty-morning knit scarf wrapped neatly in cream & teal.',
      unlockXp: 100,
      iconEmoji: '🧣',
      categoryLabel: 'Scarf',
    ),
    CompanionAccessoryItem(
      id: 'explorer_cap',
      title: 'Canopy Explorer Cap',
      description: 'Teal field visor worn across mountain stream expeditions.',
      unlockXp: 250,
      iconEmoji: '🧢',
      categoryLabel: 'Cap',
    ),
    CompanionAccessoryItem(
      id: 'crimson_beret',
      title: 'Crimson Sanctuary Beret',
      description: 'Velvet studio cap for artistic wildlife watchers.',
      unlockXp: 450,
      iconEmoji: '🎨',
      categoryLabel: 'Cap',
    ),
    CompanionAccessoryItem(
      id: 'bamboo_hat',
      title: 'Woven Bamboo Conical Hat',
      description: 'Sun-shielding woven reed hat from Misty Bamboo Springs.',
      unlockXp: 700,
      iconEmoji: '👒',
      categoryLabel: 'Cap',
    ),
    CompanionAccessoryItem(
      id: 'flower_lei',
      title: 'Lotus Bloom Garland',
      description: 'Botanical pink & orchid blossom collar celebrating seasonal blooms.',
      unlockXp: 900,
      iconEmoji: '🌺',
      categoryLabel: 'Scarf',
    ),
    CompanionAccessoryItem(
      id: 'white_mustache',
      title: 'Elder Sage Mustache',
      description: 'Distinguished snowy whiskers for wise pond mentors.',
      unlockXp: 1150,
      iconEmoji: '🥸',
      categoryLabel: 'Charm',
    ),
    CompanionAccessoryItem(
      id: 'golden_crown',
      title: 'Solar Sanctuary Crown',
      description: 'Hammered gold crown earned by dedicated hydration guardians.',
      unlockXp: 1400,
      iconEmoji: '👑',
      categoryLabel: 'Crown',
    ),
    CompanionAccessoryItem(
      id: 'tiny_monocle',
      title: 'Hydro-Crystal Monocle',
      description: 'Optical brass prism inspecting stratified density ripples.',
      unlockXp: 1600,
      iconEmoji: '🧐',
      categoryLabel: 'Charm',
    ),
  ];

  static CompanionAccessoryItem? tryFindById(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final item in catalog) {
      if (item.id == id) return item;
    }
    return null;
  }
}

/// Curated accessibility & comfort sensory presets.
enum SensoryProfilePreset {
  balanced('Standard Balanced', 'Crisp haptics, chime cues & fluid motion'),
  calmSanctuary('Calm Sanctuary', 'Silent cues, softened motion & zero haptic buzz'),
  focusHighContrast('Focus Contrast', 'WCAG AAA contrast boost + clear tap haptics');

  final String label;
  final String description;

  const SensoryProfilePreset(this.label, this.description);
}

/// Persisted sensory configuration controlling audio, haptics, reduced motion & contrast.
class SensoryProfileConfig {
  final SensoryProfilePreset preset;
  final bool hapticsEnabled;
  final bool soundEffectsEnabled;
  final bool forceReducedMotion;
  final bool highContrastBoost;

  const SensoryProfileConfig({
    this.preset = SensoryProfilePreset.balanced,
    this.hapticsEnabled = true,
    this.soundEffectsEnabled = true,
    this.forceReducedMotion = false,
    this.highContrastBoost = false,
  });

  factory SensoryProfileConfig.fromPreset(SensoryProfilePreset preset) {
    switch (preset) {
      case SensoryProfilePreset.balanced:
        return const SensoryProfileConfig(
          preset: SensoryProfilePreset.balanced,
          hapticsEnabled: true,
          soundEffectsEnabled: true,
          forceReducedMotion: false,
          highContrastBoost: false,
        );
      case SensoryProfilePreset.calmSanctuary:
        return const SensoryProfileConfig(
          preset: SensoryProfilePreset.calmSanctuary,
          hapticsEnabled: false,
          soundEffectsEnabled: false,
          forceReducedMotion: true,
          highContrastBoost: false,
        );
      case SensoryProfilePreset.focusHighContrast:
        return const SensoryProfileConfig(
          preset: SensoryProfilePreset.focusHighContrast,
          hapticsEnabled: true,
          soundEffectsEnabled: false,
          forceReducedMotion: true,
          highContrastBoost: true,
        );
    }
  }

  SensoryProfileConfig copyWith({
    SensoryProfilePreset? preset,
    bool? hapticsEnabled,
    bool? soundEffectsEnabled,
    bool? forceReducedMotion,
    bool? highContrastBoost,
  }) {
    return SensoryProfileConfig(
      preset: preset ?? this.preset,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      soundEffectsEnabled: soundEffectsEnabled ?? this.soundEffectsEnabled,
      forceReducedMotion: forceReducedMotion ?? this.forceReducedMotion,
      highContrastBoost: highContrastBoost ?? this.highContrastBoost,
    );
  }

  Map<String, dynamic> toMap() => {
        'preset': preset.name,
        'hapticsEnabled': hapticsEnabled,
        'soundEffectsEnabled': soundEffectsEnabled,
        'forceReducedMotion': forceReducedMotion,
        'highContrastBoost': highContrastBoost,
      };

  factory SensoryProfileConfig.fromMap(Map<String, dynamic> map) {
    final preset = SensoryProfilePreset.values.firstWhere(
      (p) => p.name == map['preset'],
      orElse: () => SensoryProfilePreset.balanced,
    );
    return SensoryProfileConfig(
      preset: preset,
      hapticsEnabled: map['hapticsEnabled'] as bool? ?? true,
      soundEffectsEnabled: map['soundEffectsEnabled'] as bool? ?? true,
      forceReducedMotion: map['forceReducedMotion'] as bool? ?? false,
      highContrastBoost: map['highContrastBoost'] as bool? ?? false,
    );
  }
}
