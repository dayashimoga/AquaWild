import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/accessibility_announcement_service.dart';
import '../../core/services/ar_sanctuary_bridge_service.dart';
import '../../domain/models/ar_sanctuary_models.dart';
import 'animal_habitat_controller.dart';
import 'family_profiles_controller.dart';

/// Explicit camera permission & camera-free studio fallback states for AR preview.
enum ArCameraPermissionState {
  notRequested('Camera Standby', 'Using 2.5D Studio Desk Preview'),
  granted('Camera Active', 'Spatial pass-through enabled'),
  deniedFallbackActive(
    'Safe Camera-Free Mode',
    'Web/Desktop or permission-declined Studio Desk backdrop active cleanly',
  );

  final String label;
  final String subtitle;

  const ArCameraPermissionState(this.label, this.subtitle);
}

/// Immutable spatial AR session & 2.5D diorama state.
class ArSanctuaryState {
  final ArCapabilityReport capabilityReport;
  final ArSurfacePlane surfacePlane;
  final ArLightEstimate lightEstimate;
  final ArAnchorTransform anchor;
  final ArDioramaTiltSample tilt;
  final bool safetyDisclaimerAccepted;
  final bool isScanning;
  final bool isPlacedOnDesk;
  final bool showVisitingBird;
  final int interactionCount;
  final String? lastInteractionMessage;
  final ArCameraPermissionState cameraPermissionState;

  const ArSanctuaryState({
    required this.capabilityReport,
    required this.surfacePlane,
    required this.lightEstimate,
    required this.anchor,
    this.tilt = ArDioramaTiltSample.zero,
    this.safetyDisclaimerAccepted = false,
    this.isScanning = false,
    this.isPlacedOnDesk = false,
    this.showVisitingBird = true,
    this.interactionCount = 0,
    this.lastInteractionMessage,
    this.cameraPermissionState = ArCameraPermissionState.notRequested,
  });

  ArSanctuaryState copyWith({
    ArCapabilityReport? capabilityReport,
    ArSurfacePlane? surfacePlane,
    ArLightEstimate? lightEstimate,
    ArAnchorTransform? anchor,
    ArDioramaTiltSample? tilt,
    bool? safetyDisclaimerAccepted,
    bool? isScanning,
    bool? isPlacedOnDesk,
    bool? showVisitingBird,
    int? interactionCount,
    String? lastInteractionMessage,
    bool clearInteractionMessage = false,
    ArCameraPermissionState? cameraPermissionState,
  }) {
    return ArSanctuaryState(
      capabilityReport: capabilityReport ?? this.capabilityReport,
      surfacePlane: surfacePlane ?? this.surfacePlane,
      lightEstimate: lightEstimate ?? this.lightEstimate,
      anchor: anchor ?? this.anchor,
      tilt: tilt ?? this.tilt,
      safetyDisclaimerAccepted:
          safetyDisclaimerAccepted ?? this.safetyDisclaimerAccepted,
      isScanning: isScanning ?? this.isScanning,
      isPlacedOnDesk: isPlacedOnDesk ?? this.isPlacedOnDesk,
      showVisitingBird: showVisitingBird ?? this.showVisitingBird,
      interactionCount: interactionCount ?? this.interactionCount,
      lastInteractionMessage: clearInteractionMessage
          ? null
          : (lastInteractionMessage ?? this.lastInteractionMessage),
      cameraPermissionState:
          cameraPermissionState ?? this.cameraPermissionState,
    );
  }
}

/// Manages platform-agnostic AR spatial sessions, surface plane scans,
/// ambient light estimation, and 2.5D diorama gyro/pointer parallax state.
class ArSanctuaryNotifier extends Notifier<ArSanctuaryState> {
  final PlatformArSanctuaryBridge _bridge = const PlatformArSanctuaryBridge();

  @override
  ArSanctuaryState build() {
    ref.listen<AnimalHabitatState>(animalHabitatProvider, (prev, next) {
      if (prev?.activeAnimal.id != next.activeAnimal.id) {
        state = state.copyWith(
          anchor: _bridge.resolveAnchorForSpecies(next.activeAnimal.id),
        );
      }
    });

    final activeId = ref.read(animalHabitatProvider).activeAnimal.id;
    return ArSanctuaryState(
      capabilityReport: _bridge.inspectCapabilities(),
      surfacePlane: const ArSurfacePlane(
        planeId: 'desk_surface_primary',
        centerX: 0.0,
        centerY: 0.0,
        extentWidthMeters: 1.35,
        extentDepthMeters: 0.85,
      ),
      lightEstimate: const ArLightEstimate(),
      anchor: _bridge.resolveAnchorForSpecies(activeId),
    );
  }

