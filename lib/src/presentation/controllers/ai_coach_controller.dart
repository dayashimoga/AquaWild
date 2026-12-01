import 'dart:async';
import 'package:aquawild/src/core/services/accessibility_announcement_service.dart';
import 'package:aquawild/src/core/services/ai_coach_service.dart';
import 'package:aquawild/src/domain/models/ai_recommendation.dart';
import 'package:aquawild/src/presentation/controllers/animal_habitat_controller.dart';
import 'package:aquawild/src/presentation/controllers/family_profiles_controller.dart';
import 'package:aquawild/src/presentation/controllers/gamification_controller.dart';
import 'package:aquawild/src/presentation/controllers/hydration_controller.dart';
import 'package:aquawild/src/presentation/controllers/weather_activity_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// State of the OpenAI-compatible AI Hydration Coach.
class AiCoachState {
  final bool isLoading;
  final AiRecommendation? recommendation;
  final String? apiKey;
  final String customEndpoint;
  final String selectedModel;
  final String? errorMessage;
  final bool proactiveBannerDismissed;

  const AiCoachState({
    this.isLoading = false,
    this.recommendation,
    this.apiKey,
    this.customEndpoint = 'https://api.openai.com/v1',
    this.selectedModel = 'gpt-4o-mini',
    this.errorMessage,
    this.proactiveBannerDismissed = false,
  });

  AiCoachState copyWith({
    bool? isLoading,
    AiRecommendation? recommendation,
    String? apiKey,
    String? customEndpoint,
    String? selectedModel,
    String? errorMessage,
    bool? proactiveBannerDismissed,
  }) {
    return AiCoachState(
      isLoading: isLoading ?? this.isLoading,
      recommendation: recommendation ?? this.recommendation,
      apiKey: apiKey ?? this.apiKey,
      customEndpoint: customEndpoint ?? this.customEndpoint,
      selectedModel: selectedModel ?? this.selectedModel,
      errorMessage: errorMessage,
      proactiveBannerDismissed:
          proactiveBannerDismissed ?? this.proactiveBannerDismissed,
    );
  }
}

/// Riverpod 3 Notifier managing intelligent AI hydration advice.
class AiCoachNotifier extends Notifier<AiCoachState> {
  AiCoachService? _service;

  @override
  AiCoachState build() {
    _service = AiCoachService();

    // Listen reactively to hydration state mutations (drink logged, removed, or goal changed)
    ref.listen<HydrationState>(hydrationProvider, (previous, next) {
      if (previous == null ||
          previous.goal.netHydrationMl != next.goal.netHydrationMl ||
          previous.entries.length != next.entries.length ||
          previous.goal.baseGoalMl != next.goal.baseGoalMl) {
        unawaited(refreshAdvice());
      }
    });

    // Listen reactively to active companion switches
    ref.listen<AnimalHabitatState>(animalHabitatProvider, (previous, next) {
      if (previous?.activeAnimal.id != next.activeAnimal.id) {
        unawaited(refreshAdvice());
      }
    });

    // Listen reactively to weather & workout activity target adjustments
    ref.listen<WeatherActivityState>(weatherActivityNotifierProvider,
        (previous, next) {
      if (previous?.dynamicTargetMl != next.dynamicTargetMl ||
          previous?.activities.length != next.activities.length) {
        unawaited(refreshAdvice());
      }
    });

    // Auto-fetch initial advice on startup unless already hydrated
    Future.microtask(() {
      if (!ref.mounted || state.recommendation != null) return;
      unawaited(refreshAdvice());
    });
    return const AiCoachState();
  }

  AiCoachService get service {
    return _service ??= AiCoachService(
      endpointUrl: state.customEndpoint,
      apiKey: state.apiKey,
      modelName: state.selectedModel,
    );
  }

  /// Dismisses the inline proactive prompt banner for the current session.
  void dismissProactiveBanner() {
    state = state.copyWith(proactiveBannerDismissed: true);
  }

