import 'package:aquawild/src/core/services/ar_sanctuary_bridge_service.dart';
import 'package:aquawild/src/domain/models/ar_sanctuary_models.dart';
import 'package:aquawild/src/presentation/controllers/ar_sanctuary_controller.dart';
import 'package:aquawild/src/presentation/widgets/ar/ar_diorama_stage_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  group('Subphase 8.1.1: Platform-Agnostic AR Bridge & 2.5D Diorama Fallback', () {
    test('PlatformArSanctuaryBridge resolves capabilities across all 6 OS + Web targets without dart:io', () {
      const androidAr = PlatformArSanctuaryBridge(
        isWebOverride: false,
        platformOverride: TargetPlatform.android,
        hasNativeArPlugin: true,
      );
      expect(androidAr.capabilityMode, equals(ArCapabilityMode.arCore));

      const iosAr = PlatformArSanctuaryBridge(
        isWebOverride: false,
        platformOverride: TargetPlatform.iOS,
        hasNativeArPlugin: true,
      );
      expect(iosAr.capabilityMode, equals(ArCapabilityMode.arkit));

      const webXr = PlatformArSanctuaryBridge(
        isWebOverride: true,
        hasWebXrSupport: true,
      );
      expect(webXr.capabilityMode, equals(ArCapabilityMode.webXr));

      const webFallback = PlatformArSanctuaryBridge(
        isWebOverride: true,
        hasWebXrSupport: false,
      );
      expect(webFallback.capabilityMode, equals(ArCapabilityMode.dioramaFallback));

      for (final desktop in [
        TargetPlatform.windows,
        TargetPlatform.macOS,
        TargetPlatform.linux,
      ]) {
        final desktopBridge = PlatformArSanctuaryBridge(
          isWebOverride: false,
          platformOverride: desktop,
        );
        final report = desktopBridge.inspectCapabilities();
        expect(report.resolvedMode, equals(ArCapabilityMode.dioramaFallback));
        expect(report.supportsGyroParallax, isTrue);
      }
    });

    test('ArSanctuaryNotifier scans surface/light, clamps diorama tilt, and honors reducedMotion', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(arSanctuaryProvider.notifier);
      await notifier.scanEnvironment(speciesId: 'axolotl');
      final scanned = container.read(arSanctuaryProvider);
      expect(scanned.surfacePlane.planeId, equals('desk_surface_primary'));
      expect(scanned.anchor.speciesId, equals('axolotl'));
      expect(scanned.lightEstimate.normalizedIntensity, inInclusiveRange(0.55, 1.15));

      notifier.updateDioramaTilt(pitchRadians: 4.0, rollRadians: -3.0);
      final tilted = container.read(arSanctuaryProvider).tilt;
      expect(tilted.pitchRadians, equals(0.6));
      expect(tilted.rollRadians, equals(-0.6));

      notifier.updateDioramaTilt(
        pitchRadians: 0.4,
        rollRadians: 0.4,
        reducedMotion: true,
      );
      expect(container.read(arSanctuaryProvider).tilt.pitchRadians, equals(0.0));
    });

    testWidgets(
      'ArDioramaStagePreviewSheet renders capability readout, scale slider & zero overflow on 320px at 200% scale',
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
                    disableAnimations: true,
                  ),
                  child: const Scaffold(
                    body: ArDioramaStagePreviewSheet(),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('AR Spatial Bridge'), findsOneWidget);
        expect(find.textContaining('Scan Surface & Light'), findsOneWidget);
        final safetyBtn = find.textContaining('Confirm Desk Space Safe');
        expect(safetyBtn, findsOneWidget);
        await tester.ensureVisible(safetyBtn);
        await tester.pumpAndSettle();
        await tester.tap(safetyBtn);
        await tester.pumpAndSettle();
        expect(find.textContaining('Safety Guardrail Ready'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
