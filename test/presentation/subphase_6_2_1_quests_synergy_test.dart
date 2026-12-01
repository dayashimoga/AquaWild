import 'package:aquawild/src/data/repositories/local_hydration_repository.dart';
import 'package:aquawild/src/domain/models/beverage_type.dart';
import 'package:aquawild/src/presentation/controllers/animal_habitat_controller.dart';
import 'package:aquawild/src/presentation/controllers/gamification_controller.dart';
import 'package:aquawild/src/presentation/controllers/hydration_controller.dart';
import 'package:aquawild/src/presentation/widgets/gamification/achievements_gallery_sheet.dart';
import 'package:aquawild/src/presentation/widgets/gamification/quests_synergy_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  group('Subphase 6.2.1: Rotating Quests, Streak Recovery, Synergy & Restoration', () {
    test('Logging diverse beverages advances rotating quests, synergy buff & conservation liters cleanly', () async {
      final repo = LocalHydrationRepository();
      final container = ProviderContainer(
        overrides: [hydrationRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      // Keep listeners active
      container.listen(gamificationProvider, (_, _) {});

      expect(
        container.read(gamificationProvider).activeSynergyBuff?.xpMultiplier,
        greaterThanOrEqualTo(1.15),
      );
      expect(
        container.read(gamificationProvider).rotatingChallenges.length,
        equals(3),
      );

      // Log Pure Water (500 ml) + Green Tea (300 ml) + Electrolyte (500 ml)
      await container.read(hydrationProvider.notifier).logDrink(
            beverage: BeverageType.pureWater,
            volumeMl: 500.0,
          );
      await container.read(hydrationProvider.notifier).logDrink(
            beverage: BeverageType.greenTea,
            volumeMl: 300.0,
          );
      await container.read(hydrationProvider.notifier).logDrink(
            beverage: BeverageType.electrolyteDrink,
            volumeMl: 500.0,
          );

      final gState = container.read(gamificationProvider);
      expect(gState.cumulativeLitersRestored, greaterThan(1.0));

      final varietyQuest = gState.rotatingChallenges
          .firstWhere((c) => c.id == 'weekly_category_variety');
      expect(varietyQuest.isCompleted, isTrue);

      final claimed = await container
          .read(gamificationProvider.notifier)
          .claimRotatingChallenge('weekly_category_variety');
      expect(claimed, isTrue);
      expect(container.read(animalHabitatProvider).userXp, greaterThanOrEqualTo(180));
    });

    test('Streak Recovery Quest restores lapsed streak and awards bonus XP safely', () async {
      final repo = LocalHydrationRepository();
      final container = ProviderContainer(
        overrides: [hydrationRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      container.read(gamificationProvider.notifier).activateRecoveryQuest(recoverableDays: 6);
      expect(
        container.read(gamificationProvider).recoveryQuest?.recoverableStreakDays,
        equals(6),
      );

      // Log 600 ml -> readies Streak Recovery Quest
      await container.read(hydrationProvider.notifier).logDrink(
            beverage: BeverageType.pureWater,
            volumeMl: 600.0,
          );
      container.read(gamificationProvider.notifier).checkProgress();

      final restored =
          await container.read(gamificationProvider.notifier).claimRecoveryQuest();
      expect(restored, isTrue);
      expect(
        container.read(gamificationProvider).recoveryQuest?.isClaimed,
        isTrue,
      );
    });

    testWidgets(
      'AchievementsGallerySheet & QuestsSynergyPanel render with zero overflow on 320px at 200% scale',
      (tester) async {
        tester.view.physicalSize = const Size(320, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final container = ProviderContainer();
        addTearDown(container.dispose);
        container
            .read(gamificationProvider.notifier)
            .activateRecoveryQuest(recoverableDays: 5);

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
                    body: AchievementsGallerySheet(),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(QuestsSynergyPanel), findsOneWidget);
        expect(find.textContaining('Sanctuary Harmony Aura'), findsOneWidget);
        expect(find.textContaining('Morning Oasis Streak Rescue'), findsOneWidget);
        expect(find.text('Rotating Daily & Weekly Quests'), findsOneWidget);
        expect(find.textContaining('Habitat Restoration'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
