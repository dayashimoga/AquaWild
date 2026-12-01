import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/audio_haptics_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/sanctuary_quests.dart';
import '../../controllers/gamification_controller.dart';

/// Displays active Wildlife Synergy Buffs, Rotating Daily & Weekly Quests,
/// Streak 2.0 Recovery Quests, and Habitat Restoration conservation milestones.
class QuestsSynergyPanel extends ConsumerWidget {
  const QuestsSynergyPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gState = ref.watch(gamificationProvider);
    final notifier = ref.read(gamificationProvider.notifier);
    final synergy = gState.activeSynergyBuff;
    final recovery = gState.recoveryQuest;
    final liters = gState.cumulativeLitersRestored;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Wildlife Synergy Buff Banner
        if (synergy != null)
          Semantics(
            container: true,
            label:
                '${synergy.title}: ${synergy.description}',
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF142B47),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppColors.cyanPrimary.withValues(alpha: 0.45),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        '${synergy.iconEmoji} ${synergy.title}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.cyanPrimary.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${synergy.xpMultiplier.toStringAsFixed(2)}x XP',
                          style: const TextStyle(
                            color: AppColors.cyanPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    synergy.description,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),

        // 2. Non-Punishing Streak Recovery Quest Banner (if active)
        if (recovery != null && !recovery.isClaimed) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF2B2314),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: const Color(0xFFFFB703).withValues(alpha: 0.5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    const Text(
                      '🛟 Morning Oasis Streak Rescue',
                      style: TextStyle(
                        color: Color(0xFFFFD54F),
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      'Recover ${recovery.recoverableStreakDays}d',
                      style: const TextStyle(
                        color: Color(0xFFFFD54F),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Log ${recovery.targetMl} ml today to restore your ${recovery.recoverableStreakDays}-day habit streak.',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: recovery.progressFraction,
                  backgroundColor: Colors.white12,
                  color: const Color(0xFFFFB703),
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                ),
                if (recovery.isReadyToRestore) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFB703),
                        foregroundColor: Colors.black,
                      ),
                      onPressed: () {
                        unawaited(AudioHapticsService.playGoalCelebration());
                        unawaited(notifier.claimRecoveryQuest());
                      },
                      child: const Text(
                        'Restore Streak +100 XP',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],

        const SizedBox(height: 14),

        // 3. Rotating Daily & Weekly Quests
        const Text(
          'Rotating Daily & Weekly Quests',
          style: TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        ...gState.rotatingChallenges.map((quest) {
          final isDaily = quest.cadence == ChallengeCadence.daily;
          final badgeColor =
              isDaily ? AppColors.cyanPrimary : const Color(0xFFAB47BC);
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF14243B),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: quest.isCompleted
                    ? badgeColor.withValues(alpha: 0.65)
                    : Colors.white12,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      '${quest.iconEmoji} ${quest.title}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                      ),
                    ),
                    Text(
                      isDaily
                          ? 'DAILY • +${quest.rewardXp} XP'
                          : 'WEEKLY • +${quest.rewardXp} XP',
                      style: TextStyle(
                        color: badgeColor,
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  quest.description,
                  style: const TextStyle(color: Colors.white60, fontSize: 11.5),
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: quest.progressFraction,
                  backgroundColor: Colors.white12,
                  color: badgeColor,
                  minHeight: 5,
                  borderRadius: BorderRadius.circular(3),
                ),
                const SizedBox(height: 6),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    Text(
                      '${quest.currentValue.clamp(0, quest.targetValue)} / ${quest.targetValue}',
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 11,
                      ),
                    ),
                    if (quest.isCompleted && !quest.isClaimed)
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: badgeColor,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () {
                          unawaited(AudioHapticsService.playGoalCelebration());
                          unawaited(notifier.claimRotatingChallenge(quest.id));
                        },
                        child: Text(
                          'Claim +${quest.rewardXp} XP',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      )
                    else if (quest.isClaimed)
                      const Text(
                        'Claimed ✓',
                        style: TextStyle(
                          color: Color(0xFF00E676),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        }),

        const SizedBox(height: 8),

        // 4. Habitat Restoration Conservation Ledger
        Text(
          'Habitat Restoration (${liters.toStringAsFixed(1)} L Logged)',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: gState.restorationMilestones.map((m) {
            final restored = m.isRestored(liters);
            final pct = (m.progressFraction(liters) * 100).round();
            return Semantics(
              container: true,
              label:
                  '${m.title}: ${restored ? 'Restored' : '$pct percent restored'}',
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: restored
                      ? const Color(0xFF0E3A2F)
                      : const Color(0xFF14243B),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: restored
                        ? const Color(0xFF00E676).withValues(alpha: 0.55)
                        : Colors.white12,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${m.iconEmoji} ${m.title}',
                      style: TextStyle(
                        color: restored
                            ? const Color(0xFF69F0AE)
                            : Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 11.5,
                      ),
                    ),
                    Text(
                      restored ? 'Restored ✓' : '$pct% • ${m.requiredLiters.toInt()}L',
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
