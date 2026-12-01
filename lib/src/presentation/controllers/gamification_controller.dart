import 'dart:async';
import 'package:aquawild/src/core/services/gamification_service.dart';
import 'package:aquawild/src/core/services/wildlife_rotation_scheduler.dart';
import 'package:aquawild/src/domain/models/achievement_badge.dart';
import 'package:aquawild/src/domain/models/exotic_animal.dart';
import 'package:aquawild/src/domain/models/hydration_streak.dart';
import 'package:aquawild/src/domain/models/sanctuary_quests.dart';
import 'package:aquawild/src/domain/models/seasonal_challenge.dart';
import 'package:aquawild/src/presentation/controllers/analytics_controller.dart';
import 'package:aquawild/src/presentation/controllers/animal_habitat_controller.dart';
import 'package:aquawild/src/presentation/controllers/hydration_controller.dart';
import 'package:aquawild/src/presentation/controllers/weather_activity_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// State of the gamification, habit streak, rotating challenges,
/// streak recovery quests, wildlife synergy buffs & habitat restoration system.
class GamificationState {
  final HydrationStreak streak;
  final List<AchievementBadge> badges;
  final SeasonalChallenge activeChallenge;
  final AchievementBadge? recentlyUnlockedBadge;
  final List<RotatingHydrationChallenge> rotatingChallenges;
  final StreakRecoveryQuest? recoveryQuest;
  final WildlifeSynergyBuff? activeSynergyBuff;
  final List<HabitatRestorationMilestone> restorationMilestones;
  final double cumulativeLitersRestored;

  const GamificationState({
    this.streak =
        const HydrationStreak(currentStreakDays: 4, longestStreakDays: 12),
    this.badges = AchievementBadge.defaultAchievements,
    required this.activeChallenge,
    this.recentlyUnlockedBadge,
    this.rotatingChallenges = const [],
    this.recoveryQuest,
    this.activeSynergyBuff,
    this.restorationMilestones = HabitatRestorationMilestone.catalog,
    this.cumulativeLitersRestored = 0.0,
  });

  GamificationState copyWith({
    HydrationStreak? streak,
    List<AchievementBadge>? badges,
    SeasonalChallenge? activeChallenge,
    AchievementBadge? recentlyUnlockedBadge,
    List<RotatingHydrationChallenge>? rotatingChallenges,
    StreakRecoveryQuest? recoveryQuest,
    bool clearRecoveryQuest = false,
    WildlifeSynergyBuff? activeSynergyBuff,
    List<HabitatRestorationMilestone>? restorationMilestones,
    double? cumulativeLitersRestored,
  }) {
    return GamificationState(
      streak: streak ?? this.streak,
      badges: badges ?? this.badges,
      activeChallenge: activeChallenge ?? this.activeChallenge,
      recentlyUnlockedBadge: recentlyUnlockedBadge,
      rotatingChallenges: rotatingChallenges ?? this.rotatingChallenges,
      recoveryQuest:
          clearRecoveryQuest ? null : (recoveryQuest ?? this.recoveryQuest),
      activeSynergyBuff: activeSynergyBuff ?? this.activeSynergyBuff,
      restorationMilestones:
          restorationMilestones ?? this.restorationMilestones,
      cumulativeLitersRestored:
          cumulativeLitersRestored ?? this.cumulativeLitersRestored,
    );
  }
}

/// Riverpod 3 Notifier managing habit streaks, achievements, rotating quests,
/// streak recovery, wildlife synergy buffs, and conservation liters.
class GamificationNotifier extends Notifier<GamificationState> {
  late final GamificationService _service;

  @override
  GamificationState build() {
    _service = GamificationService();

    ref.listen(hydrationProvider, (_, _) => checkProgress());
    ref.listen(animalHabitatProvider, (_, _) => checkProgress());
    ref.listen(analyticsProvider, (_, _) => checkProgress());

    final initialRotating =
        RotatingHydrationChallenge.generateForDate(DateTime.now());
    final initialCompanion = ExoticAnimal.allAnimals.first;
    final initialRotation = const WildlifeRotationScheduler().generateSchedule(
      date: DateTime.now(),
      discoveredSpeciesIds: const {
        'red_panda',
        'capybara',
        'axolotl',
        'grizzly_bear',
      },
    );
    final visitor = initialRotation.dailyVisitingBird;
    final synergy = _service.evaluateWildlifeSynergy(
      companionName: initialCompanion.name,
      visitorName: visitor.animal.name,
      visitorTaxonLabel: visitor.taxonomicClass.name,
    );

    return GamificationState(
      activeChallenge: SeasonalChallenge.currentSpringChallenge,
      rotatingChallenges: initialRotating,
      activeSynergyBuff: synergy,
    );
  }

