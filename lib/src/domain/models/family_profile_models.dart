/// Age-adapted cohort controlling hydration baseline and safety/privacy rules.
enum FamilyAgeGroup {
  kid,
  teen,
  adult,
  senior;

  String get label {
    switch (this) {
      case FamilyAgeGroup.kid:
        return 'Kid';
      case FamilyAgeGroup.teen:
        return 'Teen';
      case FamilyAgeGroup.adult:
        return 'Adult';
      case FamilyAgeGroup.senior:
        return 'Senior';
    }
  }

  String get ageRangeLabel {
    switch (this) {
      case FamilyAgeGroup.kid:
        return '4–12 yrs';
      case FamilyAgeGroup.teen:
        return '13–17 yrs';
      case FamilyAgeGroup.adult:
        return '18–64 yrs';
      case FamilyAgeGroup.senior:
        return '65+ yrs';
    }
  }

  String get iconEmoji {
    switch (this) {
      case FamilyAgeGroup.kid:
        return '🧸';
      case FamilyAgeGroup.teen:
        return '🎒';
      case FamilyAgeGroup.adult:
        return '🧭';
      case FamilyAgeGroup.senior:
        return '🌿';
    }
  }

  double get defaultWeightKg {
    switch (this) {
      case FamilyAgeGroup.kid:
        return 28.0;
      case FamilyAgeGroup.teen:
        return 55.0;
      case FamilyAgeGroup.adult:
        return 70.0;
      case FamilyAgeGroup.senior:
        return 68.0;
    }
  }

  int get recommendedDailyMl {
    switch (this) {
      case FamilyAgeGroup.kid:
        return 1400;
      case FamilyAgeGroup.teen:
        return 2100;
      case FamilyAgeGroup.adult:
        return 2500;
      case FamilyAgeGroup.senior:
        return 2200;
    }
  }

  /// Age-adaptive clinical formula rounded cleanly to nearest 50 ml:
  /// - Kid: ~50 ml/kg ([900..2200 ml])
  /// - Teen: ~38 ml/kg ([1400..3600 ml])
  /// - Adult: ~35 ml/kg ([1500..5500 ml])
  /// - Senior: ~32 ml/kg with a 1700 ml renal-comfort floor ([1700..3600 ml])
  int calculateDailyTargetMl({
    double? weightKg,
    int activityBonusMl = 0,
    int climateBonusMl = 0,
  }) {
    final w = (weightKg ?? defaultWeightKg).clamp(12.0, 160.0);
    final double factor;
    final int minMl;
    final int maxMl;
    final double envScale;
    switch (this) {
      case FamilyAgeGroup.kid:
        factor = 50.0;
        minMl = 900;
        maxMl = 2200;
        envScale = 0.75;
        break;
      case FamilyAgeGroup.teen:
        factor = 38.0;
        minMl = 1400;
        maxMl = 3600;
        envScale = 1.0;
        break;
      case FamilyAgeGroup.adult:
        factor = 35.0;
        minMl = 1500;
        maxMl = 5500;
        envScale = 1.0;
        break;
      case FamilyAgeGroup.senior:
        factor = 32.0;
        minMl = 1700;
        maxMl = 3600;
        envScale = 0.85;
        break;
    }
    final raw = (w * factor) + ((activityBonusMl + climateBonusMl) * envScale);
    return ((raw / 50.0).round() * 50).clamp(minMl, maxMl);
  }

  /// Strict child safety policy: hide caffeinated beverages for kid profiles.
  bool get allowCaffeinatedBeverages => this != FamilyAgeGroup.kid;

  /// COPPA / GDPR-K safeguard: kid profiles never send free-text prompts to external LLMs.
  bool get allowExternalLlmPrompts => this != FamilyAgeGroup.kid;
}

/// Household sanctuary profile scoped cleanly under an isolated storage keyspace.
class FamilyMemberProfile {
  final String id;
  final String displayName;
  final FamilyAgeGroup ageGroup;
  final int dailyTargetMl;
  final String activeSpeciesId;
  final int avatarAccentHex;
  final bool isLocalOnly;