  /// Accepts the recommended smart beverage swap, logging the healthier drink immediately.
  Future<bool> acceptBeverageSwap({double volumeMl = 250.0}) async {
    final swap = state.recommendation?.beverageSwap;
    if (swap == null) return false;
    final targetBeverage = swap.toBeverage;
    final logged = await ref.read(hydrationProvider.notifier).logDrink(
          beverage: targetBeverage,
          volumeMl: volumeMl,
          notes: 'Smart AI Swap from ${swap.fromBeverage.name}',
        );
    if (logged == null || !ref.mounted) return false;
    unawaited(
      ref.read(animalHabitatProvider.notifier).addXp(
            (volumeMl / 10).round() + 10,
          ),
    );
    AccessibilityAnnouncementService.announce(
      'Applied smart swap to ${targetBeverage.name} (${volumeMl.toInt()} ml). +${swap.netGainPercent}% hydration yield.',
    );
    return true;
  }

  /// Update custom LLM provider configuration.
  void updateConfig({
    String? apiKey,
    String? customEndpoint,
    String? selectedModel,
  }) {
    final newEndpoint = customEndpoint ?? state.customEndpoint;
    final newKey = apiKey ?? state.apiKey;
    final newModel = selectedModel ?? state.selectedModel;

    _service = AiCoachService(
      endpointUrl: newEndpoint,
      apiKey: newKey,
      modelName: newModel,
    );

    state = state.copyWith(
      apiKey: newKey,
      customEndpoint: newEndpoint,
      selectedModel: newModel,
      proactiveBannerDismissed: false,
    );

    unawaited(refreshAdvice());
  }

  /// Fetches real-time personalized hydration guidance.
  Future<void> refreshAdvice({DateTime? evaluationTime}) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    final hydrationState = ref.read(hydrationProvider);
    final habitatState = ref.read(animalHabitatProvider);
    final weatherState = ref.read(weatherActivityNotifierProvider);
    final streakDays = ref.read(gamificationProvider).streak.currentStreakDays;
    final allowExternalPrompts =
        ref.read(familyProfilesProvider).activeProfile.ageGroup.allowExternalLlmPrompts;

    try {
      final advice = allowExternalPrompts
          ? await service.getHydrationAdvice(
              companion: habitatState.activeAnimal,
              currentIntakeMl: hydrationState.goal.netHydrationMl,
              targetGoalMl: weatherState.dynamicTargetMl,
              recentEntries: hydrationState.entries,
              weather: weatherState.currentWeather,
              todayActivities: weatherState.activities,
              evaluationTime: evaluationTime,
              streakDays: streakDays,
            )
          : service.generateOfflineHeuristicRecommendation(
              companion: habitatState.activeAnimal,
              currentIntakeMl: hydrationState.goal.netHydrationMl,
              targetGoalMl: weatherState.dynamicTargetMl,
              recentEntries: hydrationState.entries,
              weather: weatherState.currentWeather,
              todayActivities: weatherState.activities,
              evaluationTime: evaluationTime,
              streakDays: streakDays,
            );

      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        recommendation: advice,
        proactiveBannerDismissed: false,
      );
    } catch (_) {
      if (!ref.mounted) return;
      final fallback = service.generateOfflineHeuristicRecommendation(
        companion: habitatState.activeAnimal,
        currentIntakeMl: hydrationState.goal.netHydrationMl,
        targetGoalMl: weatherState.dynamicTargetMl,
        recentEntries: hydrationState.entries,
        weather: weatherState.currentWeather,
        todayActivities: weatherState.activities,
        evaluationTime: evaluationTime,
        streakDays: streakDays,
      );

      state = state.copyWith(
        isLoading: false,
        recommendation: fallback,
        errorMessage: 'Offline mode active: Using clinical heuristic engine',
        proactiveBannerDismissed: false,
      );
    }
  }
}

/// Provider for the AI Hydration Coach.
final aiCoachNotifierProvider =
    NotifierProvider<AiCoachNotifier, AiCoachState>(() {
  return AiCoachNotifier();
});

/// Alias provider for AI Coach
final aiCoachProvider = aiCoachNotifierProvider;
