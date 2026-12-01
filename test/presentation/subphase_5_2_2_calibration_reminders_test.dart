import 'package:aquawild/src/domain/models/hydration_calibration.dart';
import 'package:aquawild/src/presentation/controllers/animal_habitat_controller.dart';
import 'package:aquawild/src/presentation/controllers/hydration_controller.dart';
import 'package:aquawild/src/presentation/controllers/onboarding_calibration_controller.dart';
import 'package:aquawild/src/presentation/controllers/smart_reminders_controller.dart';
import 'package:aquawild/src/presentation/screens/launch/launch_screen.dart';
import 'package:aquawild/src/presentation/widgets/onboarding/hydration_calibration_sheet.dart';
import 'package:aquawild/src/presentation/widgets/reminders/smart_reminders_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Subphase 5.2.2: Onboarding Calibration & Circadian Reminders Studio', () {
    test('HydrationCalibrationProfile calculates 35ml/kg + activity + climate goal accurately', () {
      const defaultProfile = HydrationCalibrationProfile(
        weightKg: 70.0,
        activity: ActivityIntensity.moderate,
        climate: ClimateExposure.temperate,
      );
      expect(defaultProfile.recommendedDailyGoalMl, equals(2950));

      const ultraProfile = HydrationCalibrationProfile(
        weightKg: 140.0,
        activity: ActivityIntensity.endurance,
        climate: ClimateExposure.tropical,
      );
      expect(ultraProfile.recommendedDailyGoalMl, equals(5500));

      const compactProfile = HydrationCalibrationProfile(
        weightKg: 35.0,
        activity: ActivityIntensity.sedentary,
        climate: ClimateExposure.cool,
      );
      expect(compactProfile.recommendedDailyGoalMl, equals(1500));
    });

    test('OnboardingCalibrationNotifier.applyCalibration updates goal, companion & circadian window', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(onboardingCalibrationProvider.notifier);
      notifier.updateWeightKg(80.0);
      notifier.updateActivity(ActivityIntensity.athlete);
      notifier.updateClimate(ClimateExposure.warm);
      notifier.updateVibe(SanctuaryVibePreference.thermalOnsen);
      notifier.updateCircadianWindow(
        wakeTime: const TimeOfDay(hour: 6, minute: 30),
        sleepTime: const TimeOfDay(hour: 22, minute: 0),
      );

      await notifier.applyCalibration();

      // 80*35 (2800) + 650 + 350 = 3800 ml
      expect(
        container.read(hydrationProvider).goal.baseGoalMl,
        equals(3800),
      );
      expect(
        container.read(animalHabitatProvider).activeAnimal.id,
        equals('capybara'),
      );
      expect(
        container.read(smartRemindersProvider).wakeTime,
        equals(const TimeOfDay(hour: 6, minute: 30)),
      );
      expect(
        container.read(onboardingCalibrationProvider).hasCompletedOnboarding,
        isTrue,
      );
    });

    testWidgets(
      'HydrationCalibrationSheet walks 3 steps cleanly on 320px phone at 200% text scale without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final container = ProviderContainer();
        addTearDown(container.dispose);
        bool completedCalled = false;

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
                    body: HydrationCalibrationSheet(
                      asFullScreen: true,
                      onCompleted: () => completedCalled = true,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Sanctuary Goal Calibration'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Step 1 -> Increase weight by 5 kg & tap Continue
        await tester.ensureVisible(find.byTooltip('Increase weight 5 kg'));
        await tester.tap(find.byTooltip('Increase weight 5 kg'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Continue'));
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        // Step 2 -> Choose Thermal Yuzu Onsen (Cappy the Capybara)
        await tester.ensureVisible(find.text('Cappy the Capybara'));
        await tester.tap(find.text('Cappy the Capybara'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Continue'));
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        // Step 3 -> Apply & Enter Sanctuary
        await tester.ensureVisible(find.text('Apply & Enter Sanctuary'));
        await tester.tap(find.text('Apply & Enter Sanctuary'));
        await tester.pumpAndSettle();

        expect(completedCalled, isTrue);
        expect(
          container.read(animalHabitatProvider).activeAnimal.id,
          equals('capybara'),
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'SmartRemindersSheet configures quiet hours, tone presets & logs reminder target with Undo toast',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: Scaffold(
                body: SmartRemindersSheet(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('🔔 Circadian Hydration Studio'), findsOneWidget);

        // Select Bird Call tone mode
        await tester.tap(find.text('Bird Call'));
        await tester.pumpAndSettle();
        expect(
          container.read(smartRemindersProvider).soundMode,
          equals(ReminderSoundMode.bioAcoustic),
        );

        // Log first reminder target volume -> verify Undo SnackBar
        await tester.tap(find.byTooltip('Log Target Volume').first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(container.read(hydrationProvider).entries.length, equals(1));
        expect(find.text('UNDO'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('LaunchScreen renders Personalize Goal & Companion launcher safely', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: LaunchScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Personalize Goal & Companion'), findsOneWidget);
      expect(find.text('Dive Into Habitat'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
