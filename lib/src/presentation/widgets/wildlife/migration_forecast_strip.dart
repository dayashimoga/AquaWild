import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/bio_acoustic_synthesizer.dart';
import '../../../domain/models/wildlife_rotation_models.dart';
import '../../../domain/models/wildlife_species_v3.dart';
import '../../controllers/wildlife_rotation_controller.dart';
import 'rare_sighting_celebration_modal.dart';

/// Compact storybook Hydro-Glass strip displaying today's active seasonal migration,
/// visiting exotic bird (with sound preview), rare streak resonance badge, and 7-day forecast.
class MigrationForecastStrip extends ConsumerWidget {
  const MigrationForecastStrip({super.key});

  String _seasonLabel(SeasonWindow season) {
    switch (season) {
      case SeasonWindow.spring:
        return 'Spring Migration';
      case SeasonWindow.summer:
        return 'Summer Migration';
      case SeasonWindow.autumn:
        return 'Autumn Migration';
      case SeasonWindow.winter:
        return 'Winter Migration';
      case SeasonWindow.allYear:
        return 'Year-Round';
    }
  }

  String _dayAbbrev(DateTime utcBase, int offsetDays) {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final target = utcBase.add(Duration(days: offsetDays));
    return names[(target.weekday - 1).clamp(0, 6)];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rotationState = ref.watch(wildlifeRotationProvider);
    final snapshot = rotationState.currentRotation;
    final bird = snapshot.dailyVisitingBird;
    final bonusRare = snapshot.bonusRareEncounter;

    return Semantics(
      label:
          'Sanctuary Migration Forecast: ${_seasonLabel(snapshot.activeSeason)}, today visiting ${bird.animal.name}',
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF0C1D36).withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFF00E5FF).withValues(alpha: 0.25),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row: Title + Season/Affinity Tag (Wrap prevents 320px/200% scale overflow)
            Row(
              children: [
                const Icon(Icons.explore_rounded, size: 17, color: Color(0xFF00E5FF)),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'Migration Forecast',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00E5FF).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _seasonLabel(snapshot.activeSeason),
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF00E5FF),
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Today's Visiting Bird & Rare Bonus Pill Row
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF132744),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Text(bird.animal.avatarEmoji, style: const TextStyle(fontSize: 20)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Today Visiting: ${bird.animal.name}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          snapshot.affinityTierLabel,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: snapshot.isRareOrMythicWindow
                                ? Colors.amberAccent
                                : Colors.white60,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    constraints: const BoxConstraints.tightFor(width: 30, height: 30),
                    padding: EdgeInsets.zero,
                    tooltip: 'Hear Visiting Bird Call',
                    icon: const Icon(
                      Icons.volume_up_rounded,
                      size: 17,
                      color: Color(0xFF00E5FF),
                    ),
                    onPressed: () {
                      unawaited(
                        ref
                            .read(bioAcousticSynthesizerProvider)
                            .playSpeciesCall(bird.id),
                      );
                    },
                  ),
                  if (bonusRare != null) ...[
                    const SizedBox(width: 4),
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => RareSightingCelebrationModal.show(
                        context,
                        encounter: SanctuaryEncounterEvent(
                          milestonePercent: 100,
                          species: bonusRare,
                          discoverySource: EncounterDiscoverySource.rareSpawn,
                          triggeredAt: DateTime.now(),
                        ),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.7)),
                        ),
                        child: Text(
                          '✨ ${bonusRare.rarity.name.toUpperCase()}',
                          style: const TextStyle(
                            color: Colors.amberAccent,
                            fontSize: 9.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),

            // 7-Day Horizontal Forecast Strip (Intrinsic height scales safely at 200% text size)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(snapshot.upcoming7DayForecast.length, (index) {
                  final upcoming = snapshot.upcoming7DayForecast[index];
                  final dayLabel = _dayAbbrev(snapshot.utcCalendarDate, index + 1);
                  final isRare = upcoming.rarity == SpeciesRarity.rare ||
                      upcoming.rarity == SpeciesRarity.mythic;

                  return Padding(
                    padding: EdgeInsets.only(
                      right: index < snapshot.upcoming7DayForecast.length - 1 ? 8.0 : 0.0,
                    ),
                    child: Semantics(
                      label: '$dayLabel forecast: ${upcoming.animal.name}',
                      button: true,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => RareSightingCelebrationModal.show(
                          context,
                          encounter: SanctuaryEncounterEvent(
                            milestonePercent: 50,
                            species: upcoming,
                            discoverySource: EncounterDiscoverySource.weekly,
                            triggeredAt: snapshot.utcCalendarDate.add(
                              Duration(days: index + 1),
                            ),
                          ),
                        ),
                        child: Container(
                          constraints: const BoxConstraints(minWidth: 62),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10203B),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isRare
                                  ? Colors.amberAccent.withValues(alpha: 0.45)
                                  : Colors.white12,
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                dayLabel,
                                style: const TextStyle(
                                  color: Colors.white60,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                upcoming.animal.avatarEmoji,
                                style: const TextStyle(fontSize: 18),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
