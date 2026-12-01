import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/models/hydration_calibration.dart';
import 'animal_habitat_controller.dart';
import 'hydration_controller.dart';
import 'smart_reminders_controller.dart';

class OnboardingCalibrationNotifier
    extends Notifier<HydrationCalibrationProfile> {
  static const String _weightKey = 'aquawild_cal_weight_v3';
  static const String _activityKey = 'aquawild_cal_activity_v3';
  static const String _climateKey = 'aquawild_cal_climate_v3';
  static const String _vibeKey = 'aquawild_cal_vibe_v3';
  static const String _completedKey = 'aquawild_cal_completed_v3';

  bool _hasUserMutation = false;

  @override
  HydrationCalibrationProfile build() {
    Future.microtask(_load);
    return const HydrationCalibrationProfile();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted || _hasUserMutation) return;
      final w = prefs.getDouble(_weightKey);
      final actIdx = prefs.getInt(_activityKey);
      final cliIdx = prefs.getInt(_climateKey);
      final vibeIdx = prefs.getInt(_vibeKey);
      final completed = prefs.getBool(_completedKey) ?? false;

      final remindersState = ref.read(smartRemindersProvider);

      state = HydrationCalibrationProfile(
        weightKg: (w ?? 70.0).clamp(35.0, 160.0),
        activity: actIdx != null &&
                actIdx >= 0 &&
                actIdx < ActivityIntensity.values.length
            ? ActivityIntensity.values[actIdx]
            : ActivityIntensity.moderate,
        climate: cliIdx != null &&
                cliIdx >= 0 &&
                cliIdx < ClimateExposure.values.length
            ? ClimateExposure.values[cliIdx]
            : ClimateExposure.temperate,
        vibePreference: vibeIdx != null &&
                vibeIdx >= 0 &&
                vibeIdx < SanctuaryVibePreference.values.length
            ? SanctuaryVibePreference.values[vibeIdx]
            : SanctuaryVibePreference.bambooMist,
        wakeTime: remindersState.wakeTime,
        sleepTime: remindersState.sleepTime,
        hasCompletedOnboarding: completed,
      );
    } catch (_) {}
  }

  void updateWeightKg(double weightKg) {
    _hasUserMutation = true;
    state = state.copyWith(weightKg: weightKg.clamp(35.0, 160.0));
  }

  void updateActivity(ActivityIntensity activity) {
    _hasUserMutation = true;
    state = state.copyWith(activity: activity);
  }

  void updateClimate(ClimateExposure climate) {
    _hasUserMutation = true;
    state = state.copyWith(climate: climate);
  }

  void updateVibe(SanctuaryVibePreference vibe) {
    _hasUserMutation = true;
    state = state.copyWith(vibePreference: vibe);
  }

  void updateCircadianWindow({
    TimeOfDay? wakeTime,
    TimeOfDay? sleepTime,
  }) {
    _hasUserMutation = true;
    state = state.copyWith(
      wakeTime: wakeTime ?? state.wakeTime,
      sleepTime: sleepTime ?? state.sleepTime,
    );
  }

  /// Persists the calibrated profile and applies goal, matched starter animal,
  /// and circadian wake/sleep schedule in one unified commit.
  Future<void> applyCalibration() async {
    _hasUserMutation = true;
    final completedProfile = state.copyWith(hasCompletedOnboarding: true);
    state = completedProfile;

    await ref
        .read(hydrationProvider.notifier)
        .setBaseGoal(completedProfile.recommendedDailyGoalMl);
    await ref
        .read(animalHabitatProvider.notifier)
        .selectAnimal(completedProfile.matchedAnimalId);
    await ref.read(smartRemindersProvider.notifier).setCircadianWindow(
          wakeTime: completedProfile.wakeTime,
          sleepTime: completedProfile.sleepTime,
        );

    try {
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted) return;
      await prefs.setDouble(_weightKey, completedProfile.weightKg);
      await prefs.setInt(_activityKey, completedProfile.activity.index);
      await prefs.setInt(_climateKey, completedProfile.climate.index);
      await prefs.setInt(_vibeKey, completedProfile.vibePreference.index);
      await prefs.setBool(_completedKey, true);
    } catch (_) {}
  }
}

final onboardingCalibrationProvider = NotifierProvider<
    OnboardingCalibrationNotifier, HydrationCalibrationProfile>(
  OnboardingCalibrationNotifier.new,
);
