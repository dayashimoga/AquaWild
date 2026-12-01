import 'dart:convert';
import 'package:aquawild/src/core/services/ai_coach_service.dart';
import 'package:aquawild/src/data/repositories/local_hydration_repository.dart';
import 'package:aquawild/src/domain/models/activity_session.dart';
import 'package:aquawild/src/domain/models/ai_recommendation.dart';
import 'package:aquawild/src/domain/models/beverage_type.dart';
import 'package:aquawild/src/domain/models/exotic_animal.dart';
import 'package:aquawild/src/domain/models/hydration_entry.dart';
import 'package:aquawild/src/domain/models/weather_condition.dart';
import 'package:aquawild/src/presentation/controllers/ai_coach_controller.dart';
import 'package:aquawild/src/presentation/controllers/hydration_controller.dart';
import 'package:aquawild/src/presentation/widgets/ai/ai_coach_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  group('Subphase 6.2.2: Proactive Context-Aware AI Coach & Edge Fallback', () {
    test('Morning Briefing triggers with circadian cue and streak note between 05:00-10:00', () {
      final service = AiCoachService();
      final companion = ExoticAnimal.allAnimals.first;

      final advice = service.generateOfflineHeuristicRecommendation(
        companion: companion,
        currentIntakeMl: 100.0,
        targetGoalMl: 2500.0,
        recentEntries: const [],
        weather: WeatherCondition.standard,
        todayActivities: const [],
        evaluationTime: DateTime(2026, 12, 1, 7, 30),
        streakDays: 6,
      );

      expect(advice.scenario, equals(CoachScenarioKind.morningBriefing));
      expect(advice.suggestedBeverageId, equals('lemon_water'));
      expect(advice.recommendedIntakeMl, equals(400));
      expect(advice.companionMessage, contains('Good morning!'));
      expect(advice.companionMessage, contains('6d streak'));
      expect(advice.proactivePrompt, contains('Morning Briefing'));
    });

    test('Workout recovery triggers high-urgency electrolyte prompt after intense activity', () {
      final service = AiCoachService();
      final companion = ExoticAnimal.allAnimals.first;

      final advice = service.generateOfflineHeuristicRecommendation(
        companion: companion,
        currentIntakeMl: 900.0,
        targetGoalMl: 2800.0,
        recentEntries: const [],
        weather: WeatherCondition.standard,
        todayActivities: [
          ActivitySession(
            activityType: ActivityType.running,
            durationMinutes: 40,
            intensity: ActivityIntensity.high,
          ),
        ],
        evaluationTime: DateTime(2026, 12, 1, 18, 0),
      );

      expect(advice.scenario, equals(CoachScenarioKind.workoutRecovery));
      expect(advice.electrolyteFocus, isTrue);
      expect(advice.suggestedBeverageId, equals('electrolyte_drink'));
      expect(advice.proactivePrompt, contains('Workout Recovery'));
    });

    test('Smart Beverage Swap detects multiple coffees and acceptBeverageSwap logs swapped drink', () async {
      final repo = LocalHydrationRepository();
      final container = ProviderContainer(
        overrides: [hydrationRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);
      container.listen(aiCoachNotifierProvider, (_, _) {});

      await container.read(hydrationProvider.notifier).logDrink(
            beverage: BeverageType.americano,
            volumeMl: 250.0,
          );
      await container.read(hydrationProvider.notifier).logDrink(
            beverage: BeverageType.espresso,
            volumeMl: 60.0,
          );
      await pumpEventQueue();

      await container
          .read(aiCoachNotifierProvider.notifier)
          .refreshAdvice(evaluationTime: DateTime(2026, 12, 1, 15, 0));

      final coachState = container.read(aiCoachNotifierProvider);
      expect(
        coachState.recommendation?.scenario,
        equals(CoachScenarioKind.beverageSwap),
      );
      expect(coachState.recommendation?.beverageSwap, isNotNull);
      expect(
        coachState.recommendation?.beverageSwap?.toBeverageId,
        equals('green_tea'),
      );

      final countBefore = container.read(hydrationProvider).entries.length;
      final swapped = await container
          .read(aiCoachNotifierProvider.notifier)
          .acceptBeverageSwap();
      expect(swapped, isTrue);

      final entriesAfter = container.read(hydrationProvider).entries;
      expect(entriesAfter.length, equals(countBefore + 1));
      expect(entriesAfter.last.beverageId, equals('green_tea'));
    });

    test('Hardened Edge client falls back on 500 error and sanitizes/clamps Edge payloads', () async {
      final failingClient = MockClient(
        (_) async => http.Response('{"error":"upstream failed"}', 500),
      );
      final edgeFallbackService = AiCoachService(
        client: failingClient,
        endpointUrl: 'https://demo.supabase.co/functions/v1/ai-hydration-coach',
      );
      final fallbackAdvice = await edgeFallbackService.getHydrationAdvice(
        companion: ExoticAnimal.allAnimals.first,
        currentIntakeMl: 1000.0,
        targetGoalMl: 2500.0,
        recentEntries: const [],
        weather: WeatherCondition.standard,
        todayActivities: const [],
        evaluationTime: DateTime(2026, 12, 1, 12, 0),
      );
      expect(fallbackAdvice.isFromOfflineHeuristic, isTrue);
      expect(fallbackAdvice.companionMessage, contains('40% of your target'));

      final clampedClient = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'headline': '<b>Hydrate</b> Now',
            'message': 'Steady sips keep balance strong.',
            'recommendedIntakeMl': 99999,
            'suggestedBeverageId': 'unknown_potion',
            'electrolyteFocus': false,
            'urgency': 'normal',
            'scenario': 'beverageSwap',
            'isFromOfflineHeuristic': false,
          }),
          200,
        ),
      );
      final sanitizedService = AiCoachService(
        client: clampedClient,
        endpointUrl: 'https://demo.supabase.co/functions/v1/ai-hydration-coach',
      );
      final edgeAdvice = await sanitizedService.getHydrationAdvice(
        companion: ExoticAnimal.allAnimals.first,
        currentIntakeMl: 500.0,
        targetGoalMl: 2500.0,
        recentEntries: <HydrationEntry>[],
        weather: WeatherCondition.standard,
        todayActivities: const [],
      );
      expect(edgeAdvice.recommendedIntakeMl, equals(1500));
      expect(edgeAdvice.suggestedBeverageId, equals('pure_water'));
      expect(edgeAdvice.headline.contains('<script>'), isFalse);
      expect(edgeAdvice.scenario, equals(CoachScenarioKind.beverageSwap));
    });

    testWidgets(
      'AiCoachSheet renders Smart Beverage Swap & scenario pill cleanly on 320px at 200% scale',
      (tester) async {
        tester.view.physicalSize = const Size(320, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final container = ProviderContainer();
        addTearDown(container.dispose);

        await container.read(hydrationProvider.notifier).logDrink(
              beverage: BeverageType.americano,
              volumeMl: 250.0,
            );
        await container.read(hydrationProvider.notifier).logDrink(
              beverage: BeverageType.espresso,
              volumeMl: 60.0,
            );
        await container
            .read(aiCoachNotifierProvider.notifier)
            .refreshAdvice(evaluationTime: DateTime(2026, 12, 1, 15, 0));

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              home: Builder(
                builder: (context) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: const TextScaler.linear(2.0),
                  ),
                  child: const Scaffold(
                    body: AiCoachSheet(),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Smart Beverage Swap'), findsOneWidget);
        expect(find.textContaining('🔄 Smart Swap:'), findsOneWidget);
        expect(find.textContaining('Apply Swap'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
