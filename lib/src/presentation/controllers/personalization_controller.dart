import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/accessibility_announcement_service.dart';
import '../../core/services/audio_haptics_service.dart';
import '../../core/theme/theme_mode_notifier.dart';
import '../../domain/models/personalization_models.dart';
import 'animal_habitat_controller.dart';

/// Immutable state managing persisted biome harmonies, companion wardrobe
/// accessories, and custom sensory profiles.
class PersonalizationState {
  final BiomeHarmonyPreset harmonyPreset;
  final String? equippedAccessoryId;
  final Set<String> bonusUnlockedAccessoryIds;
  final SensoryProfileConfig sensory;

  const PersonalizationState({
    this.harmonyPreset = BiomeHarmonyPreset.adaptiveAuto,
    this.equippedAccessoryId,
    this.bonusUnlockedAccessoryIds = const {},
    this.sensory = const SensoryProfileConfig(),
  });

  PersonalizationState copyWith({
    BiomeHarmonyPreset? harmonyPreset,
    String? equippedAccessoryId,
    bool clearAccessory = false,
    Set<String>? bonusUnlockedAccessoryIds,
    SensoryProfileConfig? sensory,
  }) {
    return PersonalizationState(
      harmonyPreset: harmonyPreset ?? this.harmonyPreset,
      equippedAccessoryId:
          clearAccessory ? null : (equippedAccessoryId ?? this.equippedAccessoryId),
      bonusUnlockedAccessoryIds:
          bonusUnlockedAccessoryIds ?? this.bonusUnlockedAccessoryIds,
      sensory: sensory ?? this.sensory,
    );
  }
}

/// Manages persisted Biome Harmonies, Unlockable Companion Wardrobe Caps/Scarves,
/// and Sensory Accessibility Profiles synchronized with AudioHaptics & ThemeMode.
class PersonalizationNotifier extends Notifier<PersonalizationState> {
  static const String _prefsKey = 'aquawild_personalization_v1';
  bool _hasUserMutation = false;

  @override
  PersonalizationState build() {
    Future.microtask(() => loadPreferences());
    return const PersonalizationState();
  }

  /// Loads persisted personalization config safely without clobbering user edits.
  Future<void> loadPreferences() async {
    if (_hasUserMutation) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted || _hasUserMutation) return;

      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty) return;

      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final harmony = BiomeHarmonyPreset.values.firstWhere(
        (h) => h.name == decoded['harmonyPreset'],
        orElse: () => BiomeHarmonyPreset.adaptiveAuto,
      );
      final accessoryId = decoded['equippedAccessoryId'] as String?;
      final unlockedIds = (decoded['bonusUnlockedAccessoryIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toSet() ??
          const <String>{};
      final sensoryMap = decoded['sensory'];
      final sensory = sensoryMap is Map<String, dynamic>
          ? SensoryProfileConfig.fromMap(sensoryMap)
          : const SensoryProfileConfig();

      state = PersonalizationState(
        harmonyPreset: harmony,
        equippedAccessoryId: accessoryId,
        bonusUnlockedAccessoryIds: unlockedIds,
        sensory: sensory,
      );
      _applySensorySideEffects(sensory);
    } catch (_) {}
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefsKey,
        jsonEncode({
          'harmonyPreset': state.harmonyPreset.name,
          'equippedAccessoryId': state.equippedAccessoryId,
          'bonusUnlockedAccessoryIds':
              state.bonusUnlockedAccessoryIds.toList(),
          'sensory': state.sensory.toMap(),
        }),
      );
    } catch (_) {}
  }

  void _applySensorySideEffects(SensoryProfileConfig config) {
    AudioHapticsService.hapticsEnabled = config.hapticsEnabled;
    AudioHapticsService.soundEffectsEnabled = config.soundEffectsEnabled;
    if (config.highContrastBoost) {
      ref.read(themeModeProvider.notifier).setTheme(AppThemeMode.highContrast);
    }
  }

  /// Sets and persists the circadian or manual biome harmony preset.
  Future<void> setHarmonyPreset(BiomeHarmonyPreset preset) async {
    _hasUserMutation = true;
    state = state.copyWith(harmonyPreset: preset);
    await _persist();
    AccessibilityAnnouncementService.announce(
      'Biome harmony switched to ${preset.label}.',
    );
  }

  /// Grants unlock entitlement for an accessory (e.g., pack purchase or reward).
  Future<void> unlockAccessory(String accessoryId) async {
    _hasUserMutation = true;
    final updated = Set<String>.from(state.bonusUnlockedAccessoryIds)
      ..add(accessoryId);
    state = state.copyWith(bonusUnlockedAccessoryIds: updated);
    await _persist();
  }

  /// Equips an unlocked cap, scarf, or charm onto the active companion (or clears with `null`).
  Future<bool> equipAccessory(String? accessoryId) async {
    _hasUserMutation = true;
    if (accessoryId == null || accessoryId.isEmpty) {
      state = state.copyWith(clearAccessory: true);
      await _persist();
      AccessibilityAnnouncementService.announce('Removed companion accessory.');
      return true;
    }

    final item = CompanionAccessoryItem.tryFindById(accessoryId);
    if (item == null) return false;

    final userXp = ref.read(animalHabitatProvider).userXp;
    if (!item.isUnlockedForXp(
      userXp,
      bonusUnlockedIds: state.bonusUnlockedAccessoryIds,
    )) {
      return false;
    }

    state = state.copyWith(equippedAccessoryId: item.id);
    await _persist();
    AccessibilityAnnouncementService.announce('Equipped ${item.title}.');
    return true;
  }

  /// Applies a curated sensory profile preset and persists immediately.
  Future<void> applySensoryPreset(SensoryProfilePreset preset) async {
    _hasUserMutation = true;
    final config = SensoryProfileConfig.fromPreset(preset);
    state = state.copyWith(sensory: config);
    _applySensorySideEffects(config);
    await _persist();
    AccessibilityAnnouncementService.announce(
      'Applied ${preset.label} sensory profile.',
    );
  }

  /// Updates fine-grained sensory switches directly.
  Future<void> updateSensory({
    bool? hapticsEnabled,
    bool? soundEffectsEnabled,
    bool? forceReducedMotion,
    bool? highContrastBoost,
  }) async {
    _hasUserMutation = true;
    final updated = state.sensory.copyWith(
      hapticsEnabled: hapticsEnabled,
      soundEffectsEnabled: soundEffectsEnabled,
      forceReducedMotion: forceReducedMotion,
      highContrastBoost: highContrastBoost,
    );
    state = state.copyWith(sensory: updated);
    _applySensorySideEffects(updated);
    await _persist();
  }
}

/// Provider for Persisted Harmonies, Companion Wardrobe & Sensory Profiles.
final personalizationProvider =
    NotifierProvider<PersonalizationNotifier, PersonalizationState>(() {
  return PersonalizationNotifier();
});