  const FamilyMemberProfile({
    required this.id,
    required this.displayName,
    required this.ageGroup,
    required this.dailyTargetMl,
    this.activeSpeciesId = 'red_panda',
    this.avatarAccentHex = 0xFF00E5FF,
    this.isLocalOnly = false,
  });

  String get storageKeyPrefix => 'aquawild_p_${id}_';

  bool get enforcesKidPrivacyLock =>
      ageGroup == FamilyAgeGroup.kid || isLocalOnly;

  FamilyMemberProfile copyWith({
    String? id,
    String? displayName,
    FamilyAgeGroup? ageGroup,
    int? dailyTargetMl,
    String? activeSpeciesId,
    int? avatarAccentHex,
    bool? isLocalOnly,
  }) {
    return FamilyMemberProfile(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      ageGroup: ageGroup ?? this.ageGroup,
      dailyTargetMl: dailyTargetMl ?? this.dailyTargetMl,
      activeSpeciesId: activeSpeciesId ?? this.activeSpeciesId,
      avatarAccentHex: avatarAccentHex ?? this.avatarAccentHex,
      isLocalOnly: isLocalOnly ?? this.isLocalOnly,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'displayName': displayName,
        'ageGroup': ageGroup.name,
        'dailyTargetMl': dailyTargetMl,
        'activeSpeciesId': activeSpeciesId,
        'avatarAccentHex': avatarAccentHex,
        'isLocalOnly': isLocalOnly,
      };

  factory FamilyMemberProfile.fromMap(Map<String, dynamic> map) {
    final parsedGroup = FamilyAgeGroup.values.firstWhere(
      (g) => g.name == map['ageGroup'],
      orElse: () => FamilyAgeGroup.adult,
    );
    return FamilyMemberProfile(
      id: map['id'] as String? ?? 'primary',
      displayName: map['displayName'] as String? ?? 'Explorer',
      ageGroup: parsedGroup,
      dailyTargetMl: (map['dailyTargetMl'] as num?)?.toInt() ??
          parsedGroup.recommendedDailyMl,
      activeSpeciesId: map['activeSpeciesId'] as String? ?? 'red_panda',
      avatarAccentHex: (map['avatarAccentHex'] as num?)?.toInt() ?? 0xFF00E5FF,
      isLocalOnly: (map['isLocalOnly'] as bool?) ??
          (parsedGroup == FamilyAgeGroup.kid),
    );
  }
}

/// Cooperative multi-profile pond milestone progress across household members.
class SharedFamilyPondState {
  final List<FamilyMemberProfile> members;
  final Map<String, double> dailyProgressByMemberId;

  const SharedFamilyPondState({
    required this.members,
    this.dailyProgressByMemberId = const {},
  });

  double get combinedFamilyProgressFraction {
    if (members.isEmpty) return 0.0;
    final total = members.fold<double>(
      0.0,
      (sum, m) =>
          sum + (dailyProgressByMemberId[m.id] ?? 0.0).clamp(0.0, 1.0),
    );
    return (total / members.length).clamp(0.0, 1.0);
  }

  int get membersCompletedCount => members
      .where((m) => (dailyProgressByMemberId[m.id] ?? 0.0) >= 1.0)
      .length;

  /// Current cooperative Family Pond tier title based on household completion.
  String get pondBloomStageTitle {
    final pct = combinedFamilyProgressFraction;
    if (pct >= 1.0) return 'Golden Sanctuary Bloom';
    if (pct >= 0.7) return 'Otter Splash Choir';
    if (pct >= 0.35) return 'Lotus Ripples Awakening';
    return 'Morning Pond Calm';
  }

  /// Non-punishing Kid-Friendly Encouragement message emphasizing fun habits over metrics.
  static String kidEncouragementForProgress({
    required String companionName,
    required double progressFraction,
  }) {
    final pct = (progressFraction * 100).round().clamp(0, 100);
    if (pct >= 100) {
      return '🌟 Hooray! $companionName is splashing in a sparkling crystal pond today!';
    }
    if (pct >= 65) {
      return '💦 Awesome sipping! $companionName sees golden lotus buds opening soon!';
    }
    if (pct >= 30) {
      return '🐾 Keep going! Every cool sip sends happy ripples across $companionName’s pond!';
    }
    return '🌈 Ready for splash time? Let’s pour a cool cup with $companionName!';
  }
}
