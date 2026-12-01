import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/security/guardian_pin_service.dart';
import '../../core/security/security_sanitization_service.dart';
import '../../core/services/accessibility_announcement_service.dart';
import '../../data/repositories/local_hydration_repository.dart';
import '../../domain/models/family_profile_models.dart';
import 'animal_habitat_controller.dart';
import 'hydration_controller.dart';

/// Immutable multi-profile & Guardian PIN state for AquaWild Household Sanctuary.
class FamilyProfilesState {
  final List<FamilyMemberProfile> members;
  final String activeProfileId;
  final String? guardianPinHash;
  final bool isGuardianUnlocked;
  final int failedPinAttempts;
  final DateTime? lockoutUntil;
  final String? errorMessage;
  final Map<String, double> memberDailyProgress;
  final bool pondCoopRewardClaimedToday;
  final bool kidEncouragementOverride;

  const FamilyProfilesState({
    required this.members,
    required this.activeProfileId,
    this.guardianPinHash,
    this.isGuardianUnlocked = false,
    this.failedPinAttempts = 0,
    this.lockoutUntil,
    this.errorMessage,
    this.memberDailyProgress = const {},
    this.pondCoopRewardClaimedToday = false,
    this.kidEncouragementOverride = false,
  });

  FamilyMemberProfile get activeProfile {
    return members.firstWhere(
      (m) => m.id == activeProfileId,
      orElse: () => members.first,
    );
  }

  SharedFamilyPondState get pondState => SharedFamilyPondState(
        members: members,
        dailyProgressByMemberId: memberDailyProgress,
      );

  bool get isKidEncouragementActive =>
      activeProfile.ageGroup == FamilyAgeGroup.kid || kidEncouragementOverride;

  bool get hasGuardianPin =>
      guardianPinHash != null && guardianPinHash!.isNotEmpty;

  /// Switching *out* of a Kid / Local-only profile requires PIN verification when configured.
  bool get isPinRequiredToSwitchOut =>
      activeProfile.enforcesKidPrivacyLock &&
      hasGuardianPin &&
      !isGuardianUnlocked;

  FamilyProfilesState copyWith({
    List<FamilyMemberProfile>? members,
    String? activeProfileId,
    String? guardianPinHash,
    bool clearGuardianPin = false,
    bool? isGuardianUnlocked,
    int? failedPinAttempts,
    DateTime? lockoutUntil,
    bool clearLockout = false,
    String? errorMessage,
    bool clearError = false,
    Map<String, double>? memberDailyProgress,
    bool? pondCoopRewardClaimedToday,
    bool? kidEncouragementOverride,
  }) {
    return FamilyProfilesState(
      members: members ?? this.members,
      activeProfileId: activeProfileId ?? this.activeProfileId,
      guardianPinHash:
          clearGuardianPin ? null : (guardianPinHash ?? this.guardianPinHash),
      isGuardianUnlocked: isGuardianUnlocked ?? this.isGuardianUnlocked,
      failedPinAttempts: failedPinAttempts ?? this.failedPinAttempts,
      lockoutUntil:
          clearLockout ? null : (lockoutUntil ?? this.lockoutUntil),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      memberDailyProgress: memberDailyProgress ?? this.memberDailyProgress,
      pondCoopRewardClaimedToday:
          pondCoopRewardClaimedToday ?? this.pondCoopRewardClaimedToday,
      kidEncouragementOverride:
          kidEncouragementOverride ?? this.kidEncouragementOverride,
    );
  }
}

/// Manages household members, age-adaptive daily hydration formulas,
/// isolated profile storage scoping, and SHA-256 Guardian PIN security.
class FamilyProfilesNotifier extends Notifier<FamilyProfilesState> {
  static const String _membersPrefsKey = 'aquawild_family_members_v1';
  static const String _activeProfilePrefsKey = 'aquawild_active_profile_id_v1';
  static const String _pinHashPrefsKey = 'aquawild_guardian_pin_hash_v1';

