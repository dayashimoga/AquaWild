enum ChallengeCadence { daily, weekly }

/// Rotating daily or weekly hydration quest earned organically via healthy logging habits.
class RotatingHydrationChallenge {
  final String id;
  final String title;
  final String description;
  final ChallengeCadence cadence;
  final int targetValue;
  final int currentValue;
  final int rewardXp;
  final String iconEmoji;
  final bool isClaimed;

  const RotatingHydrationChallenge({
    required this.id,
    required this.title,
    required this.description,
    required this.cadence,
    required this.targetValue,
    this.currentValue = 0,
    required this.rewardXp,
    required this.iconEmoji,
    this.isClaimed = false,
  });

  double get progressFraction =>
      targetValue <= 0 ? 1.0 : (currentValue / targetValue).clamp(0.0, 1.0);

  bool get isCompleted => currentValue >= targetValue;

  RotatingHydrationChallenge copyWith({
    int? currentValue,
    bool? isClaimed,
  }) {
    return RotatingHydrationChallenge(
      id: id,
      title: title,
      description: description,
      cadence: cadence,
      targetValue: targetValue,
      currentValue: currentValue ?? this.currentValue,
      rewardXp: rewardXp,
      iconEmoji: iconEmoji,
      isClaimed: isClaimed ?? this.isClaimed,
    );
  }

  /// Generates deterministic rotating Daily and Weekly challenges tailored for `now`.
  static List<RotatingHydrationChallenge> generateForDate(DateTime now) {
    final daySeed = now.year * 10000 + now.month * 100 + now.day;
    final bool alternateDaily = daySeed.isEven;

    return [
      RotatingHydrationChallenge(
        id: alternateDaily ? 'daily_morning_pure' : 'daily_balanced_liters',
        title: alternateDaily
            ? 'Morning Oasis Splash'
            : 'Midday Crystal Rhythm',
        description: alternateDaily
            ? 'Log 500 ml of pure or sparkling spring water today.'
            : 'Reach 1,250 ml of net cellular hydration before dusk.',
        cadence: ChallengeCadence.daily,
        targetValue: alternateDaily ? 500 : 1250,
        rewardXp: 75,
        iconEmoji: alternateDaily ? '💧' : '✨',
      ),
      const RotatingHydrationChallenge(
        id: 'daily_botanical_mix',
        title: 'Botanical Alchemist',
        description: 'Log at least 1 tea, juice, or electrolyte infusion today.',
        cadence: ChallengeCadence.daily,
        targetValue: 1,
        rewardXp: 60,
        iconEmoji: '🍵',
      ),
      const RotatingHydrationChallenge(
        id: 'weekly_category_variety',
        title: 'Sanctuary Beverage Variety',
        description: 'Log 3 distinct beverages to enrich vessel stratification.',
        cadence: ChallengeCadence.weekly,
        targetValue: 3,
        rewardXp: 180,
        iconEmoji: '🌈',
      ),
    ];
  }
}

/// Non-punishing Streak 2.0 recovery quest helping lapsed users reclaim lost momentum.
class StreakRecoveryQuest {
  final int recoverableStreakDays;
  final int targetMl;
  final int currentMl;
  final bool isClaimed;

  const StreakRecoveryQuest({
    required this.recoverableStreakDays,
    this.targetMl = 500,
    this.currentMl = 0,
    this.isClaimed = false,
  });

  double get progressFraction =>
      targetMl <= 0 ? 1.0 : (currentMl / targetMl).clamp(0.0, 1.0);

  bool get isReadyToRestore => currentMl >= targetMl && !isClaimed;

  StreakRecoveryQuest copyWith({
    int? currentMl,
    bool? isClaimed,
  }) {
    return StreakRecoveryQuest(
      recoverableStreakDays: recoverableStreakDays,
      targetMl: targetMl,
      currentMl: currentMl ?? this.currentMl,
      isClaimed: isClaimed ?? this.isClaimed,
    );
  }
}

/// Sanctuary Synergy buff unlocked when pairing the active companion with a
/// rotating visiting exotic bird or wildlife guest.
class WildlifeSynergyBuff {
  final String title;
  final String description;
  final String companionName;
  final String visitorName;
  final double xpMultiplier;
  final String iconEmoji;

  const WildlifeSynergyBuff({
    required this.title,
    required this.description,
    required this.companionName,
    required this.visitorName,
    required this.xpMultiplier,
    this.iconEmoji = '🪶',
  });
}

/// Progressive environmental restoration milestone fueled by logged hydration liters.
class HabitatRestorationMilestone {
  final String id;
  final String title;
  final String subtitle;
  final double requiredLiters;
  final String iconEmoji;

  const HabitatRestorationMilestone({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.requiredLiters,
    required this.iconEmoji,
  });

  bool isRestored(double totalLiters) => totalLiters >= requiredLiters;

  double progressFraction(double totalLiters) =>
      requiredLiters <= 0 ? 1.0 : (totalLiters / requiredLiters).clamp(0.0, 1.0);

  static const List<HabitatRestorationMilestone> catalog = [
    HabitatRestorationMilestone(
      id: 'spring_cleanup',
      title: 'Crystal Spring Revival',
      subtitle: 'Re-oxygenate the mossy stream basin (5 L tracked)',
      requiredLiters: 5.0,
      iconEmoji: '🏞️',
    ),
    HabitatRestorationMilestone(
      id: 'lotus_bloom',
      title: 'Sacred Lotus Canopy',
      subtitle: 'Nurture floating lily pads & shoreline blooms (15 L tracked)',
      requiredLiters: 15.0,
      iconEmoji: '🪷',
    ),
    HabitatRestorationMilestone(
      id: 'roost_haven',
      title: 'Migratory Bird Roost',
      subtitle: 'Attract rare exotic avian visitors year-round (35 L tracked)',
      requiredLiters: 35.0,
      iconEmoji: '🦜',
    ),
    HabitatRestorationMilestone(
      id: 'biosphere_reserve',
      title: 'Protected Sanctuary Reserve',
      subtitle: 'Complete self-sustaining wildlife refuge (75 L tracked)',
      requiredLiters: 75.0,
      iconEmoji: '🌿',
    ),
  ];
}
