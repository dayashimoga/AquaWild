import 'package:aquawild/src/data/repositories/local_hydration_repository.dart';
import 'package:aquawild/src/domain/models/beverage_type.dart';
import 'package:aquawild/src/presentation/controllers/hydration_controller.dart';
import 'package:aquawild/src/presentation/controllers/wildlife_rotation_controller.dart';
import 'package:aquawild/src/presentation/screens/home/responsive_home_shell.dart';
import 'package:aquawild/src/presentation/widgets/wildlife/migration_forecast_strip.dart';
import 'package:aquawild/src/presentation/widgets/wildlife/rare_sighting_celebration_modal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Subphase 4.1.2: Sanctuary Encounter Triggers, Migration Forecast & Celebration Modal', () {
    test('Milestones coalesce when jumping 0% -> 100% and prevent duplicate alerts on same day', () async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(wildlifeRotationProvider.notifier);
      final day = DateTime.utc(2026, 8, 12);
      notifier.refreshForDate(day);

      // Jumping directly to 100% triggers ONLY 100% modal while marking 25, 50, 100
      final firstEvent = await notifier.evaluateHydrationMilestone(100, timestamp: day);
      expect(firstEvent, isNotNull);
      expect(firstEvent!.milestonePercent, equals(100));

      final stateAfterJump = container.read(wildlifeRotationProvider);
      expect(stateAfterJump.triggeredMilestonesToday, containsAll([25, 50, 100]));
      expect(stateAfterJump.pendingEncounter?.milestonePercent, equals(100));

      // Re-evaluating same day must NOT fire duplicate alert
      final repeatEvent = await notifier.evaluateHydrationMilestone(100, timestamp: day);
      expect(repeatEvent, isNull);

      notifier.dismissPendingEncounter();
      expect(container.read(wildlifeRotationProvider).pendingEncounter, isNull);
    });

    testWidgets('MigrationForecastStrip renders on narrow 320px screen & opens RareSightingCelebrationModal', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: EdgeInsets.all(8.0),
                child: MigrationForecastStrip(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Migration Forecast'), findsOneWidget);
      expect(find.textContaining('Today Visiting:'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Tap first visible forecast chip via explicit accessible semantics -> opens RareSightingCelebrationModal
      final firstForecastChip = find.bySemanticsLabel(RegExp(r'forecast:')).first;
      await tester.ensureVisible(firstForecastChip);
      await tester.tap(firstForecastChip);
      await tester.pumpAndSettle();

      expect(find.byType(RareSightingCelebrationModal), findsOneWidget);
      expect(find.text('SANCTUARY FIELD NOTE'), findsOneWidget);
      expect(find.text('Collect & Continue'), findsOneWidget);

      await tester.ensureVisible(find.text('Collect & Continue'));
      await tester.tap(find.text('Collect & Continue'));
      await tester.pumpAndSettle();
      expect(find.byType(RareSightingCelebrationModal), findsNothing);
    });

    testWidgets('Logging hydration >= 25% in ResponsiveHomeShell auto-triggers RareSightingCelebrationModal', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = LocalHydrationRepository();
      final container = ProviderContainer(
        overrides: [
          hydrationRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: ResponsiveHomeShell(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      // Log 750ml pure water (30% of 2500ml -> crosses 25% milestone)
      await container.read(hydrationProvider.notifier).logDrink(
            beverage: BeverageType.pureWater,
            volumeMl: 750,
          );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(RareSightingCelebrationModal), findsOneWidget);
      expect(find.textContaining('25% Morning Ripple'), findsOneWidget);

      await tester.ensureVisible(find.text('Collect & Continue'));
      await tester.tap(find.text('Collect & Continue'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(container.read(wildlifeRotationProvider).pendingEncounter, isNull);
    });
  });
}
