import 'package:aquawild/src/core/services/audio_haptics_service.dart';
import 'package:aquawild/src/core/theme/theme_mode_notifier.dart';
import 'package:aquawild/src/data/repositories/local_hydration_repository.dart';
import 'package:aquawild/src/domain/models/personalization_models.dart';
import 'package:aquawild/src/presentation/controllers/animal_habitat_controller.dart';
import 'package:aquawild/src/presentation/controllers/hydration_controller.dart';
import 'package:aquawild/src/presentation/controllers/personalization_controller.dart';
import 'package:aquawild/src/presentation/widgets/personalization/personalization_studio_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    AudioHapticsService.hapticsEnabled = true;
    AudioHapticsService.soundEffectsEnabled = true;
  });

  tearDown(() {
    AudioHapticsService.hapticsEnabled = true;
    AudioHapticsService.soundEffectsEnabled = true;
  });

  group('Subphase 7.2.1: Adaptive Harmonies, Wardrobe & Sensory Profiles', () {
    test('ThemeMode & BiomeHarmonyPreset resolve circadian windows and persist across restart', () async {
      expect(
        BiomeHarmonyPreset.adaptiveAuto
            .resolveEffectivePreset(clock: DateTime(2026, 12, 1, 7, 30)),
        equals(BiomeHarmonyPreset.goldenDawn),
      );
      expect(
        BiomeHarmonyPreset.adaptiveAuto
            .resolveEffectivePreset(clock: DateTime(2026, 12, 1, 13, 0)),
        equals(BiomeHarmonyPreset.daylightMist),
      );
      expect(
        BiomeHarmonyPreset.adaptiveAuto
            .resolveEffectivePreset(clock: DateTime(2026, 12, 1, 22, 0)),
        equals(BiomeHarmonyPreset.starlightNight),
      );

      final c1 = ProviderContainer();
      c1.read(themeModeProvider.notifier).setTheme(AppThemeMode.dark);
      await c1
          .read(personalizationProvider.notifier)
          .setHarmonyPreset(BiomeHarmonyPreset.goldenDawn);
      await pumpEventQueue();
      c1.dispose();

      // Fresh container simulating cold restart reloads persisted selections
      final c2 = ProviderContainer();
      addTearDown(c2.dispose);
      await c2.read(themeModeProvider.notifier).loadSavedTheme();
      await c2.read(personalizationProvider.notifier).loadPreferences();

      expect(c2.read(themeModeProvider), equals(AppThemeMode.dark));
      expect(
        c2.read(personalizationProvider).harmonyPreset,
        equals(BiomeHarmonyPreset.goldenDawn),
      );
    });

    test('Companion Caps & Scarves gate by XP, equip cleanly, and reload cleanly', () async {
      final prefs = await SharedPreferences.getInstance();
      final repo = LocalHydrationRepository(prefs);
      final c1 = ProviderContainer(
        overrides: [hydrationRepositoryProvider.overrideWithValue(repo)],
      );

      // 0 XP -> cannot equip 100 XP striped_scarf yet
      final denied = await c1
          .read(personalizationProvider.notifier)
          .equipAccessory('striped_scarf');
      expect(denied, isFalse);
      expect(c1.read(personalizationProvider).equippedAccessoryId, isNull);

      // Award 150 XP -> striped_scarf unlocks & persists
      await c1.read(animalHabitatProvider.notifier).addXp(150);
      final equipped = await c1
          .read(personalizationProvider.notifier)
          .equipAccessory('striped_scarf');
      expect(equipped, isTrue);
      expect(
        c1.read(personalizationProvider).equippedAccessoryId,
        equals('striped_scarf'),
      );
      c1.dispose();

      final c2 = ProviderContainer(
        overrides: [hydrationRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(c2.dispose);
      await c2.read(personalizationProvider.notifier).loadPreferences();
      expect(
        c2.read(personalizationProvider).equippedAccessoryId,
        equals('striped_scarf'),
      );
    });

    test('Custom Sensory Profiles synchronize AudioHapticsService & high-contrast theme', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await container
          .read(personalizationProvider.notifier)
          .applySensoryPreset(SensoryProfilePreset.calmSanctuary);
      expect(AudioHapticsService.hapticsEnabled, isFalse);
      expect(AudioHapticsService.soundEffectsEnabled, isFalse);
      expect(
        container.read(personalizationProvider).sensory.forceReducedMotion,
        isTrue,
      );

      await container
          .read(personalizationProvider.notifier)
          .applySensoryPreset(SensoryProfilePreset.focusHighContrast);
      expect(AudioHapticsService.hapticsEnabled, isTrue);
      expect(container.read(themeModeProvider), equals(AppThemeMode.highContrast));
    });

    testWidgets(
      'PersonalizationStudioSheet renders Harmonies, Wardrobe & Sensory switches with zero overflow on 320px at 200% scale',
      (tester) async {
        tester.view.physicalSize = const Size(320, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: Builder(
                builder: (context) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: const TextScaler.linear(2.0),
                  ),
                  child: const Scaffold(
                    body: PersonalizationStudioSheet(),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Adaptive Biome Harmonies'), findsOneWidget);
        expect(find.text('Companion Caps & Scarves'), findsOneWidget);
        expect(find.text('Sensory Accessibility Profiles'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