  /// Evaluates streaks, badges, rotating quests, synergy buff, and habitat liters.
  void checkProgress() {
    final hydration = ref.read(hydrationProvider);
    final habitat = ref.read(animalHabitatProvider);
    final weather = ref.read(weatherActivityNotifierProvider);
    final analytics = ref.read(analyticsProvider);

    final int prevStreakDays = state.streak.currentStreakDays;
    final updatedStreak = _service.evaluateDailyStreak(
      currentStreak: state.streak,
      currentNetMl: hydration.goal.netHydrationMl,
      targetGoalMl: weather.dynamicTargetMl,
    );

    // Gentle Streak 2.0 recovery quest triggers automatically if a streak dropped to 0.
    StreakRecoveryQuest? recovery = state.recoveryQuest;
    if (prevStreakDays > 0 &&
        updatedStreak.currentStreakDays == 0 &&
        recovery == null) {
      recovery = StreakRecoveryQuest(recoverableStreakDays: prevStreakDays);
    }
    if (recovery != null && !recovery.isClaimed) {
      recovery = recovery.copyWith(
        currentMl: hydration.goal.netHydrationMl.round(),
      );
    }

    final updatedBadges = _service.evaluateAchievements(
      currentBadges: state.badges,
      allEntries: hydration.entries,
      streak: updatedStreak,
      userXp: habitat.userXp,
    );

    final updatedChallenge = state.activeChallenge.copyWith(
      currentXp: habitat.userXp,
    );

    final updatedRotating = _service.evaluateRotatingChallenges(
      currentChallenges: state.rotatingChallenges,
      todayEntries: hydration.entries,
      todayNetMl: hydration.goal.netHydrationMl,
    );

    final rotation = const WildlifeRotationScheduler().generateSchedule(
      date: DateTime.now(),
      currentStreakDays: updatedStreak.currentStreakDays,
      discoveredSpeciesIds: const {
        'red_panda',
        'capybara',
        'axolotl',
        'grizzly_bear',
      },
    );
    final visitor = rotation.dailyVisitingBird;
    final synergy = _service.evaluateWildlifeSynergy(
      companionName: habitat.activeAnimal.name,
      visitorName: visitor.animal.name,
      visitorTaxonLabel: visitor.taxonomicClass.name,
    );

    final double yearLiters =
        (analytics.currentYearOverview?.totalYearNetMl ?? 0.0) / 1000.0;
    final double todayLiters = hydration.goal.netHydrationMl / 1000.0;
    final double restoredLiters =
        yearLiters > todayLiters ? yearLiters : todayLiters;

    state = state.copyWith(
      streak: updatedStreak,
      badges: updatedBadges,
      activeChallenge: updatedChallenge,
      rotatingChallenges: updatedRotating,
      recoveryQuest: recovery,
      activeSynergyBuff: synergy,
      cumulativeLitersRestored: restoredLiters,
    );
  }

  /// Consume a streak freeze manually to protect streak tomorrow.
  void deployStreakFreeze() {
    if (state.streak.streakFreezesAvailable > 0) {
      final updated = state.streak.copyWith(
        streakFreezesAvailable: state.streak.streakFreezesAvailable - 1,
        lastFreezeUsedDate: DateTime.now(),
      );
      state = state.copyWith(streak: updated);
    }
  }

  /// Activates a Streak Recovery Quest (either automatically on lapse or demo preview).
  void activateRecoveryQuest({int recoverableDays = 4}) {
    final todayMl = ref.read(hydrationProvider).goal.netHydrationMl.round();
    state = state.copyWith(
      recoveryQuest: StreakRecoveryQuest(
        recoverableStreakDays: recoverableDays.clamp(1, 365),
        currentMl: todayMl,
      ),
    );
  }

  /// Claims a ready Streak Recovery Quest, restoring missed streak days + bonus freeze.
  Future<bool> claimRecoveryQuest() async {
    final quest = state.recoveryQuest;
    if (quest == null || !quest.isReadyToRestore) return false;

    final restoredCount = state.streak.currentStreakDays > 0
        ? state.streak.currentStreakDays + 1
        : quest.recoverableStreakDays;
    final longest = restoredCount > state.streak.longestStreakDays
        ? restoredCount
        : state.streak.longestStreakDays;

    state = state.copyWith(
      streak: state.streak.copyWith(
        currentStreakDays: restoredCount,
        longestStreakDays: longest,
        lastCompletedDate: DateTime.now(),
      ),
      recoveryQuest: quest.copyWith(isClaimed: true),
    );
    unawaited(ref.read(animalHabitatProvider.notifier).addXp(100));
    return true;
  }

  /// Claims a completed daily/weekly rotating challenge and awards bonus XP.
  Future<bool> claimRotatingChallenge(String challengeId) async {
    final idx = state.rotatingChallenges.indexWhere((c) => c.id == challengeId);
    if (idx == -1) return false;
    final target = state.rotatingChallenges[idx];
    if (!target.isCompleted || target.isClaimed) return false;

    final updatedList = List<RotatingHydrationChallenge>.from(
      state.rotatingChallenges,
    );
    updatedList[idx] = target.copyWith(isClaimed: true);
    state = state.copyWith(rotatingChallenges: updatedList);
    unawaited(ref.read(animalHabitatProvider.notifier).addXp(target.rewardXp));
    return true;
  }

  /// Claim a completed seasonal challenge reward.
  void claimChallengeReward() {
    if (state.activeChallenge.isCompleted && !state.activeChallenge.isClaimed) {
      state = state.copyWith(
        activeChallenge: state.activeChallenge.copyWith(isClaimed: true),
      );
      // Award 250 bonus XP
      ref.read(animalHabitatProvider.notifier).addXp(250);
    }
  }
}

/// Provider for the Gamification and Habit Engine.
final gamificationProvider =
    NotifierProvider<GamificationNotifier, GamificationState>(() {
  return GamificationNotifier();
});
