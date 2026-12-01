import 'package:aquawild/src/domain/models/beverage_type.dart';
import 'package:aquawild/src/presentation/controllers/animal_habitat_controller.dart';
import 'package:aquawild/src/presentation/controllers/beverage_preferences_controller.dart';
import 'package:aquawild/src/presentation/controllers/hydration_controller.dart';
import 'package:aquawild/src/presentation/widgets/animal_fluid/animal_fluid_habitat_view.dart';
import 'package:aquawild/src/presentation/widgets/animal_fluid/interactive_pour_sheet.dart';
import 'package:aquawild/src/presentation/widgets/beverages/quick_log_dock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Subphase 5.1.2: Fast Logging, Continuous Pour, Favorites & Undo', () {
    test('BeveragePreferencesState promotes pinned favorites uniquely', () {
      const prefs = BeveragePreferencesState(
        favoriteIds: ['pure_water', 'green_tea'],
      );
      final ordered = prefs.orderedBeverages(BeverageType.allBeverages);

      expect(ordered.length, equals(BeverageType.allBeverages.length));
      expect(ordered[0].id, equals('pure_water'));
      expect(ordered[1].id, equals('green_tea'));
    });

    test('HydrationNotifier.undoLastDrink & AnimalHabitatNotifier.deductXp revert cleanly', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await container.read(hydrationProvider.notifier).logDrink(
            beverage: BeverageType.greenTea,
            volumeMl: 300.0,
          );
      await container.read(animalHabitatProvider.notifier).addXp(30);

      expect(container.read(hydrationProvider).entries.length, equals(1));
      expect(container.read(animalHabitatProvider).userXp, equals(30));

      final undone =
          await container.read(hydrationProvider.notifier).undoLastDrink();
      await container.read(animalHabitatProvider.notifier).deductXp(30);
      await container.read(animalHabitatProvider.notifier).deductXp(100);

      expect(undone?.beverageId, equals('green_tea'));
      expect(container.read(hydrationProvider).entries, isEmpty);
      expect(container.read(hydrationProvider).goal.totalConsumedMl, equals(0.0));
      expect(container.read(animalHabitatProvider).userXp, equals(0));
    });

    testWidgets(
      'QuickLogDock 1-tap logs drink with Undo toast, blocks rapid double-tap, and supports favorite pinning',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: Scaffold(
                body: Padding(
                  padding: EdgeInsets.all(16),
                  child: QuickLogDock(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tap Pure once -> should log 250 ml & 25 XP and open Undo SnackBar
        await tester.tap(find.text('Pure'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        // Accidental immediate second tap (<300ms) -> guarded, still 1 entry
        await tester.tap(find.text('Pure'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(container.read(hydrationProvider).entries.length, equals(1));
        expect(container.read(animalHabitatProvider).userXp, equals(25));
        expect(find.text('UNDO'), findsOneWidget);

        // Tap UNDO -> reverts both entry and XP
        await tester.tap(find.text('UNDO'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(container.read(hydrationProvider).entries, isEmpty);
        expect(container.read(animalHabitatProvider).userXp, equals(0));

        // Long-press Sencha Green Tea card to pin to favorites
        await tester.longPress(find.text('Sencha'));
        await tester.pumpAndSettle();

        expect(
          container.read(beveragePreferencesProvider).isFavorite('green_tea'),
          isTrue,
        );
        expect(find.textContaining('Pinned'), findsOneWidget);
      },
    );

    testWidgets(
      'AnimalFluidHabitatView supports long-press continuous pour with live overlay and Undo toast',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: AnimalFluidHabitatView(),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));

        final vesselFinder = find.byKey(const Key('animal_fluid_vessel_gesture'));
        final center = tester.getCenter(vesselFinder);

        final gesture = await tester.startGesture(center);
        // Step past long press timeout (500ms) in small ticks so frame loop accumulates ml
        for (int i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        await tester.pump();

        expect(find.textContaining('Pouring'), findsOneWidget);

        await gesture.up();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(container.read(hydrationProvider).entries.length, equals(1));
        expect(
          container.read(hydrationProvider).goal.totalConsumedMl,
          greaterThanOrEqualTo(20.0),
        );
        expect(find.text('UNDO'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'InteractivePourSheet supports +/-25ml steppers, favorite toggle, and 200% text scaling on 320px phone without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final container = ProviderContainer();
        addTearDown(container.dispose);

        BeverageType? confirmedBev;
        double confirmedVol = 0.0;

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              home: Builder(
                builder: (context) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: const TextScaler.linear(2.0),
                  ),
                  child: Scaffold(
                    body: Align(
                      alignment: Alignment.bottomCenter,
                      child: InteractivePourSheet(
                        initialBeverage: BeverageType.greenTea,
                        onPourConfirmed: (_) {},
                        onBeveragePourConfirmed: (bev, vol) {
                          confirmedBev = bev;
                          confirmedVol = vol;
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);

        // Increase via accessible +25 ml stepper
        await tester.tap(find.byTooltip('+25 ml'));
        await tester.pumpAndSettle();

        // Pin to favorites via star action
        await tester.ensureVisible(find.byTooltip('Pin to Favorites'));
        await tester.tap(find.byTooltip('Pin to Favorites'));
        await tester.pumpAndSettle();
        expect(
          container.read(beveragePreferencesProvider).isFavorite('green_tea'),
          isTrue,
        );

        // Confirm log CTA (scrolls smoothly into view at 200% text scaling)
        await tester.ensureVisible(find.byType(ElevatedButton));
        await tester.tap(find.byType(ElevatedButton));
        await tester.pumpAndSettle();

        expect(confirmedBev?.id, equals('green_tea'));
        expect(confirmedVol, greaterThan(200.0));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
