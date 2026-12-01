import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/audio_haptics_service.dart';
import '../../../core/services/bio_acoustic_synthesizer.dart';
import '../../../domain/models/wildlife_rotation_models.dart';
import '../../controllers/animal_habitat_controller.dart';
import '../../controllers/biome_controller.dart';
import '../../controllers/wildlife_rotation_controller.dart';
import '../biomes/companion_avatar_renderer.dart';

/// Celebratory modal dialog announcing a newly spotted Sanctuary Encounter
/// triggered at 25%, 50%, or 100% daily hydration milestones or rare sightings.
class RareSightingCelebrationModal extends ConsumerWidget {
  final SanctuaryEncounterEvent encounter;

  const RareSightingCelebrationModal({
    super.key,
    required this.encounter,
  });

  static Future<void> show(
    BuildContext context, {
    required SanctuaryEncounterEvent encounter,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => RareSightingCelebrationModal(encounter: encounter),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entry = encounter.species;
    final animal = entry.animal;
    final traits = entry.traits;
    final bool isRare = encounter.isRareOrMythic;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 420,
          maxHeight: MediaQuery.of(context).size.height * 0.86,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF0C192E).withValues(alpha: 0.98),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: isRare
                  ? const Color(0xFFFFD54F).withValues(alpha: 0.75)
                  : const Color(0xFF00E5FF).withValues(alpha: 0.55),
              width: 1.8,
            ),
            boxShadow: [
              BoxShadow(
                color: (isRare ? const Color(0xFFFFD54F) : const Color(0xFF00E5FF))
                    .withValues(alpha: 0.22),
                blurRadius: 32,
                spreadRadius: 2,
              ),
            ],
          ),
          padding: const EdgeInsets.all(22),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Top Milestone & Rarity Badges
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00E5FF).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFF00E5FF)),
                      ),
                      child: Text(
                        encounter.milestoneTitle,
                        style: const TextStyle(
                          color: Color(0xFF00E5FF),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: (isRare ? Colors.amber : Colors.tealAccent)
                            .withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        entry.rarity.name.toUpperCase(),
                        style: TextStyle(
                          color: isRare ? Colors.amberAccent : Colors.tealAccent,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Illustrated Creature Portrait
                Semantics(
                  label: '${animal.name}, ${entry.rarity.name} sanctuary sighting',
                  child: CompanionAvatarRenderer(
                    animal: animal,
                    size: 96,
                    isSelected: true,
                    showAura: true,
                    showBadge: true,
                  ),
                ),
                const SizedBox(height: 14),

                Text(
                  animal.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${animal.scientificName} • ${animal.nativeHabitat}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                ),
                const SizedBox(height: 14),

                // Ecological Field Note Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF132642),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'SANCTUARY FIELD NOTE',
                        style: TextStyle(
                          color: Color(0xFF00E5FF),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        traits.ecologicalFact,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Status: ${traits.conservationStatus}',
                        style: const TextStyle(
                          color: Colors.amberAccent,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Audio Preview & Companion Swap Actions
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF00E5FF),
                          side: const BorderSide(color: Color(0xFF00E5FF)),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                        onPressed: () {
                          unawaited(
                            ref
                                .read(bioAcousticSynthesizerProvider)
                                .playSpeciesCall(animal.id),
                          );
                        },
                        icon: const Icon(Icons.volume_up_rounded, size: 18),
                        label: const Text('Hear Call', style: TextStyle(fontSize: 12)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.amberAccent,
                          side: const BorderSide(color: Colors.amberAccent),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                        ),
                        onPressed: () {
                          unawaited(AudioHapticsService.playTap());
                          ref.read(animalHabitatProvider.notifier).selectAnimal(animal.id);
                          ref.read(biomeProvider.notifier).selectBiome(animal.habitatBiomeId);
                          ref.read(wildlifeRotationProvider.notifier).dismissPendingEncounter();
                          Navigator.of(context).pop();
                        },
                        icon: const Icon(Icons.pets_rounded, size: 18),
                        label: const Text('Adopt Hero', style: TextStyle(fontSize: 12)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00E5FF),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () {
                      unawaited(AudioHapticsService.playTap());
                      ref.read(wildlifeRotationProvider.notifier).dismissPendingEncounter();
                      Navigator.of(context).pop();
                    },
                    child: const Text(
                      'Collect & Continue',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
