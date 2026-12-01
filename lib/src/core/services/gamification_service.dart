import 'package:aquawild/src/domain/models/achievement_badge.dart';
import 'package:aquawild/src/domain/models/beverage_type.dart';
import 'package:aquawild/src/domain/models/hydration_entry.dart';
import 'package:aquawild/src/domain/models/hydration_streak.dart';
import 'package:aquawild/src/domain/models/sanctuary_quests.dart';

/// Evaluates habit consistency streaks, milestone badges, rotating challenges,
/// streak recovery quests, and wildlife synergy buffs.
class GamificationService {
  /// Evaluates and updates the streak based on target goal achievement.
  HydrationStreak evaluateDailyStreak({
    required HydrationStreak currentStreak,
    required double currentNetMl,
    required double targetGoalMl,
    DateTime? evalDate,
  }) {
    final now = evalDate ?? DateTime.now();
    final isGoalMet = currentNetMl >= targetGoalMl && targetGoalMl > 0;

    if (!isGoalMet) {
      // Check if day missed: if lastCompleted was yesterday, streak is still active today
      if (currentStreak.lastCompletedDate != null) {
        final daysDiff = now.difference(currentStreak.lastCompletedDate!).inDays;
        if (daysDiff > 1) {
          // Missed yesterday! Can we deploy a streak freeze?
          if (currentStreak.streakFreezesAvailable > 0 && !currentStreak.isFrozenToday) {
            return currentStreak.copyWith(
              streakFreezesAvailable: currentStreak.streakFreezesAvailable - 1,
              lastFreezeUsedDate: now,
            );
          } else if (daysDiff > 2) {
            // Streak broken
            return currentStreak.copyWith(currentStreakDays: 0);
          }
        }
      }
      return currentStreak;
    }

    // Goal met! Check if already recorded today
    if (currentStreak.isCompletedToday) {
      return currentStreak;
    }

    final newDays = currentStreak.currentStreakDays + 1;
    final newLongest = newDays > currentStreak.longestStreakDays ? newDays : currentStreak.longestStreakDays;

    return currentStreak.copyWith(
      currentStreakDays: newDays,
      longestStreakDays: newLongest,
      lastCompletedDate: now,
    );
  }

  /// Evaluates and unlocks achievement badges according to current user history.
  List<AchievementBadge> evaluateAchievements({
    required List<AchievementBadge> currentBadges,
    required List<HydrationEntry> allEntries,
    required HydrationStreak streak,
    required int userXp,
  }) {
    final now = DateTime.now();
    return currentBadges.map((badge) {
      if (badge.isUnlocked) return badge;

      bool unlocked = false;
      double progress = 0.0;

      switch (badge.id) {
        case 'first_sip':
          progress = allEntries.isNotEmpty ? 1.0 : 0.0;
          unlocked = allEntries.isNotEmpty;
          break;
        case 'streak_3':
          progress = (streak.currentStreakDays / 3.0).clamp(0.0, 1.0);
          unlocked = streak.currentStreakDays >= 3;
          break;
        case 'streak_7':
          progress = (streak.currentStreakDays / 7.0).clamp(0.0, 1.0);
          unlocked = streak.currentStreakDays >= 7;
          break;
        case 'streak_30':
          progress = (streak.currentStreakDays / 30.0).clamp(0.0, 1.0);
          unlocked = streak.currentStreakDays >= 30;
          break;
        case 'morning_ritual':
          final hasEarly = allEntries.any((e) => e.timestamp.hour < 9 && e.volumeMl >= 400);
          progress = hasEarly ? 1.0 : 0.0;
          unlocked = hasEarly;
          break;
        case 'electrolyte_alchemist':
          final hasElectrolyte = allEntries.any(
            (e) => e.beverage.category.name == 'electrolyte' || e.beverage.id == 'coconut_water',
          );
          progress = hasElectrolyte ? 1.0 : 0.0;
          unlocked = hasElectrolyte;
          break;
        case 'botanical_infusion':
          final hasTea = allEntries.any(
            (e) => e.beverage.category.name == 'tea' || e.beverage.id == 'green_tea',
          );
          progress = hasTea ? 1.0 : 0.0;
          unlocked = hasTea;
          break;
        case 'ruby_guardian':
          progress = (userXp / 500.0).clamp(0.0, 1.0);
          unlocked = userXp >= 500;
          break;
        case 'capy_zen':
          progress = (userXp / 300.0).clamp(0.0, 1.0);
          unlocked = userXp >= 300;
          break;
        case 'mythic_transcendence':
          progress = (userXp / 1500.0).clamp(0.0, 1.0);
          unlocked = userXp >= 1500;
          break;
        default:
          progress = 0.2;
          unlocked = false;
      }

      if (unlocked) {
        return badge.copyWith(
          isUnlocked: true,
          progressFraction: 1.0,
          unlockedAt: now,
        );
      } else {
        return badge.copyWith(progressFraction: progress);
      }
    }).toList();
  }

  /// Evaluates daily and weekly rotating quests from authentic beverage logs.
  List<RotatingHydrationChallenge> evaluateRotatingChallenges({
    required List<RotatingHydrationChallenge> currentChallenges,
    required List<HydrationEntry> todayEntries,
    required double todayNetMl,
  }) {
    final double waterMl = todayEntries
        .where(
          (e) =>
              e.beverage.id == 'pure_water' ||
              e.beverage.id == 'sparkling_water',
        )
        .fold<double>(0.0, (s, e) => s + e.volumeMl);

    final int botanicalCount = todayEntries
        .where(
          (e) =>
              e.beverage.category == BeverageCategory.tea ||
              e.beverage.category == BeverageCategory.electrolyte ||
              e.beverage.category == BeverageCategory.juice ||
              e.beverage.category == BeverageCategory.wellness,
        )
        .length;

    final int distinctCount =
        todayEntries.map((e) => e.beverageId).toSet().length;

    return currentChallenges.map((c) {
      int value = c.currentValue;
      switch (c.id) {
        case 'daily_morning_pure':
          value = waterMl.round();
          break;
        case 'daily_balanced_liters':
          value = todayNetMl.round();
          break;
        case 'daily_botanical_mix':
          value = botanicalCount;
          break;
        case 'weekly_category_variety':
          value = distinctCount;
          break;
      }
      return c.copyWith(currentValue: value);
    }).toList();
  }

  /// Builds contextual Wildlife Synergy Buff linking the active companion and
  /// today's rotating migratory bird or sanctuary visitor.
  WildlifeSynergyBuff evaluateWildlifeSynergy({
    required String companionName,
    required String visitorName,
    required String visitorTaxonLabel,
  }) {
    return WildlifeSynergyBuff(
      title: 'Sanctuary Harmony Aura',
      description:
          '$companionName paired with visiting $visitorName grants +15% bonding XP on every pure sip.',
      companionName: companionName,
      visitorName: visitorName,
      xpMultiplier: 1.15,
      iconEmoji: visitorTaxonLabel.toLowerCase().contains('bird') ? '🪶' : '✨',
    );
  }
}
