import 'package:aquawild/src/core/security/entitlement_verification_service.dart';
import 'package:aquawild/src/core/security/receipt_verification_service.dart';
import 'package:aquawild/src/data/repositories/local_monetization_repository.dart';
import 'package:aquawild/src/data/repositories/monetization_repository.dart';
import 'package:aquawild/src/domain/models/monetization_models.dart';
import 'package:aquawild/src/presentation/controllers/monetization_controller.dart';
import 'package:aquawild/src/presentation/widgets/monetization/premium_storefront_modal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  group('Subphase 7.2.2: Ethical Storefront v3 & Cross-Platform Entitlements', () {
    test('EntitlementVerificationService certifies all 6 platform stores and rejects unsupported stores', () {
      final receiptService = ReceiptVerificationService();
      final verifier = EntitlementVerificationService(receiptService);

      const channels = [
        StorePlatformChannel.appleAppStore,
        StorePlatformChannel.googlePlay,
        StorePlatformChannel.webStripe,
        StorePlatformChannel.windowsStore,
        StorePlatformChannel.macosAppStore,
        StorePlatformChannel.linuxSnapFlatpak,
      ];

      for (final channel in channels) {
        final receipt = receiptService.createSandboxReceipt(
          productId: SubscriptionTier.collectorsPro.id,
          transactionId: 'tx_${channel.id}_1',
          store: channel.id,
        );
        final res = verifier.verifyCrossPlatformReceipt(receipt);
        expect(res.isValid, isTrue, reason: 'Failed store ${channel.id}');
      }

      final badReceipt = receiptService.createSandboxReceipt(
        productId: SubscriptionTier.proAnnual.id,
        transactionId: 'tx_bad_store',
        store: 'unofficial_apk_mirror',
      );
      final denied = verifier.verifyCrossPlatformReceipt(badReceipt);
      expect(denied.isValid, isFalse);
      expect(denied.status, equals(ReceiptValidationStatus.unsupportedStore));

      // Grace period verification (expired 12h ago -> inside 72h grace window)
      final graceSub = UserSubscription(
        userId: 'grace_user',
        tier: SubscriptionTier.familySanctuary,
        status: SubscriptionStatus.active,
        store: 'web_stripe',
        startedAt: DateTime.now().subtract(const Duration(days: 31)),
        expiresAt: DateTime.now().subtract(const Duration(hours: 12)),
      );
      final report = verifier.evaluateSubscription(subscription: graceSub);
      expect(report.isEntitled, isTrue);
      expect(report.inOfflineGracePeriod, isTrue);
      expect(report.resolvedTier, equals(SubscriptionTier.familySanctuary));
    });

    test('Collector Pro, Family Sanctuary Plan & Seasonal Bird Packs resolve entitlements cleanly', () async {
      final prefs = await SharedPreferences.getInstance();
      final repo = LocalMonetizationRepository(prefs);
      final container = ProviderContainer(
        overrides: [monetizationRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final notifier = container.read(monetizationProvider.notifier);

      await notifier.subscribe(SubscriptionTier.familySanctuary);
      expect(container.read(monetizationProvider).hasFamilyPlanEntitlement, isTrue);

      await notifier.subscribe(SubscriptionTier.collectorsPro);
      expect(container.read(monetizationProvider).hasCollectorsBirdAccess, isTrue);
      expect(container.read(monetizationProvider).hasFamilyPlanEntitlement, isTrue);

      await notifier.resetToFree();
      final boughtBirds = await notifier.purchaseProduct('pack_seasonal_songbirds');
      expect(boughtBirds, isTrue);
      expect(
        container.read(monetizationProvider).unlockedAnimalIds,
        containsAll(['scarlet_macaw', 'resplendent_quetzal', 'sulphur_crested_cockatoo']),
      );
    });

    testWidgets(
      'PremiumStorefrontModal renders Ethical Pledge, Collector Pro, Family Plan & Bird Packs without exposing Admin God-Mode',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final prefs = await SharedPreferences.getInstance();
        final repo = LocalMonetizationRepository(prefs);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [monetizationRepositoryProvider.overrideWithValue(repo)],
            child: const MaterialApp(
              home: Scaffold(
                body: PremiumStorefrontModal(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Ethical Sanctuary Pledge'), findsOneWidget);
        expect(find.text("Collector's Pro"), findsOneWidget);
        expect(find.text('Family Sanctuary Plan'), findsOneWidget);

        // Risk Guardrail: Consumer UI must never leak Admin God-Mode switches
        expect(find.textContaining('God-Mode'), findsNothing);
        expect(find.textContaining('God Mode'), findsNothing);
        expect(find.textContaining('Admin Portal'), findsNothing);

        // Switch to Packs & Passes tab to verify Seasonal Bird Packs
        await tester.tap(find.text('Packs & Passes'));
        await tester.pumpAndSettle();
        expect(find.text('Migratory Songbirds & Macaws Pack'), findsOneWidget);
        expect(find.text('Polar Seabirds & Owls Pack'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
