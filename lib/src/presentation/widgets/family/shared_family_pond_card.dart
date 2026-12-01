import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/audio_haptics_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/family_profile_models.dart';
import '../../controllers/animal_habitat_controller.dart';
import '../../controllers/family_profiles_controller.dart';
import '../../controllers/hydration_controller.dart';
import 'family_profile_switcher_sheet.dart';

/// Displays the cooperative Shared Family Pond bloom goal, per-member hydration
/// rings/bars, Kid-Friendly Encouragement cheers, and local-only privacy status.
class SharedFamilyPondCard extends ConsumerWidget {
  const SharedFamilyPondCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final family = ref.watch(familyProfilesProvider);
    final notifier = ref.read(familyProfilesProvider.notifier);
    final pond = family.pondState;
    final companion = ref.watch(animalHabitatProvider).activeAnimal;
    final hydration = ref.watch(hydrationProvider);

    final activeProgress = pond.dailyProgressByMemberId[family.activeProfileId] ??
        hydration.goal.progressFraction;
    final bloomPct = (pond.combinedFamilyProgressFraction * 100).round();

    return Semantics(
      container: true,
      label:
          'Shared Family Pond: ${pond.pondBloomStageTitle}, $bloomPct percent combined across ${pond.members.length} members',
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF132946),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: AppColors.cyanPrimary.withValues(alpha: 0.4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '🏞️ Shared Family Pond • $bloomPct%',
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
                    color: const Color(0xFF26A69A).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    pond.pondBloomStageTitle,
                    style: const TextStyle(
                      color: Color(0xFF80CBC4),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            LinearProgressIndicator(
              value: pond.combinedFamilyProgressFraction,
              backgroundColor: Colors.white12,
              color: const Color(0xFF26A69A),
              minHeight: 7,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 10),

            // Kid-Friendly Encouragement Mode Banner
            if (family.isKidEncouragementActive) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF1C385E),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFFFB703).withValues(alpha: 0.5),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      SharedFamilyPondState.kidEncouragementForProgress(
                        companionName: companion.name,
                        progressFraction: activeProgress,
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      '🛡️ Kid-Safe Offline Mode • Zero Cloud Telemetry',
                      style: TextStyle(
                        color: Color(0xFF80CBC4),
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],

            // Member Contribution Rows
            ...pond.members.map((member) {
              final progress = (pond.dailyProgressByMemberId[member.id] ?? 0.0)
                  .clamp(0.0, 1.0);
              final pctLabel = '${(progress * 100).round()}%';
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 2,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        Text(
                          '${member.ageGroup.iconEmoji} ${member.displayName}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          member.enforcesKidPrivacyLock
                              ? '$pctLabel • 🛡️ Local'
                              : '$pctLabel • ${member.dailyTargetMl} ml',
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: progress,
                      backgroundColor: Colors.white10,
                      color: Color(member.avatarAccentHex),
                      minHeight: 4,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ],
                ),
              );
            }),

            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton.icon(
                  style: TextButton.styleFrom(
                    minimumSize: Size.zero,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.switch_account_rounded, size: 16),
                  label: const Text('Manage Profiles', style: TextStyle(fontSize: 12)),
                  onPressed: () => FamilyProfileSwitcherSheet.show(context),
                ),
                if (pond.combinedFamilyProgressFraction >= 1.0 &&
                    !family.pondCoopRewardClaimedToday)
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFB703),
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                    ),
                    onPressed: () {
                      AudioHapticsService.playGoalCelebration();
                      unawaited(notifier.claimPondCoopReward());
                    },
                    child: const Text(
                      'Claim +150 Pond XP',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  )
                else if (family.pondCoopRewardClaimedToday)
                  const Text(
                    '🌟 Pond Bloom Claimed',
                    style: TextStyle(
                      color: Color(0xFF26A69A),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
