import 'dart:convert';
import '../security/security_sanitization_service.dart';
import 'package:aquawild/src/domain/models/activity_session.dart';
import 'package:aquawild/src/domain/models/ai_recommendation.dart';
import 'package:aquawild/src/domain/models/beverage_type.dart';
import 'package:aquawild/src/domain/models/exotic_animal.dart';
import 'package:aquawild/src/domain/models/hydration_entry.dart';
import 'package:aquawild/src/domain/models/weather_condition.dart';
import 'package:http/http.dart' as http;

/// OpenAI-compatible AI Hydration Coach Client with resilient offline heuristic fallback.
class AiCoachService {
  final http.Client _client;
  final String endpointUrl;
  final String? apiKey;
  final String modelName;

  AiCoachService({
    http.Client? client,
    this.endpointUrl = 'https://api.openai.com/v1',
    this.apiKey,
    this.modelName = 'gpt-4o-mini',
  }) : _client = client ?? http.Client();

  /// Whether an active remote endpoint or API key is configured.
  bool get hasValidApiKey => apiKey != null && apiKey!.trim().isNotEmpty;

  bool get _isEdgeProxyEndpoint =>
      endpointUrl.contains('functions/v1/ai-hydration-coach');

  /// Generates personalized contextual advice from the companion.
  /// If [apiKey] is absent or network fails, gracefully falls back to the deterministic heuristic engine.
  Future<AiRecommendation> getHydrationAdvice({
    required ExoticAnimal companion,
    required double currentIntakeMl,
    required double targetGoalMl,
    required List<HydrationEntry> recentEntries,
    required WeatherCondition weather,
    required List<ActivitySession> todayActivities,
    DateTime? evaluationTime,
    int streakDays = 0,
  }) async {
    if (!hasValidApiKey && !_isEdgeProxyEndpoint) {
      return generateOfflineHeuristicRecommendation(
        companion: companion,
        currentIntakeMl: currentIntakeMl,
        targetGoalMl: targetGoalMl,
        recentEntries: recentEntries,
        weather: weather,
        todayActivities: todayActivities,
        evaluationTime: evaluationTime,
        streakDays: streakDays,
      );
    }

    try {
      final sanitizedContext = _buildContextPrompt(
        companion: companion,
        currentIntakeMl: currentIntakeMl,
        targetGoalMl: targetGoalMl,
        recentEntries: recentEntries,
        weather: weather,
        todayActivities: todayActivities,
        evaluationTime: evaluationTime,
        streakDays: streakDays,
      );

      final Uri requestUri;
      final Map<String, String> headers = {'Content-Type': 'application/json'};
      final String requestBody;

      if (_isEdgeProxyEndpoint) {
        requestUri = Uri.parse(endpointUrl.trim());
        if (hasValidApiKey) {
          headers['Authorization'] = 'Bearer ${apiKey!.trim()}';
          headers['apikey'] = apiKey!.trim();
        }
        requestBody = sanitizedContext;
      } else {
        final cleanEndpoint = endpointUrl.endsWith('/')
            ? '${endpointUrl}chat/completions'
            : '$endpointUrl/chat/completions';
        requestUri = Uri.parse(cleanEndpoint);
        headers['Authorization'] = 'Bearer ${apiKey!.trim()}';
        requestBody = jsonEncode({
          'model': modelName,
          'response_format': {'type': 'json_object'},
          'messages': [
            {
              'role': 'system',
              'content': _getSystemPrompt(companion),
            },
            {
              'role': 'user',
              'content': sanitizedContext,
            },
          ],
          'temperature': 0.7,
          'max_tokens': 350,
        });
      }

      final response = await _client
          .post(requestUri, headers: headers, body: requestBody)
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final decoded =
            jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
        Map<String, dynamic>? jsonContent;

        if (_isEdgeProxyEndpoint || decoded.containsKey('headline')) {
          jsonContent = decoded;
        } else {
          final choices = decoded['choices'] as List<dynamic>?;
          if (choices != null && choices.isNotEmpty) {
            final messageObj = choices[0]['message'];
            final contentStr = messageObj?['content'] as String?;
            if (contentStr != null) {
              jsonContent = jsonDecode(contentStr) as Map<String, dynamic>;
            }
          }
        }

        if (jsonContent != null && jsonContent.containsKey('headline')) {
          return _parseSanitizedJsonResponse(
            jsonContent: jsonContent,
            companion: companion,
          );
        }
      }
    } catch (_) {
      // Graceful fallback to heuristic engine on network, timeout, or schema errors
    }

