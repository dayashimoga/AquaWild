import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:aquawild/src/core/theme/app_theme.dart';
import 'package:aquawild/src/data/repositories/local_hydration_repository.dart';
import 'package:aquawild/src/domain/models/beverage_type.dart';
import 'package:aquawild/src/domain/models/family_profile_models.dart';
import 'package:aquawild/src/domain/models/fluid_layer.dart';
import 'package:aquawild/src/domain/models/wildlife_species_v3.dart';
import 'package:aquawild/src/presentation/controllers/family_profiles_controller.dart';
import 'package:aquawild/src/presentation/controllers/hydration_controller.dart';
import 'package:aquawild/src/presentation/screens/admin/admin_portal_screen.dart';
import 'package:aquawild/src/presentation/screens/home/responsive_home_shell.dart';
import 'package:aquawild/src/presentation/widgets/animal_fluid/animal_fluid_vessel_painter.dart';
import 'package:aquawild/src/presentation/widgets/animal_fluid/wave_column_solver.dart';
import 'package:aquawild/src/presentation/widgets/family/family_profile_switcher_sheet.dart';
import 'package:aquawild/src/presentation/widgets/pool/sanctuary_avian_visitor_painter.dart';
import 'package:aquawild/src/presentation/widgets/shortcuts/aqua_wild_shortcuts_wrapper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

double _contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final lighter = math.max(la, lb);
  final darker = math.min(la, lb);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  group('Subphase 8.2.1: Accessibility, Security/RLS Gate & 120 FPS v3 Certification', () {
    test('WCAG 2.2 AA+/AAA luminance contrast ratios meet standards across all 4 core themes', () {
      for (final theme in [
        AppTheme.hydroGlassTheme,
        AppTheme.darkTheme,
        AppTheme.lightTheme,
        AppTheme.highContrastTheme,
      ]) {
        final surfaceContrast = _contrastRatio(
          theme.colorScheme.onSurface,
          theme.colorScheme.surface,
        );
        final primaryContrast = _contrastRatio(
          theme.colorScheme.onPrimary,
          theme.colorScheme.primary,
        );
        expect(surfaceContrast, greaterThanOrEqualTo(4.5));
        expect(primaryContrast, greaterThanOrEqualTo(4.5));
      }

      final aaaContrast = _contrastRatio(
        AppTheme.highContrastTheme.colorScheme.onSurface,
        AppTheme.highContrastTheme.colorScheme.surface,
      );
      expect(aaaContrast, greaterThanOrEqualTo(7.0));
    });

    testWidgets(
      'ResponsiveHomeShell renders all 4 adaptive tabs on 320px at 200% scale with zero overflow',
      (tester) async {
        tester.view.physicalSize = const Size(320, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final prefs = await SharedPreferences.getInstance();
        final repo = LocalHydrationRepository(prefs);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [hydrationRepositoryProvider.overrideWithValue(repo)],
            child: MaterialApp(
              theme: AppTheme.hydroGlassTheme,
              home: Builder(
                builder: (context) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: const TextScaler.linear(2.0),
                    disableAnimations: true,
                  ),
                  child: const ResponsiveHomeShell(),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));

        for (final label in ['Collection', 'Insights', 'Studio', 'Sanctuary']) {
          await tester.tap(find.text(label));
          await tester.pump(const Duration(milliseconds: 200));
        }

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Security Gate: AdminPortalScreen blocks Kid Profile behind Guardian PIN & Key F opens Family Switcher',
      (tester) async {
        tester.view.physicalSize = const Size(900, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final prefs = await SharedPreferences.getInstance();
        final repo = LocalHydrationRepository(prefs);
        final container = ProviderContainer(
          overrides: [hydrationRepositoryProvider.overrideWithValue(repo)],
        );
        addTearDown(container.dispose);

        final familyNotifier = container.read(familyProfilesProvider.notifier);
        await familyNotifier.setGuardianPin('2468');
        final kid = await familyNotifier.addFamilyMember(
          displayName: 'Maya',
          ageGroup: FamilyAgeGroup.kid,
        );
        await familyNotifier.switchProfile(kid!.id);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: AquaWildShortcutsWrapper(
                child: AdminPortalScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Blocked behind Guardian PIN gate; God-Mode tab hidden!
        expect(find.textContaining('Kid Safe Lock Active'), findsOneWidget);
        expect(find.text('God Mode'), findsNothing);

        // Unlock cleanly with valid Guardian PIN
        await tester.enterText(find.byType(TextField), '2468');
        await tester.tap(find.text('Unlock Admin Portal'));
        await tester.pumpAndSettle();

        expect(find.text('God Mode'), findsOneWidget);

        // Keyboard shortcut F opens FamilyProfileSwitcherSheet cleanly
        await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
        await tester.pumpAndSettle();
        expect(find.byType(FamilyProfileSwitcherSheet), findsOneWidget);
      },
    );

    test('60/120 FPS Frame-Budget Profiling: Equipped Wardrobe Vessel & Flying Avian Visitor under 8.33ms budget', () {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      const vesselSize = Size(280, 320);
      final solver = WaveColumnSolver(columnCount: 64)..splash(32, 16.0);
      const layers = [
        FluidLayer(beverage: BeverageType.pureWater, volumeMl: 300, fractionOfTotal: 0.25, relativeDensity: 1.0),
        FluidLayer(beverage: BeverageType.greenTea, volumeMl: 250, fractionOfTotal: 0.25, relativeDensity: 0.995),
        FluidLayer(beverage: BeverageType.electrolyteDrink, volumeMl: 250, fractionOfTotal: 0.25, relativeDensity: 1.015),
        FluidLayer(beverage: BeverageType.coconutWater, volumeMl: 250, fractionOfTotal: 0.25, relativeDensity: 1.02),
      ];

      final warmupVessel = AnimalFluidVesselPainter(
        animalId: 'red_panda',
        fillFraction: 0.42,
        stratifiedLayers: layers,
        waveSolver: solver,
        time: 0.5,
        accentColor: const Color(0xFF00E5FF),
        equippedAccessoryId: 'golden_crown',
      );
      warmupVessel.paint(canvas, vesselSize);

      final swVessel = Stopwatch()..start();
      for (int f = 0; f < 60; f++) {
        solver.step(dt: 1.0);
        AnimalFluidVesselPainter(
          animalId: 'red_panda',
          fillFraction: 0.42,
          stratifiedLayers: layers,
          waveSolver: solver,
          time: f * 0.016,
          accentColor: const Color(0xFF00E5FF),
          equippedAccessoryId: 'golden_crown',
        ).paint(canvas, vesselSize);
      }
      swVessel.stop();
      final vesselAvgMs = (swVessel.elapsedMicroseconds / 60) / 1000.0;
      expect(
        vesselAvgMs,
        lessThan(6.5),
        reason: 'Wardrobe-equipped vessel frame took ${vesselAvgMs.toStringAsFixed(3)}ms',
      );

      final swBird = Stopwatch()..start();
      for (int f = 0; f < 60; f++) {
        SanctuaryAvianVisitorPainter(
          activeGait: WildlifeGait.flying,
          gaitCyclePhase: f * 0.15,
          altitude: 0.7,
        ).paint(canvas, const Size(120, 120));
      }
      swBird.stop();
      final birdAvgMs = (swBird.elapsedMicroseconds / 60) / 1000.0;
      expect(
        birdAvgMs,
        lessThan(2.0),
        reason: 'Flying avian visitor frame took ${birdAvgMs.toStringAsFixed(3)}ms',
      );
    });
  });
}
