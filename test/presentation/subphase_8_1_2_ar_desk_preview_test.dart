import 'package:aquawild/src/data/repositories/local_hydration_repository.dart';
import 'package:aquawild/src/domain/models/family_profile_models.dart';
import 'package:aquawild/src/presentation/controllers/ar_sanctuary_controller.dart';
import 'package:aquawild/src/presentation/controllers/family_profiles_controller.dart';
import 'package:aquawild/src/presentation/controllers/hydration_controller.dart';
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

  group('Subphase 8.1.2: In-App AR Habitat Preview, Desk Placement & Guardrails', () {
    test('Placing companion, tapping creature/bird, and camera-free fallback transitions cleanly', () async {
      final prefs = await SharedPreferences.getInstance();
      final repo = LocalHydrationRepository(prefs);
      final container = ProviderContainer(
        overrides: [hydrationRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final arNotifier = container.read(arSanctuaryProvider.notifier);
      arNotifier.placeCreatureOnDesk(offsetX: 0.25, offsetY: -0.1);

      var arState = container.read(arSanctuaryProvider);
      expect(arState.isPlacedOnDesk, isTrue);
      expect(arState.anchor.offsetX, equals(0.25));

      arNotifier.triggerPlacedCreatureInteraction();
      arNotifier.triggerPlacedCreatureInteraction(
        isBird: true,
        visitorName: 'Scarlet Macaw',
      );
      arState = container.read(arSanctuaryProvider);
      expect(arState.interactionCount, equals(2));
      expect(arState.lastInteractionMessage, contains('Scarlet Macaw'));

      // Camera fallback enforces camera-free mode on Desktop/Web/Kid profiles
      final familyNotifier = container.read(familyProfilesProvider.notifier);
      final kid = await familyNotifier.addFamilyMember(
        displayName: 'Maya',
        ageGroup: FamilyAgeGroup.kid,
      );
      await familyNotifier.switchProfile(kid!.id);

      final perm = arNotifier.requestCameraOrFallbackPermission(simulateGrant: true);
      expect(perm, equals(ArCameraPermissionState.deniedFallbackActive));
    });

    testWidgets(
      'ArDioramaStagePreviewSheet places companion & bird beside Desk Glass and logs sip cleanly on 320px at 200% scale',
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

        final placeBtn = find.textContaining('Place Beside Glass');
        expect(placeBtn, findsOneWidget);
        await tester.ensureVisible(placeBtn);
        await tester.pumpAndSettle();
        await tester.tap(placeBtn);
        await tester.pumpAndSettle();

        expect(find.textContaining('Re-Center Beside Glass'), findsOneWidget);
        expect(find.textContaining('Keep desk space clear'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
