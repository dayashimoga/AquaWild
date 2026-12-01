import 'package:flutter/material.dart';

enum ActivityIntensity {
  sedentary('Sedentary', 'Desk & light movement', 0),
  moderate('Moderate', '30–45 min daily activity', 350),
  athlete('Active', '60+ min training', 650),
  endurance('Endurance', 'Heavy sweat & double sessions', 950);

  final String label;
  final String description;
  final int bonusMl;

  const ActivityIntensity(this.label, this.description, this.bonusMl);
}

enum ClimateExposure {
  cool('Cool', '< 18°C / Alpine', 0),
  temperate('Temperate', '18–24°C / Mild', 150),
  warm('Warm', '25–31°C / Sunny', 350),
  tropical('Tropical', '> 31°C / High Humidity', 550);

  final String label;
  final String subtitle;
  final int bonusMl;

  const ClimateExposure(this.label, this.subtitle, this.bonusMl);
}

enum SanctuaryVibePreference {
  bambooMist(
    'Bamboo Misty Springs',
    'Calm highland morning rhythm & leafy canopy vibe',
    'red_panda',
  ),
  thermalOnsen(
    'Thermal Yuzu Onsen',
    'Unfazed citrus warmth, zen consistency & steady sips',
    'capybara',
  ),
  bioluminescentCenote(
    'Bioluminescent Cenote',
    'Luminous night-owl flow, crisp minerals & focus',
    'axolotl',
  );

  final String label;
  final String description;
  final String matchedAnimalId;

  const SanctuaryVibePreference(
    this.label,
    this.description,
    this.matchedAnimalId,
  );
}

/// Immutable profile and scientific hydration target calculator for onboarding
/// and periodic recalibration.
class HydrationCalibrationProfile {
  final double weightKg;
  final ActivityIntensity activity;
  final ClimateExposure climate;
  final SanctuaryVibePreference vibePreference;
  final TimeOfDay wakeTime;
  final TimeOfDay sleepTime;
  final bool hasCompletedOnboarding;

  const HydrationCalibrationProfile({
    this.weightKg = 70.0,
    this.activity = ActivityIntensity.moderate,
    this.climate = ClimateExposure.temperate,
    this.vibePreference = SanctuaryVibePreference.bambooMist,
    this.wakeTime = const TimeOfDay(hour: 7, minute: 30),
    this.sleepTime = const TimeOfDay(hour: 22, minute: 30),
    this.hasCompletedOnboarding = false,
  });

  /// Clinical baseline: ~35 ml/kg + activity metabolic load + climate evaporative delta,
  /// rounded cleanly to nearest 50 ml increment within safe adult/teen bounds [1500..5500].
  int get recommendedDailyGoalMl {
    final double base = weightKg.clamp(35.0, 160.0) * 35.0;
    final double rawTotal = base + activity.bonusMl + climate.bonusMl;
    final int rounded = ((rawTotal / 50.0).round() * 50).clamp(1500, 5500);
    return rounded;
  }

  String get matchedAnimalId => vibePreference.matchedAnimalId;

  HydrationCalibrationProfile copyWith({
    double? weightKg,
    ActivityIntensity? activity,
    ClimateExposure? climate,
    SanctuaryVibePreference? vibePreference,
    TimeOfDay? wakeTime,
    TimeOfDay? sleepTime,
    bool? hasCompletedOnboarding,
  }) {
    return HydrationCalibrationProfile(
      weightKg: weightKg ?? this.weightKg,
      activity: activity ?? this.activity,
      climate: climate ?? this.climate,
      vibePreference: vibePreference ?? this.vibePreference,
      wakeTime: wakeTime ?? this.wakeTime,
      sleepTime: sleepTime ?? this.sleepTime,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
    );
  }
}