    return generateOfflineHeuristicRecommendation(
      companion: companion,
      currentIntakeMl: currentIntakeMl,
      targetGoalMl: targetGoalMl,
      recentEntries: recentEntries,
      weather: weather,
      todayActivities: todayActivities,
      evaluationTime: evaluationTime,
      streakDays: streakDays,
    );
  }

  AiRecommendation _parseSanitizedJsonResponse({
    required Map<String, dynamic> jsonContent,
    required ExoticAnimal companion,
  }) {
    final rawHeadline = SecuritySanitizationService.sanitizePromptInput(
      jsonContent['headline']?.toString() ?? 'Hydration Insight',
      maxLength: 72,
    );
    final rawMessage = SecuritySanitizationService.sanitizePromptInput(
      jsonContent['message']?.toString() ??
          'Stay hydrated to fuel your journey!',
      maxLength: 320,
    );

    final intakeRaw = (jsonContent['recommendedIntakeMl'] as num?)?.toInt() ?? 250;
    final clampedIntake = intakeRaw.clamp(50, 1500);

    final rawBeverageId =
        jsonContent['suggestedBeverageId']?.toString() ?? 'pure_water';
    final validBeverage = BeverageType.allBeverages.any(
      (b) => b.id == rawBeverageId,
    );
    final safeBeverageId = validBeverage ? rawBeverageId : 'pure_water';

    final rawScenario = jsonContent['scenario']?.toString();
    final scenario = CoachScenarioKind.values.firstWhere(
      (s) => s.name == rawScenario,
      orElse: () => CoachScenarioKind.steadyRhythm,
    );

    BeverageSwapSuggestion? swap;
    final rawSwap = jsonContent['beverageSwap'];
    if (rawSwap is Map<String, dynamic>) {
      final parsedSwap = BeverageSwapSuggestion.fromJson(rawSwap);
      final validTo = BeverageType.allBeverages.any(
        (b) => b.id == parsedSwap.toBeverageId,
      );
      if (validTo) {
        swap = BeverageSwapSuggestion(
          fromBeverageId: parsedSwap.fromBeverageId,
          toBeverageId: parsedSwap.toBeverageId,
          rationale: SecuritySanitizationService.sanitizePromptInput(
            parsedSwap.rationale,
            maxLength: 140,
          ),
          netGainPercent: parsedSwap.netGainPercent.clamp(1, 80),
          caffeineSavedMg: parsedSwap.caffeineSavedMg.clamp(0, 300),
        );
      }
    }

    return AiRecommendation(
      companionId: companion.id,
      companionName: companion.name,
      headline: rawHeadline.isEmpty ? 'Hydration Insight' : rawHeadline,
      message: rawMessage.isEmpty
          ? 'Stay hydrated to fuel your journey!'
          : rawMessage,
      recommendedIntakeMl: clampedIntake,
      suggestedBeverageId: safeBeverageId,
      electrolyteFocus: jsonContent['electrolyteFocus'] as bool? ?? false,
      urgency: _parseUrgency(jsonContent['urgency'] as String?),
      reasoningTags: (jsonContent['reasoningTags'] as List<dynamic>?)
              ?.take(4)
              .map(
                (e) => SecuritySanitizationService.sanitizePromptInput(
                  e.toString(),
                  maxLength: 28,
                ),
              )
              .where((e) => e.isNotEmpty)
              .toList() ??
          ['AI Coach', companion.name],
      isFromOfflineHeuristic:
          jsonContent['isFromOfflineHeuristic'] as bool? ?? false,
      scenario: scenario,
      beverageSwap: swap,
    );
  }

  /// Evaluates whether the user's recent logs qualify for a smart healthy beverage swap.
  BeverageSwapSuggestion? detectSmartBeverageSwap(
    List<HydrationEntry> recentEntries,
    int hour,
  ) {
    final coffeeEntries = recentEntries.where(
      (e) =>
          e.beverage.category == BeverageCategory.coffee ||
          e.beverage.id == 'espresso' ||
          e.beverage.id == 'black_coffee',
    );
    if (coffeeEntries.length >= 2 || (coffeeEntries.isNotEmpty && hour >= 14)) {
      final latestCoffee = coffeeEntries.last.beverage;
      final swapToId = hour >= 16 ? 'herbal_tea' : 'green_tea';
      return BeverageSwapSuggestion(
        fromBeverageId: latestCoffee.id,
        toBeverageId: swapToId,
        rationale: hour >= 16
            ? 'Protects deep sleep onset while yielding +20% net hydration.'
            : 'Cuts caffeine crash risk while lifting net hydration by +18%.',
        netGainPercent: hour >= 16 ? 20 : 18,
        caffeineSavedMg: (latestCoffee.caffeineMgPer100ml * 2.5).round(),
      );
    }

    final juiceEntries = recentEntries.where(
      (e) => e.beverage.category == BeverageCategory.juice,
    );
    if (juiceEntries.length >= 2) {
      return const BeverageSwapSuggestion(
        fromBeverageId: 'fresh_orange_juice',
        toBeverageId: 'sparkling_water',
        rationale: 'Refreshes palate with zero added sugar & +11% hydration yield.',
        netGainPercent: 11,
        caffeineSavedMg: 0,
      );
    }
    return null;
  }

  /// Deterministic clinical & motivational heuristic rule system.
  AiRecommendation generateOfflineHeuristicRecommendation({
    required ExoticAnimal companion,
    required double currentIntakeMl,
    required double targetGoalMl,
    required List<HydrationEntry> recentEntries,
    required WeatherCondition weather,
    required List<ActivitySession> todayActivities,
    DateTime? evaluationTime,
    int streakDays = 0,
  }) {
    final deficitMl = targetGoalMl - currentIntakeMl;
    final progressPercent = (currentIntakeMl / (targetGoalMl > 0 ? targetGoalMl : 1.0)) * 100.0;
    final now = evaluationTime ?? DateTime.now();
    final hour = now.hour;
    final smartSwap = detectSmartBeverageSwap(recentEntries, hour);

    // 1. Critical Post-Workout / High Activity Rule
    if (todayActivities.isNotEmpty) {
      final totalSweatLoss = todayActivities.fold<int>(
        0,
        (sum, a) => sum + a.estimatedSweatLossMl,
      );
      if (totalSweatLoss > 300) {
        return AiRecommendation(
          companionId: companion.id,
          companionName: companion.name,
          headline: 'Electrolyte Restoration Active',
          message:
              '${companion.name} noticed your intense workout session! Perspiration drained roughly ${totalSweatLoss}ml with vital electrolytes. Sip a cool coconut water or electrolyte blend to restore cellular equilibrium.',
          recommendedIntakeMl: 350,
          suggestedBeverageId: 'electrolyte_drink',
          electrolyteFocus: true,
          urgency: RecommendationUrgency.high,
          reasoningTags: ['Post-Workout', 'Electrolytes', '${totalSweatLoss}ml Sweat Loss'],
          isFromOfflineHeuristic: true,
          scenario: CoachScenarioKind.workoutRecovery,
          beverageSwap: smartSwap,
          proactivePrompt:
              'Workout Recovery: Replenish ${totalSweatLoss}ml sweat loss with 350ml Electrolytes.',
        );
      }
    }

    // 2. High Heat / Muggy Weather Rule
    if (weather.temperatureCelsius > 28.0 || weather.heatIndexCelsius > 30.0) {
      return AiRecommendation(
        companionId: companion.id,
        companionName: companion.name,
        headline: 'Heat Index Hydration Shield',
        message:
            'Ambient temperatures at ${weather.cityName} have climbed to ${weather.temperatureCelsius.toStringAsFixed(1)}°C (${weather.description}). Your skin loses water through insensible perspiration. Take regular small sips!',
        recommendedIntakeMl: 300,
        suggestedBeverageId: 'pure_water',
        electrolyteFocus: weather.temperatureCelsius > 32.0,
        urgency: RecommendationUrgency.high,
        reasoningTags: ['Heatwave Compensation', '${weather.temperatureCelsius.toStringAsFixed(0)}°C Ambient', 'Cellular Defense'],
        isFromOfflineHeuristic: true,
        scenario: CoachScenarioKind.heatDefense,
        beverageSwap: smartSwap,
        proactivePrompt:
            'Heat Shield Active (${weather.temperatureCelsius.toStringAsFixed(0)}°C): +300ml chilled pure water recommended.',
      );
    }

    // 3. Morning Kickstart Rule (05:00 - 10:00)
    if (hour >= 5 && hour < 10 && currentIntakeMl < 500) {
      final streakNote = streakDays >= 2
          ? ' Protect your ${streakDays}d streak right away!'
          : '';
      return AiRecommendation(
        companionId: companion.id,
        companionName: companion.name,
        headline: 'Morning Metabolism Awakening',
        message:
            'Good morning! After 7-8 hours of sleep respiration, your blood volume is naturally slightly concentrated.$streakNote ${companion.name} recommends 400ml of fresh room-temperature water to activate circulation and digestion.',
        recommendedIntakeMl: 400,
        suggestedBeverageId: 'lemon_water',
        electrolyteFocus: false,
        urgency: RecommendationUrgency.normal,
        reasoningTags: ['Circadian Wakeup', 'Digestive Kickstart', 'Zero Overnight Deficit'],
        isFromOfflineHeuristic: true,
        scenario: CoachScenarioKind.morningBriefing,
        proactivePrompt:
            'Morning Briefing: 400ml Lemon Water kickstarts circulation & overnight recovery.',
      );
    }

    // 4. Smart Beverage Swap & Afternoon Caffeine Balancing Rule
    if (smartSwap != null && deficitMl > 0) {
      final targetBev = smartSwap.toBeverage;
      return AiRecommendation(
        companionId: companion.id,
        companionName: companion.name,
        headline: 'Smart Swap: ${targetBev.name}',
        message:
            'You are currently at ${progressPercent.toStringAsFixed(0)}% of your target with ${deficitMl.round()}ml remaining. ${smartSwap.rationale} Swap your next cup with 250ml of ${targetBev.name}.',
        recommendedIntakeMl: 250,
        suggestedBeverageId: smartSwap.toBeverageId,
        electrolyteFocus: false,
        urgency: RecommendationUrgency.normal,
        reasoningTags: [
          'Beverage Swap',
          '+${smartSwap.netGainPercent}% Hydration Yield',
          if (smartSwap.caffeineSavedMg > 0) '-${smartSwap.caffeineSavedMg}mg Caffeine',
        ],
        isFromOfflineHeuristic: true,
        scenario: CoachScenarioKind.beverageSwap,
        beverageSwap: smartSwap,
        proactivePrompt:
            'Smart Swap: Trade ${smartSwap.fromBeverage.name} for ${targetBev.name} (+${smartSwap.netGainPercent}% yield).',
      );
    }

    // 5. Afternoon Slump / Single Coffee Check (13:00 - 17:00)
    if (hour >= 13 && hour < 17) {
      final hasRecentCoffee = recentEntries.any(
        (e) => e.beverage.id == 'espresso' || e.beverage.id == 'black_coffee',
      );
      if (hasRecentCoffee) {
        return AiRecommendation(
          companionId: companion.id,
          companionName: companion.name,
          headline: 'Caffeine Diuretic Balancing',
          message:
              'Enjoying afternoon coffee? Caffeine transiently increases glomerular filtration. Sip a glass of water alongside your brew to keep your fluid reserves optimal.',
          recommendedIntakeMl: 250,
          suggestedBeverageId: 'pure_water',
          electrolyteFocus: false,
          urgency: RecommendationUrgency.normal,
          reasoningTags: ['Afternoon Focus', 'Caffeine Buffer', 'Sustained Vitality'],
          isFromOfflineHeuristic: true,
          scenario: CoachScenarioKind.beverageSwap,
        );
      }
    }

    // 6. Goal Achieved / Habitat Celebration Rule
    if (deficitMl <= 0) {
      return AiRecommendation(
        companionId: companion.id,
        companionName: companion.name,
        headline: 'Hydration Target Conquered! 🎉',
        message:
            'Magnificent work! You have reached ${progressPercent.toStringAsFixed(0)}% of your daily hydration goal. ${companion.name} is swimming happily in a flourishing crystal habitat. Rest easy with light herbal tea.',
        recommendedIntakeMl: 150,
        suggestedBeverageId: 'herbal_tea',
        electrolyteFocus: false,
        urgency: RecommendationUrgency.low,
        reasoningTags: ['Goal Complete', 'Habitat Thriving', 'Evening Relaxation'],
        isFromOfflineHeuristic: true,
        scenario: CoachScenarioKind.goalComplete,
      );
    }

    // 7. Default Steady Hydration Companion Guidance
    return AiRecommendation(
      companionId: companion.id,
      companionName: companion.name,
      headline: 'Rhythmic Hydration Rhythm',
      message:
          'You are currently at ${progressPercent.toStringAsFixed(0)}% of your target with ${deficitMl.round()}ml remaining. Keep your momentum steady with a crisp 250ml pour.',
      recommendedIntakeMl: 250,
      suggestedBeverageId: 'pure_water',
      electrolyteFocus: false,
      urgency: RecommendationUrgency.normal,
      reasoningTags: ['Steady Pace', '${deficitMl.round()}ml Remaining', companion.name],
      isFromOfflineHeuristic: true,
      scenario: CoachScenarioKind.steadyRhythm,
    );
  }

  String _getSystemPrompt(ExoticAnimal companion) {
    return '''
You are ${companion.name}, a sentient hydration companion (${companion.name} the ${companion.species}) in the AquaWild ecosystem.
Your role: Provide concise, medically sound, and delightful hydration guidance.
Respond ONLY with a valid JSON object matching this schema:
{
  "headline": "Short punchy title (max 5 words)",
  "message": "Warm, inspiring 2-sentence advice tailored to the user's weather, activity, and companion persona",
  "recommendedIntakeMl": 250,
  "suggestedBeverageId": "pure_water",
  "electrolyteFocus": false,
  "urgency": "normal",
  "scenario": "steadyRhythm",
  "reasoningTags": ["Tag 1", "Tag 2"]
}
Available urgency values: "low", "normal", "high", "immediate".
Available scenario values: "morningBriefing", "workoutRecovery", "beverageSwap", "heatDefense", "goalComplete", "steadyRhythm".
Valid beverage IDs: pure_water, sparkling_water, coconut_water, green_tea, herbal_tea, black_coffee, espresso, fresh_orange_juice, electrolyte_drink, kombucha, milk_whole, almond_milk, bone_broth, lemon_water, matcha_latte, protein_shake.
''';
  }

  String _buildContextPrompt({
    required ExoticAnimal companion,
    required double currentIntakeMl,
    required double targetGoalMl,
    required List<HydrationEntry> recentEntries,
    required WeatherCondition weather,
    required List<ActivitySession> todayActivities,
    DateTime? evaluationTime,
    int streakDays = 0,
  }) {
    final now = evaluationTime ?? DateTime.now();
    return jsonEncode({
      'companion': {
        'id': companion.id,
        'name': companion.name,
        'species': companion.species,
        'personality': companion.description,
      },
      'status': {
        'currentIntakeMl': currentIntakeMl.round(),
        'targetGoalMl': targetGoalMl.round(),
        'percentage': ((currentIntakeMl / (targetGoalMl > 0 ? targetGoalMl : 1)) * 100).round(),
        'entriesCountToday': recentEntries.length,
        'localHour': now.hour,
        'streakDays': streakDays,
      },
      'weather': {
        'temperatureC': weather.temperatureCelsius,
        'humidity': weather.humidityPercentage,
        'uvIndex': weather.uvIndex,
        'condition': SecuritySanitizationService.sanitizePromptInput(weather.description, maxLength: 80),
        'city': SecuritySanitizationService.sanitizePromptInput(weather.cityName, maxLength: 60),
      },
      'activities': todayActivities
          .map((a) => {
                'type': a.activityType.name,
                'durationMinutes': a.durationMinutes,
                'calories': a.caloriesBurned,
                'sweatLossMl': a.estimatedSweatLossMl,
              })
          .toList(),
    });
  }

  RecommendationUrgency _parseUrgency(String? val) {
    if (val == null) return RecommendationUrgency.normal;
    switch (val.toLowerCase()) {
      case 'low':
        return RecommendationUrgency.low;
      case 'high':
        return RecommendationUrgency.high;
      case 'immediate':
      case 'critical':
        return RecommendationUrgency.immediate;
      default:
        return RecommendationUrgency.normal;
    }
  }
}
