import 'package:aquawild/src/core/services/supabase_sync_service.dart';
import 'package:aquawild/src/core/services/widget_notification_telemetry_service.dart';
import 'package:aquawild/src/data/repositories/local_hydration_repository.dart';
import 'package:aquawild/src/domain/models/beverage_type.dart';
import 'package:aquawild/src/domain/models/family_profile_models.dart';
import 'package:aquawild/src/domain/models/sync_queue_item.dart';
import 'package:aquawild/src/presentation/controllers/animal_habitat_controller.dart';
import 'package:aquawild/src/presentation/controllers/family_profiles_controller.dart';
import 'package:aquawild/src/presentation/controllers/hydration_controller.dart';
import 'package:aquawild/src/presentation/controllers/telemetry_controller.dart';
import 'package:aquawild/src/presentation/widgets/family/shared_family_pond_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  group('Subphase 7.1.2: Shared Family Pond, Kid Encouragement & COPPA Guardrails', () {
    test('Shared Family Pond aggregates all household members and awards co-op XP at 100%', () async {
      final prefs = await SharedPreferences.getInstance();
      final repo = LocalHydrationRepository(prefs);
      final container = ProviderContainer(
        overrides: [hydrationRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      container.listen(familyProfilesProvider, (_, _) {});
      container.listen(hydrationProvider, (_, _) {});
      container.listen(animalHabitatProvider, (_, _) {});

      // Primary Adult achieves 100% (2500 ml)
      await container.read(hydrationProvider.notifier).logDrink(
            beverage: BeverageType.pureWater,
            volumeMl: 2500.0,
          );

      final familyNotifier = container.read(familyProfilesProvider.notifier);
      final kid = await familyNotifier.addFamilyMember(
        displayName: 'Maya',
        ageGroup: FamilyAgeGroup.kid,
        weightKg: 28,
      );
      await familyNotifier.switchProfile(kid!.id);

      // Kid profile is at 0% -> Combined pond is 50% (1 / 2 completed)
      expect(
        container.read(familyProfilesProvider).pondState.combinedFamilyProgressFraction,
        closeTo(0.5, 0.01),
      );
      expect(
        container.read(familyProfilesProvider).pondState.pondBloomStageTitle,
        equals('Lotus Ripples Awakening'),
      );

      // Kid logs 1400 ml water -> Combined pond hits 100% (Golden Sanctuary Bloom)
      await container.read(hydrationProvider.notifier).logDrink(
            beverage: BeverageType.pureWater,
            volumeMl: 1400.0,
          );
      await familyNotifier.refreshPondProgress();

      final pond = container.read(familyProfilesProvider).pondState;
      expect(pond.combinedFamilyProgressFraction, closeTo(1.0, 0.01));
      expect(pond.membersCompletedCount, equals(2));
      expect(pond.pondBloomStageTitle, equals('Golden Sanctuary Bloom'));

      final xpBefore = container.read(animalHabitatProvider).userXp;
      final claimed = await familyNotifier.claimPondCoopReward();
      expect(claimed, isTrue);
      expect(container.read(animalHabitatProvider).userXp, equals(xpBefore + 150));
    });

    test('COPPA child telemetry guardrails block cloud sync queues & shared OS widget writes', () async {
      final sync = SupabaseSyncService();
      expect(
        sync.enqueue(
          SyncQueueItem(
            entityType: SyncEntityType.hydrationEntry,
            action: SyncAction.create,
            payload: {'volumeMl': 250},
          ),
          isLocalOnlyProfile: true,
        ),
        isFalse,
      );
      expect(
        sync.enqueue(
          SyncQueueItem(
            entityType: SyncEntityType.hydrationEntry,
            action: SyncAction.create,
            payload: {'ageGroup': 'kid', 'volumeMl': 200},
          ),
        ),
        isFalse,
      );
      expect(
        sync.enqueue(
          SyncQueueItem(
            entityType: SyncEntityType.hydrationEntry,
            action: SyncAction.create,
            payload: {'isLocalOnly': true},
          ),
        ),
        isFalse,
      );
      expect(sync.pendingCount, equals(0));
      expect(sync.blockedChildSyncCount, equals(3));

      // Verify TelemetryNotifier omits shared widget storage write when Kid profile is active
      final prefs = await SharedPreferences.getInstance();
      final repo = LocalHydrationRepository(prefs);
      final container = ProviderContainer(
        overrides: [hydrationRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final familyNotifier = container.read(familyProfilesProvider.notifier);
      final kid = await familyNotifier.addFamilyMember(
        displayName: 'Maya',
        ageGroup: FamilyAgeGroup.kid,
      );
      await familyNotifier.switchProfile(kid!.id);

      container.read(telemetrySnapshotProvider);
      await pumpEventQueue();
      expect(
        prefs.getString(WidgetNotificationTelemetryService.storageKey),
        isNull,
      );
    });

    testWidgets(
      'SharedFamilyPondCard renders Kid-Friendly Encouragement & bloom bar cleanly on 320px at 200% scale',
      (tester) async {
        tester.view.physicalSize = const Size(320, 740);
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
        final kid = await familyNotifier.addFamilyMember(
          displayName: 'Maya',
          ageGroup: FamilyAgeGroup.kid,
        );
        await familyNotifier.switchProfile(kid!.id);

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
                    body: SingleChildScrollView(
                      child: SharedFamilyPondCard(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Shared Family Pond'), findsOneWidget);
        expect(find.textContaining('Kid-Safe Offline Mode'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
