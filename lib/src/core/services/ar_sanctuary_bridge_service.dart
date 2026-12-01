import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../domain/models/ar_sanctuary_models.dart';

/// Platform-agnostic AR spatial capability detector and 2.5D Diorama fallback bridge.
/// Never imports `dart:io` so Android, iOS, Web/Wasm, Windows, macOS, and Linux
/// compile cleanly with zero native AR SDK linkage conflicts.
class PlatformArSanctuaryBridge implements ArSanctuaryBridge {
  final bool? _isWebOverride;
  final TargetPlatform? _platformOverride;
  final bool hasNativeArPlugin;
  final bool hasWebXrSupport;

  const PlatformArSanctuaryBridge({
    bool? isWebOverride,
    TargetPlatform? platformOverride,
    this.hasNativeArPlugin = false,
    this.hasWebXrSupport = false,
  })  : _isWebOverride = isWebOverride,
        _platformOverride = platformOverride;

  bool get _isWeb => _isWebOverride ?? kIsWeb;
  TargetPlatform get _platform => _platformOverride ?? defaultTargetPlatform;

  @override
  ArCapabilityMode get capabilityMode => inspectCapabilities().resolvedMode;

  @override
  ArCapabilityReport inspectCapabilities() {
    if (_isWeb) {
      if (hasWebXrSupport) {
        return const ArCapabilityReport(
          resolvedMode: ArCapabilityMode.webXr,
          supportsHardwareTracking: true,
          supportsSurfacePlanes: true,
          supportsLightEstimation: true,
          supportsGyroParallax: true,
          platformLabel: 'WebXR Browser',
          readinessSummary: 'WebXR session ready with 2.5D fallback',
        );
      }
      return const ArCapabilityReport(
        resolvedMode: ArCapabilityMode.dioramaFallback,
        supportsHardwareTracking: false,
        supportsSurfacePlanes: true,
        supportsLightEstimation: true,
        supportsGyroParallax: true,
        platformLabel: 'Web / Wasm',
        readinessSummary: '2.5D Interactive Diorama & Mouse/Gyro Parallax Active',
      );
    }

    switch (_platform) {
      case TargetPlatform.android:
        if (hasNativeArPlugin) {
          return const ArCapabilityReport(
            resolvedMode: ArCapabilityMode.arCore,
            supportsHardwareTracking: true,
            supportsSurfacePlanes: true,
            supportsLightEstimation: true,
            supportsGyroParallax: true,
            platformLabel: 'Android (ARCore)',
            readinessSummary: 'ARCore plane detection & lighting probe ready',
          );
        }
        return const ArCapabilityReport(
          resolvedMode: ArCapabilityMode.dioramaFallback,
          supportsHardwareTracking: false,
          supportsSurfacePlanes: true,
          supportsLightEstimation: true,
          supportsGyroParallax: true,
          platformLabel: 'Android (Diorama Mode)',
          readinessSummary: 'Gyro 2.5D Sanctuary Stage ready (Camera optional)',
        );

      case TargetPlatform.iOS:
        if (hasNativeArPlugin) {
          return const ArCapabilityReport(
            resolvedMode: ArCapabilityMode.arkit,
            supportsHardwareTracking: true,
            supportsSurfacePlanes: true,
            supportsLightEstimation: true,
            supportsGyroParallax: true,
            platformLabel: 'iOS (ARKit)',
            readinessSummary: 'ARKit LiDAR plane & true-tone light probe ready',
          );
        }
        return const ArCapabilityReport(
          resolvedMode: ArCapabilityMode.dioramaFallback,
          supportsHardwareTracking: false,
          supportsSurfacePlanes: true,
          supportsLightEstimation: true,
          supportsGyroParallax: true,
          platformLabel: 'iOS (Diorama Mode)',
          readinessSummary: 'Gyro 2.5D Sanctuary Stage ready (Camera optional)',
        );

      case TargetPlatform.windows:
      case TargetPlatform.macOS:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        return ArCapabilityReport(
          resolvedMode: ArCapabilityMode.dioramaFallback,
          supportsHardwareTracking: false,
          supportsSurfacePlanes: true,
          supportsLightEstimation: true,
          supportsGyroParallax: true,
          platformLabel: 'Desktop (${_platform.name})',
          readinessSummary:
              'Desktop 2.5D Pointer Parallax Diorama Mode active cleanly',
        );
    }
  }

  @override
  Future<ArSurfacePlane> detectPrimarySurface() async {
    return const ArSurfacePlane(
      planeId: 'desk_surface_primary',
      centerX: 0.0,
      centerY: 0.0,
      extentWidthMeters: 1.35,
      extentDepthMeters: 0.85,
    );
  }

  @override
  Future<ArLightEstimate> readAmbientLight() async {
    final hour = DateTime.now().hour;
    if (hour >= 6 && hour < 10) {
      return const ArLightEstimate(ambientLux: 360.0, colorTemperatureKelvin: 4400);
    }
    if (hour >= 10 && hour < 18) {
      return const ArLightEstimate(ambientLux: 620.0, colorTemperatureKelvin: 5800);
    }
    return const ArLightEstimate(ambientLux: 220.0, colorTemperatureKelvin: 3400);
  }

  @override
  ArAnchorTransform resolveAnchorForSpecies(String speciesId) {
    final cleanId = speciesId.trim().isEmpty ? 'red_panda' : speciesId.trim();
    return ArAnchorTransform(
      speciesId: cleanId,
      scale: 1.0,
      yawRadians: 0.0,
      offsetX: 0.0,
      offsetY: 0.0,
      offsetZ: 0.0,
    );
  }

  /// Maps clamped 2.5D gyro/pointer tilt into crisp screen parallax offsets.
  Offset computeGyroParallaxOffset(
    ArDioramaTiltSample tilt, {
    double maxShiftPx = 22.0,
    bool reducedMotion = false,
  }) {
    if (reducedMotion) return Offset.zero;
    return Offset(
      (tilt.rollRadians / 0.6) * maxShiftPx,
      (tilt.pitchRadians / 0.6) * maxShiftPx,
    );
  }
}