  /// Scans horizontal plane & ambient light probe without blocking web/desktop builds.
  Future<void> scanEnvironment({String? speciesId}) async {
    state = state.copyWith(isScanning: true);
    final plane = await _bridge.detectPrimarySurface();
    final light = await _bridge.readAmbientLight();
    if (!ref.mounted) return;
    final currentSpecies =
        speciesId ?? ref.read(animalHabitatProvider).activeAnimal.id;
    state = state.copyWith(
      capabilityReport: _bridge.inspectCapabilities(),
      surfacePlane: plane,
      lightEstimate: light,
      anchor: _bridge.resolveAnchorForSpecies(currentSpecies),
      isScanning: false,
    );
  }

  void acceptSafetyDisclaimer() {
    state = state.copyWith(safetyDisclaimerAccepted: true);
  }

  void updateAnchor({
    double? scale,
    double? yawRadians,
    double? offsetX,
    double? offsetY,
  }) {
    state = state.copyWith(
      anchor: state.anchor.copyWith(
        scale: scale,
        yawRadians: yawRadians,
        offsetX: offsetX,
        offsetY: offsetY,
      ),
    );
  }

  void updateDioramaTilt({
    required double pitchRadians,
    required double rollRadians,
    bool reducedMotion = false,
  }) {
    if (reducedMotion) {
      state = state.copyWith(tilt: ArDioramaTiltSample.zero);
      return;
    }
    state = state.copyWith(
      tilt: ArDioramaTiltSample(
        pitchRadians: pitchRadians,
        rollRadians: rollRadians,
      ),
    );
  }

  void setSimulatedAmbientLight({
    required double ambientLux,
    required int kelvin,
  }) {
    state = state.copyWith(
      lightEstimate: ArLightEstimate(
        ambientLux: ambientLux.clamp(40.0, 2000.0),
        colorTemperatureKelvin: kelvin.clamp(2700, 7500),
      ),
    );
  }

  /// Places or re-anchors the active companion & optional bird beside the Desk Glass.
  void placeCreatureOnDesk({double offsetX = 0.0, double offsetY = 0.0}) {
    final safeX = offsetX.clamp(-0.6, 0.6);
    final safeY = offsetY.clamp(-0.4, 0.4);
    state = state.copyWith(
      isPlacedOnDesk: true,
      anchor: state.anchor.copyWith(offsetX: safeX, offsetY: safeY),
      lastInteractionMessage:
          'Companion anchored beside your desk hydration glass!',
    );
    AccessibilityAnnouncementService.announce(
      'Placed ${ref.read(animalHabitatProvider).activeAnimal.name} beside your desk glass.',
    );
  }

  /// Shows or hides today's migratory visiting bird perched beside the glass.
  void toggleVisitingBird() {
    state = state.copyWith(showVisitingBird: !state.showVisitingBird);
  }

  /// Triggers tactile & spoken reaction when tapping placed wildlife in AR preview.
  void triggerPlacedCreatureInteraction({
    bool isBird = false,
    String? visitorName,
  }) {
    final companionName = ref.read(animalHabitatProvider).activeAnimal.name;
    final msg = isBird
        ? '🪶 ${visitorName ?? "Visiting Bird"} fluttered happily beside your desk glass!'
        : '💧 $companionName splashed excitedly beside your glass!';
    state = state.copyWith(
      interactionCount: state.interactionCount + 1,
      lastInteractionMessage: msg,
    );
    AccessibilityAnnouncementService.announce(msg);
  }

  /// Safely evaluates camera permission or transitions seamlessly into camera-free fallback
  /// on Web/Desktop/Kid profiles without native camera errors.
  ArCameraPermissionState requestCameraOrFallbackPermission({
    bool? simulateGrant,
  }) {
    final kidSafeLock =
        ref.read(familyProfilesProvider).activeProfile.enforcesKidPrivacyLock;
    if (kidSafeLock ||
        simulateGrant == false ||
        (!state.capabilityReport.supportsHardwareTracking &&
            simulateGrant != true)) {
      state = state.copyWith(
        cameraPermissionState: ArCameraPermissionState.deniedFallbackActive,
      );
      return ArCameraPermissionState.deniedFallbackActive;
    }

    state = state.copyWith(
      cameraPermissionState: ArCameraPermissionState.granted,
    );
    return ArCameraPermissionState.granted;
  }
}

/// Provider for platform-agnostic AR Spatial Bridge & 2.5D Diorama controller.
final arSanctuaryProvider =
    NotifierProvider<ArSanctuaryNotifier, ArSanctuaryState>(() {
  return ArSanctuaryNotifier();
});
