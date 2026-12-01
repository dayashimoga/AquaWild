import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/audio_haptics_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/personalization_models.dart';
import '../../controllers/animal_habitat_controller.dart';
import '../../controllers/personalization_controller.dart';

/// Persisted Adaptive Biome Harmonies (Daylight/Dawn/Night), Companion Caps/Scarves
/// Wardrobe, and Custom Sensory Accessibility Profiles Studio.
class PersonalizationStudioSheet extends ConsumerWidget {
  const PersonalizationStudioSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const PersonalizationStudioSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(personalizationProvider);
    final notifier = ref.read(personalizationProvider.notifier);
    final userXp = ref.watch(animalHabitatProvider).userXp;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF0F1E36).withValues(alpha: 0.97),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(
          color: AppColors.cyanPrimary.withValues(alpha: 0.35),
          width: 1.5,
        ),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 14,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Header
            Row(
              children: [
                const Expanded(
                  child: Text(
                    '🎨 Harmonies, Wardrobe & Sensory',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Close Personalization Studio',
                  icon: const Icon(Icons.close_rounded, color: Colors.white70),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 1. Adaptive Biome Harmonies
            const Text(
              'Adaptive Biome Harmonies',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: BiomeHarmonyPreset.values.map((preset) {
                final selected = state.harmonyPreset == preset;
                return ChoiceChip(
                  label: Text('${preset.iconEmoji} ${preset.label}'),
                  selected: selected,
                  onSelected: (_) {
                    AudioHapticsService.playTap();
                    unawaited(notifier.setHarmonyPreset(preset));
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 6),
            Text(
              state.harmonyPreset.subtitle,
              style: const TextStyle(color: Colors.white60, fontSize: 12),
            ),
            const SizedBox(height: 16),

            // 2. Companion Caps & Scarves Wardrobe
            Wrap(
              spacing: 8,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  'Companion Caps & Scarves',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                if (state.equippedAccessoryId != null)
                  TextButton(
                    onPressed: () => unawaited(notifier.equipAccessory(null)),
                    child: const Text('Remove Equipped', style: TextStyle(fontSize: 12)),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            ...CompanionAccessoryItem.catalog.map((item) {
              final unlocked = item.isUnlockedForXp(
                userXp,
                bonusUnlockedIds: state.bonusUnlockedAccessoryIds,
              );
              final equipped = state.equippedAccessoryId == item.id;
              return Semantics(
                button: true,
                selected: equipped,
                label:
                    '${item.title}, ${item.categoryLabel}, ${unlocked ? (equipped ? "Equipped" : "Unlocked") : "Unlocks at ${item.unlockXp} XP"}',
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: equipped
                        ? AppColors.cyanPrimary.withValues(alpha: 0.14)
                        : const Color(0xFF132440),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: equipped ? AppColors.cyanPrimary : Colors.white12,
                    ),
                  ),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item.iconEmoji} ${item.title}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            item.description,
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                      if (equipped)
                        const Text(
                          '✓ Equipped',
                          style: TextStyle(
                            color: AppColors.cyanPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        )
                      else if (unlocked)
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.cyanPrimary,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                          ),
                          onPressed: () {
                            AudioHapticsService.playTap();
                            unawaited(notifier.equipAccessory(item.id));
                          },
                          child: const Text(
                            'Equip',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        )
                      else
                        Text(
                          '🔒 ${item.unlockXp} XP',
                          style: const TextStyle(
                            color: Color(0xFFFFB703),
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }),

            const SizedBox(height: 14),
            // 3. Custom Sensory Accessibility Profiles
            const Text(
              'Sensory Accessibility Profiles',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: SensoryProfilePreset.values.map((preset) {
                final selected = state.sensory.preset == preset;
                return ChoiceChip(
                  label: Text(preset.label),
                  selected: selected,
                  onSelected: (_) {
                    unawaited(notifier.applySensoryPreset(preset));
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Gentle Reduced Motion',
                style: TextStyle(color: Colors.white, fontSize: 13),
              ),
              subtitle: const Text(
                'Calms wave oscillation peaks & floating particles',
                style: TextStyle(color: Colors.white60, fontSize: 11),
              ),
              value: state.sensory.forceReducedMotion,
              onChanged: (v) =>
                  unawaited(notifier.updateSensory(forceReducedMotion: v)),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Tactile Haptic Pulses',
                style: TextStyle(color: Colors.white, fontSize: 13),
              ),
              value: state.sensory.hapticsEnabled,
              onChanged: (v) =>
                  unawaited(notifier.updateSensory(hapticsEnabled: v)),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Soft Pour Sound Cues',
                style: TextStyle(color: Colors.white, fontSize: 13),
              ),
              value: state.sensory.soundEffectsEnabled,
              onChanged: (v) =>
                  unawaited(notifier.updateSensory(soundEffectsEnabled: v)),
            ),
          ],
        ),
      ),
    );
  }
}
