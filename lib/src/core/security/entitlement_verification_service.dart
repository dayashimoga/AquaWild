import '../../domain/models/monetization_models.dart';
import 'receipt_verification_service.dart';

/// Supported distribution storefronts across all 6 AquaWild target platforms.
enum StorePlatformChannel {
  appleAppStore('apple_app_store', 'Apple App Store (iOS/macOS)'),
  googlePlay('google_play', 'Google Play Billing (Android)'),
  webStripe('web_stripe', 'Stripe Checkout (Web/Wasm)'),
  windowsStore('windows_store', 'Microsoft Store (Windows)'),
  macosAppStore('macos_app_store', 'Mac App Store (macOS)'),
  linuxSnapFlatpak('linux_snap_flatpak', 'Linux Patron License'),
  sandbox('sandbox', 'Development Sandbox');

  final String id;
  final String displayName;

  const StorePlatformChannel(this.id, this.displayName);

  static StorePlatformChannel? tryFromStoreId(String? rawStore) {
    if (rawStore == null || rawStore.isEmpty) return null;
    for (final channel in values) {
      if (channel.id == rawStore.toLowerCase()) return channel;
    }
    return null;
  }
}

/// Cross-platform entitlement certification outcome validating receipts,
/// offline grace periods, and zero consumer Admin God-Mode exposure.
class EntitlementVerificationReport {
  final bool isEntitled;
  final SubscriptionTier resolvedTier;
  final StorePlatformChannel? verifiedChannel;
  final bool inOfflineGracePeriod;
  final String summary;

  const EntitlementVerificationReport({
    required this.isEntitled,
    required this.resolvedTier,
    this.verifiedChannel,
    this.inOfflineGracePeriod = false,
    required this.summary,
  });
}

/// Cross-platform entitlement verifier validating App Store, Google Play,
/// Stripe Web, Desktop storefronts, and offline grace-period resilience.
class EntitlementVerificationService {
  final ReceiptVerificationService _receiptService;

  EntitlementVerificationService([ReceiptVerificationService? receiptService])
      : _receiptService = receiptService ?? ReceiptVerificationService();

  /// Certifies a purchase receipt across any supported platform channel.
  ReceiptValidationResult verifyCrossPlatformReceipt(
    PurchaseReceipt receipt, {
    bool allowReplayForSubscriptions = true,
  }) {
    final channel = StorePlatformChannel.tryFromStoreId(receipt.store);
    if (channel == null) {
      return ReceiptValidationResult.failed(
        ReceiptValidationStatus.unsupportedStore,
        'Unsupported storefront channel: ${receipt.store}',
      );
    }

    return _receiptService.verifyReceipt(
      receipt,
      allowReplayForSubscriptions: allowReplayForSubscriptions,
    );
  }

  /// Resolves consolidated entitlement access for subscriptions + grace periods.
  EntitlementVerificationReport evaluateSubscription({
    required UserSubscription subscription,
    List<UserEntitlement> entitlements = const [],
  }) {
    final channel = StorePlatformChannel.tryFromStoreId(subscription.store);
    final inGrace = subscription.isInGracePeriod;
    final hasAccess = subscription.isPro || entitlements.isNotEmpty;

    return EntitlementVerificationReport(
      isEntitled: hasAccess,
      resolvedTier: subscription.isPro
          ? subscription.tier
          : SubscriptionTier.free,
      verifiedChannel: channel,
      inOfflineGracePeriod: inGrace,
      summary: hasAccess
          ? '${subscription.tier.displayName} verified (${channel?.displayName ?? subscription.store}${inGrace ? ", 72h grace period" : ""})'
          : 'Free Sanctuary tier active',
    );
  }
}
