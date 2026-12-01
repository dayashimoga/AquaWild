import 'package:aquawild/src/core/security/guardian_pin_service.dart';
import 'package:aquawild/src/data/repositories/local_hydration_repository.dart';
import 'package:aquawild/src/domain/models/beverage_type.dart';
import 'package:aquawild/src/domain/models/family_profile_models.dart';
import 'package:aquawild/src/presentation/controllers/family_profiles_controller.dart';
import 'package:aquawild/src/presentation/controllers/hydration_controller.dart';
import 'package:aquawild/src/presentation/widgets/beverages/quick_log_dock.dart';
import 'package:aquawild/src/presentation/widgets/family/family_profile_switcher_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  group('Subphase 7.1.1: Family Profiles, Age-Adaptive Science & Guardian PIN', () {
    test('Age-adaptive clinical formulas compute distinct bounds for Kid/Teen/Adult/Senior', () {
      expect(
        FamilyAgeGroup.kid.calculateDailyTargetMl(weightKg: 28),
        equals(1400),
      );
      expect(
        FamilyAgeGroup.kid.calculateDailyTargetMl(weightKg: 12),
        equals(900), // Clamped floor
      );
      expect(
        FamilyAgeGroup.teen.calculateDailyTargetMl(weightKg: 55),
        equals(2100),
      );
      expect(
        FamilyAgeGroup.adult.calculateDailyTargetMl(weightKg: 70),
        equals(2450),
      );
      expect(
        FamilyAgeGroup.senior.calculateDailyTargetMl(weightKg: 40),
        equals(1700), // Senior renal safety floor
      );
    });

    test('GuardianPinService hashes via salted SHA-256 and enforces 5-try lockout', () {
      final service = GuardianPinService();
      final hash = GuardianPinService.hashPin('2468', customSalt: 'salt1');
      expect(hash, startsWith('aquawild_v1:salt1:'));
      expect(hash.contains('2468'), isFalse);

      final now = DateTime(2026, 12, 1, 14, 0);
      expect(service.verifyPin('2468', hash, now: now), isTrue);

      for (int i = 0; i < 5; i++) {
        expect(service.verifyPin('0000', hash, now: now), isFalse);
      }
      expect(service.isLockedOut(now: now), isTrue);
      // Even valid PIN blocked during active 30s lockout
      expect(service.verifyPin('2468', hash, now: now), isFalse);
      // Unlocks cleanly after cooldown
      expect(
        service.verifyPin(
          '2468',
          hash,
          now: now.add(const Duration(seconds: 31)),
        ),
        isTrue,
      );
    });

    test('Profile switching isolates storage cleanly and gates exiting Kid profile behind Guardian PIN', () async {
      final prefs = await SharedPreferences.getInstance();
      final repo = LocalHydrationRepository(prefs);
      final container = ProviderContainer(
        overrides: [hydrationRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      container.listen(familyProfilesProvider, (_, _) {});
      container.listen(hydrationProvider, (_, _) {});

      await container.read(hydrationProvider.notifier).logDrink(
            beverage: BeverageType.pureWater,
            volumeMl: 500.0,
          );
      expect(container.read(hydrationProvider).goal.netHydrationMl, equals(500.0));

      final familyNotifier = container.read(familyProfilesProvider.notifier);
      final pinSet = await familyNotifier.setGuardianPin('2468');
      expect(pinSet, isTrue);

      final kid = await familyNotifier.addFamilyMember(
        displayName: 'Maya',
        ageGroup: FamilyAgeGroup.kid,
        weightKg: 28,
      );
      expect(kid, isNotNull);
      expect(kid!.enforcesKidPrivacyLock, isTrue);

      // Switching *into* Kid profile does not require PIN
      final enteredKid = await familyNotifier.switchProfile(kid.id);
      expect(enteredKid, isTrue);
      expect(
        container.read(hydrationProvider).goal.netHydrationMl,
        equals(0.0),
      );
      expect(
        container.read(hydrationProvider).goal.baseGoalMl,
        equals(1400),
      );

      // Exiting Kid profile *without* PIN is rejected
      final blockedExit = await familyNotifier.switchProfile('primary');
      expect(blockedExit, isFalse);
      expect(container.read(familyProfilesProvider).activeProfileId, equals(kid.id));

      // Exiting Kid profile *with* valid Guardian PIN restores Primary profile & 500ml logs
      final allowedExit = await familyNotifier.switchProfile(
        'primary',
        guardianPin: '2468',
      );
      expect(allowedExit, isTrue);
      expect(
        container.read(familyProfilesProvider).activeProfileId,
        equals('primary'),
      );
      expect(
        container.read(hydrationProvider).goal.netHydrationMl,
        equals(500.0),
      );
    });

    testWidgets(
      'QuickLogDock hides caffeine for Kid profile & FamilyProfileSwitcherSheet passes 320px at 200% scale',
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
          weightKg: 28,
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
                    body: Column(
                      children: [
                        QuickLogDock(),
                        Expanded(child: FamilyProfileSwitcherSheet()),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Espresso'), findsNothing);
        expect(find.textContaining('Kid Privacy Guard'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