  static const FamilyMemberProfile _defaultPrimaryProfile = FamilyMemberProfile(
    id: 'primary',
    displayName: 'Primary Explorer',
    ageGroup: FamilyAgeGroup.adult,
    dailyTargetMl: 2500,
    activeSpeciesId: 'red_panda',
    avatarAccentHex: 0xFF00E5FF,
    isLocalOnly: false,
  );

  final GuardianPinService _pinService = GuardianPinService();
  bool _hasUserMutation = false;

  @override
  FamilyProfilesState build() {
    ref.listen<HydrationState>(hydrationProvider, (_, next) {
      final active = state.activeProfile;
      final denom = active.dailyTargetMl > 0 ? active.dailyTargetMl : 2500;
      final pct = (next.goal.netHydrationMl / denom).clamp(0.0, 1.0);
      final updatedProgress = Map<String, double>.from(state.memberDailyProgress);
      updatedProgress[active.id] = pct;
      state = state.copyWith(memberDailyProgress: updatedProgress);
    });
    Future.microtask(() => loadProfiles());
    return const FamilyProfilesState(
      members: [_defaultPrimaryProfile],
      activeProfileId: 'primary',
    );
  }

  /// Toggles playful Kid-Friendly Encouragement cheers even on guardian/teen profiles.
  void setKidEncouragementMode(bool enabled) {
    state = state.copyWith(kidEncouragementOverride: enabled);
  }

  /// Recomputes cooperative progress across all saved household members safely.
  Future<void> refreshPondProgress() async {
    final repo = ref.read(hydrationRepositoryProvider);
    final updated = Map<String, double>.from(state.memberDailyProgress);

    for (final m in state.members) {
      if (m.id == state.activeProfileId) {
        final net = ref.read(hydrationProvider).goal.netHydrationMl;
        updated[m.id] =
            (net / (m.dailyTargetMl > 0 ? m.dailyTargetMl : 2500)).clamp(0.0, 1.0);
      } else if (repo is LocalHydrationRepository) {
        final prefix = m.id == 'primary' ? '' : m.storageKeyPrefix;
        final net = await repo.getTodayNetMlForPrefix(prefix);
        updated[m.id] =
            (net / (m.dailyTargetMl > 0 ? m.dailyTargetMl : 2500)).clamp(0.0, 1.0);
      }
    }

    if (!ref.mounted) return;
    state = state.copyWith(memberDailyProgress: updated);
  }

  /// Claims +150 cooperative Family Pond Sanctuary XP when all household members finish!
  Future<bool> claimPondCoopReward() async {
    if (state.pondCoopRewardClaimedToday ||
        state.pondState.combinedFamilyProgressFraction < 1.0) {
      return false;
    }
    state = state.copyWith(pondCoopRewardClaimedToday: true);
    await ref.read(animalHabitatProvider.notifier).addXp(150);
    AccessibilityAnnouncementService.announce(
      'Golden Family Pond Bloom claimed! Awarded +150 cooperative sanctuary XP.',
    );
    return true;
  }

  /// Hydrates saved profiles and hashed Guardian PIN safely from SharedPreferences.
  Future<void> loadProfiles() async {
    if (_hasUserMutation) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted || _hasUserMutation) return;

      final rawMembers = prefs.getString(_membersPrefsKey);
      List<FamilyMemberProfile> loadedMembers = const [_defaultPrimaryProfile];
      if (rawMembers != null && rawMembers.isNotEmpty) {
        final decoded = jsonDecode(rawMembers) as List<dynamic>;
        final parsed = decoded
            .map(
              (item) =>
                  FamilyMemberProfile.fromMap(item as Map<String, dynamic>),
            )
            .toList();
        if (parsed.isNotEmpty) {
          loadedMembers = parsed;
        }
      }

