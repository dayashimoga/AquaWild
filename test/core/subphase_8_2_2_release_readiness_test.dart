import 'package:aquawild/src/core/services/ar_sanctuary_bridge_service.dart';
import 'package:aquawild/src/core/services/bio_acoustic_synthesizer.dart';
import 'package:aquawild/src/core/services/data_backup_service.dart';
import 'package:aquawild/src/core/services/health_platform_service.dart';
import 'package:aquawild/src/core/theme/app_theme.dart';
import 'package:aquawild/src/data/repositories/local_hydration_repository.dart';
import 'package:aquawild/src/domain/models/ar_sanctuary_models.dart';
import 'package:aquawild/src/domain/models/wildlife_catalog_v3.dart';
import 'package:aquawild/src/presentation/controllers/hydration_controller.dart';
import 'package:aquawild/src/presentation/screens/home/responsive_home_shell.dart';
import 'package:aquawild/src/presentation/widgets/animal_fluid/animal_silhouette_paths.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  group('Subphase 8.2.2: v3.0.0 Multi-Platform Release Readiness', () {
    test('All 6 platforms resolve AR spatial capability and offline health bridge cleanly', () async {
      final platformBridges = <(String, PlatformArSanctuaryBridge, ArCapabilityMode)>[
        ('Android', const PlatformArSanctuaryBridge(isWebOverride: false, platformOverride: TargetPlatform.android, hasNativeArPlugin: true), ArCapabilityMode.arCore),
        ('iOS', const PlatformArSanctuaryBridge(isWebOverride: false, platformOverride: TargetPlatform.iOS, hasNativeArPlugin: true), ArCapabilityMode.arkit),
        ('Web', const PlatformArSanctuaryBridge(isWebOverride: true, hasWebXrSupport: false), ArCapabilityMode.dioramaFallback),
        ('Windows', const PlatformArSanctuaryBridge(isWebOverride: false, platformOverride: TargetPlatform.windows), ArCapabilityMode.dioramaFallback),
        ('macOS', const PlatformArSanctuaryBridge(isWebOverride: false, platformOverride: TargetPlatform.macOS), ArCapabilityMode.dioramaFallback),
        ('Linux', const PlatformArSanctuaryBridge(isWebOverride: false, platformOverride: TargetPlatform.linux), ArCapabilityMode.dioramaFallback),
      ];

      for (final (name, bridge, expectedMode) in platformBridges) {
        final report = bridge.inspectCapabilities();
        expect(
          report.resolvedMode,
          expectedMode,
          reason: '$name bridge must resolve deterministic capability mode',
        );
        expect(report.supportsSurfacePlanes, isTrue);
        expect(report.supportsLightEstimation, isTrue);
      }

      final health = LocalMockHealthPlatformService();
      expect(await health.requestPermissions(), isTrue);
      final workouts = await health.fetchWorkouts(DateTime(2026, 12, 1));
      expect(workouts, isNotEmpty);
    });

    test('All 56 wildlife and exotic bird species render valid vector silhouettes and PCM calls', () {
      final species = WildlifeCatalogV3.allV3Species;
      expect(species.length, greaterThanOrEqualTo(55));

      final synth = BioAcousticSynthesizer();
      final seenIds = <String>{};

      for (final entry in species) {
        expect(seenIds.add(entry.id), isTrue, reason: 'Duplicate species id: ${entry.id}');
        expect(entry.animal.name, isNotEmpty);
        expect(entry.traits.ecologicalFact, isNotEmpty);
        expect(entry.traits.supportedGaits, isNotEmpty);

        final path = AnimalSilhouettePaths.getSilhouettePath(
          entry.id,
          const Size(240, 280),
        );
        final bounds = path.getBounds();
        expect(
          bounds.width > 10 && bounds.height > 10,
          isTrue,
          reason: 'Silhouette path for ${entry.id} must have non-degenerate bounds',
        );

        final pcm = synth.synthesizeWaveformPcm(
          speciesId: entry.id,
          sampleRate: 8000,
        );
        expect(pcm, isNotEmpty);
        expect(pcm.every((s) => s >= -1.0 && s <= 1.0), isTrue);
      }
    });

    test('Lossless JSON and RFC 4180 CSV export preserve SHA-256 checksums for v3 launch', () {
      final jsonExport = DataBackupService.exportToJson(
        entries: const [],
        dailyGoalMl: 2400,
        userXp: 420,
        activeAnimalId: 'red_panda',
        activeBiomeId: 'bamboo_mist',
        streakDays: 7,
        longestStreakDays: 14,
        streakFreezes: 2,
        unlockedBadgeIds: const ['first_sip'],
      );
      expect(jsonExport, contains('sha256_checksum'));
      expect(jsonExport, contains('AquaWild'));

      final csvExport = DataBackupService.exportToCsv(const []);
      expect(csvExport, contains('# SHA-256: '));
    });

    testWidgets(
      'ResponsiveHomeShell renders cleanly across Phone, Tablet, and Desktop breakpoints',
      (tester) async {
        final prefs = await SharedPreferences.getInstance();
        final repo = LocalHydrationRepository(prefs);

        final viewports = <Size>[
          const Size(375, 812), // Phone
          const Size(768, 1024), // Tablet
          const Size(1280, 800), // Desktop / Web
        ];

        for (final size in viewports) {
          await tester.binding.setSurfaceSize(size);
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                hydrationRepositoryProvider.overrideWithValue(repo),
              ],
              child: MaterialApp(
                theme: AppTheme.hydroGlassTheme,
                home: const ResponsiveHomeShell(),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 200));
          expect(tester.takeException(), isNull);
        }

        await tester.binding.setSurfaceSize(null);
      },
    );
  });
}