      final savedActiveId = prefs.getString(_activeProfilePrefsKey);
      final activeId =
          loadedMembers.any((m) => m.id == savedActiveId)
              ? savedActiveId!
              : loadedMembers.first.id;
      final pinHash = prefs.getString(_pinHashPrefsKey);

      state = state.copyWith(
        members: List.unmodifiable(loadedMembers),
        activeProfileId: activeId,
        guardianPinHash: pinHash,
        isGuardianUnlocked: false,
        clearError: true,
      );

      final active = state.activeProfile;
      final repo = ref.read(hydrationRepositoryProvider);
      if (repo is LocalHydrationRepository) {
        repo.setActiveProfilePrefix(
          active.id == 'primary' ? '' : active.storageKeyPrefix,
        );
      }
    } catch (_) {
      // Fall back cleanly to primary adult profile if storage is empty/mocked.
    }
  }

  Future<void> _persistState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _membersPrefsKey,
        jsonEncode(state.members.map((m) => m.toMap()).toList()),
      );
      await prefs.setString(_activeProfilePrefsKey, state.activeProfileId);
      if (state.guardianPinHash != null) {
        await prefs.setString(_pinHashPrefsKey, state.guardianPinHash!);
      } else {
        await prefs.remove(_pinHashPrefsKey);
      }
    } catch (_) {}
  }

  /// Configures or updates a 4–6 digit salted SHA-256 Guardian PIN.
  Future<bool> setGuardianPin(String newPin, {String? currentPin}) async {
    _hasUserMutation = true;
    if (state.hasGuardianPin && !state.isGuardianUnlocked) {
      if (currentPin == null || !verifyGuardianPin(currentPin)) {
        state = state.copyWith(
          errorMessage: 'Enter current Guardian PIN before updating.',
        );
        return false;
      }
    }

    if (!GuardianPinService.isValidPinFormat(newPin)) {
      state = state.copyWith(
        errorMessage: 'Guardian PIN must be 4 to 6 numeric digits.',
      );
      return false;
    }

    final hashed = GuardianPinService.hashPin(newPin);
    state = state.copyWith(
      guardianPinHash: hashed,
      isGuardianUnlocked: true,
      failedPinAttempts: 0,
      clearLockout: true,
      clearError: true,
    );
    await _persistState();
    AccessibilityAnnouncementService.announce('Guardian PIN lock enabled.');
    return true;
  }

  /// Removes the active Guardian PIN after verifying the current PIN.
  Future<bool> clearGuardianPin(String currentPin) async {
    _hasUserMutation = true;
    if (!state.hasGuardianPin) return true;
    if (!verifyGuardianPin(currentPin)) {
      return false;
    }
    state = state.copyWith(
      clearGuardianPin: true,
      isGuardianUnlocked: false,
      failedPinAttempts: 0,
      clearLockout: true,
      clearError: true,
    );
    await _persistState();
    AccessibilityAnnouncementService.announce('Guardian PIN lock removed.');
    return true;
  }

  /// Verifies [candidatePin] against stored salted SHA-256 hash with retry cooldown.
  bool verifyGuardianPin(String candidatePin) {
    final hash = state.guardianPinHash;
    if (hash == null || hash.isEmpty) {
      state = state.copyWith(isGuardianUnlocked: true, clearError: true);
      return true;
    }
    if (_pinService.isLockedOut()) {
      state = state.copyWith(
        lockoutUntil: _pinService.lockoutUntil,
        errorMessage: 'Too many incorrect PIN tries. Wait 30 seconds.',
      );
      return false;
    }
    final ok = _pinService.verifyPin(candidatePin, hash);
    if (ok) {
      state = state.copyWith(
        isGuardianUnlocked: true,
        failedPinAttempts: 0,
        clearLockout: true,
        clearError: true,
      );
      return true;
    }

    final remaining =
        GuardianPinService.maxFailedAttempts - _pinService.failedAttempts;
    state = state.copyWith(
      isGuardianUnlocked: false,
      failedPinAttempts: _pinService.failedAttempts,
      lockoutUntil: _pinService.lockoutUntil,
      errorMessage: remaining > 0
          ? 'Incorrect Guardian PIN ($remaining attempts remaining).'
          : 'Too many incorrect PIN tries. Locked for 30 seconds.',
    );
    return false;
  }

  /// Adds a household profile computed via scientific age-cohort hydration formulas.
  Future<FamilyMemberProfile?> addFamilyMember({
    required String displayName,
    required FamilyAgeGroup ageGroup,
    double? weightKg,
    String activeSpeciesId = 'red_panda',
    int avatarAccentHex = 0xFF00E5FF,
  }) async {
    _hasUserMutation = true;
    final cleanName = SecuritySanitizationService.sanitizePromptInput(
      displayName,
      maxLength: 36,
    );
    if (cleanName.isEmpty) {
      state = state.copyWith(errorMessage: 'Display name cannot be empty.');
      return null;
    }

    final computedMl = ageGroup.calculateDailyTargetMl(weightKg: weightKg);
    final id =
        '${ageGroup.name}_${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';

    final member = FamilyMemberProfile(
      id: id,
      displayName: cleanName,
      ageGroup: ageGroup,
      dailyTargetMl: computedMl,
      activeSpeciesId: activeSpeciesId,
      avatarAccentHex: avatarAccentHex,
      isLocalOnly: ageGroup == FamilyAgeGroup.kid,
    );

    final updated = List<FamilyMemberProfile>.from(state.members)..add(member);
    state = state.copyWith(
      members: List.unmodifiable(updated),
      clearError: true,
    );
    await _persistState();
    AccessibilityAnnouncementService.announce(
      'Added ${member.displayName} (${ageGroup.label}) with ${member.dailyTargetMl} ml daily goal.',
    );
    return member;
  }

  /// Switches the active sanctuary profile and scopes local storage cleanly.
  Future<bool> switchProfile(
    String targetProfileId, {
    String? guardianPin,
  }) async {
    _hasUserMutation = true;
    if (targetProfileId == state.activeProfileId) return true;

    final targetIndex =
        state.members.indexWhere((m) => m.id == targetProfileId);
    if (targetIndex == -1) return false;

    if (state.isPinRequiredToSwitchOut) {
      if (guardianPin == null || !verifyGuardianPin(guardianPin)) {
        state = state.copyWith(
          errorMessage: state.errorMessage ??
              'Guardian PIN required to exit kid-safe sanctuary.',
        );
        return false;
      }
    }

    final target = state.members[targetIndex];
    final repo = ref.read(hydrationRepositoryProvider);
    if (repo is LocalHydrationRepository) {
      repo.setActiveProfilePrefix(
        target.id == 'primary' ? '' : target.storageKeyPrefix,
      );
    }
    await repo.setDailyBaseGoal(target.dailyTargetMl);
    if (!ref.mounted) return false;

    state = state.copyWith(
      activeProfileId: target.id,
      isGuardianUnlocked: false,
      clearError: true,
    );
    await _persistState();
    if (!ref.mounted) return false;

    await ref.read(hydrationProvider.notifier).loadToday(force: true);
    if (!ref.mounted) return false;
    await ref.read(animalHabitatProvider.notifier).loadState();
    if (!ref.mounted) return false;
    await refreshPondProgress();
    if (!ref.mounted) return false;

    AccessibilityAnnouncementService.announce(
      'Switched profile to ${target.displayName} (${target.ageGroup.label}). Daily goal ${target.dailyTargetMl} ml.',
    );
    return true;
  }
}

/// Provider for Multi-Profile Family Sanctuary & Guardian PIN security.
final familyProfilesProvider =
    NotifierProvider<FamilyProfilesNotifier, FamilyProfilesState>(() {
  return FamilyProfilesNotifier();
});
