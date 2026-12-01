/// Hardware or fallback AR tracking backend available on the current platform.
enum ArCapabilityMode {
  arCore,
  arkit,
  webXr,
  dioramaFallback,
}

/// Horizontal plane descriptor for placing sanctuary creatures on desks or floors.
class ArSurfacePlane {
  final String planeId;
  final double centerX;
  final double centerY;
  final double extentWidthMeters;
  final double extentDepthMeters;

  const ArSurfacePlane({
    required this.planeId,
    required this.centerX,
    required this.centerY,
    required this.extentWidthMeters,
    required this.extentDepthMeters,
  });

  Map<String, dynamic> toMap() => {
        'planeId': planeId,
        'centerX': centerX,
        'centerY': centerY,
        'extentWidthMeters': extentWidthMeters,
        'extentDepthMeters': extentDepthMeters,
      };

  factory ArSurfacePlane.fromMap(Map<String, dynamic> map) => ArSurfacePlane(
        planeId: map['planeId'] as String? ?? 'desk_plane_0',
        centerX: (map['centerX'] as num?)?.toDouble() ?? 0.0,
        centerY: (map['centerY'] as num?)?.toDouble() ?? 0.0,
        extentWidthMeters:
            (map['extentWidthMeters'] as num?)?.toDouble() ?? 1.2,
        extentDepthMeters:
            (map['extentDepthMeters'] as num?)?.toDouble() ?? 0.8,
      );
}

/// Real-world or simulated ambient light probe matching creature shading to room lighting.
class ArLightEstimate {
  final double ambientLux;
  final int colorTemperatureKelvin;

  const ArLightEstimate({
    this.ambientLux = 420.0,
    this.colorTemperatureKelvin = 5600,
  });

  /// Normalized brightness multiplier (`0.55..1.15`) derived from ambient lux.
  double get normalizedIntensity =>
      (0.55 + ((ambientLux.clamp(40.0, 1200.0) - 40.0) / 1160.0) * 0.60);

  /// Warmth ratio (`-1.0` warm candle 2700K .. `0.0` daylight 5600K .. `+1.0` cool 7500K).
  double get thermalShift =>
      ((colorTemperatureKelvin.clamp(2700, 7500) - 5600) / 2900.0);

  Map<String, dynamic> toMap() => {
        'ambientLux': ambientLux,
        'colorTemperatureKelvin': colorTemperatureKelvin,
      };

  factory ArLightEstimate.fromMap(Map<String, dynamic> map) => ArLightEstimate(
        ambientLux: (map['ambientLux'] as num?)?.toDouble() ?? 420.0,
        colorTemperatureKelvin:
            (map['colorTemperatureKelvin'] as num?)?.toInt() ?? 5600,
      );
}

/// Device spatial & AR capability readiness summary without native SDK linkage.
class ArCapabilityReport {
  final ArCapabilityMode resolvedMode;
  final bool supportsHardwareTracking;
  final bool supportsSurfacePlanes;
  final bool supportsLightEstimation;
  final bool supportsGyroParallax;
  final String platformLabel;
  final String readinessSummary;

  const ArCapabilityReport({
    required this.resolvedMode,
    required this.supportsHardwareTracking,
    required this.supportsSurfacePlanes,
    required this.supportsLightEstimation,
    required this.supportsGyroParallax,
    required this.platformLabel,
    required this.readinessSummary,
  });
}

/// Clamped pitch/roll/yaw input driving 2.5D diorama parallax simulation fallback.
class ArDioramaTiltSample {
  final double pitchRadians;
  final double rollRadians;
  final double yawRadians;

  const ArDioramaTiltSample({
    double pitchRadians = 0.0,
    double rollRadians = 0.0,
    double yawRadians = 0.0,
  })  : pitchRadians = pitchRadians < -0.6
            ? -0.6
            : (pitchRadians > 0.6 ? 0.6 : pitchRadians),
        rollRadians = rollRadians < -0.6
            ? -0.6
            : (rollRadians > 0.6 ? 0.6 : rollRadians),
        yawRadians = yawRadians < -0.8
            ? -0.8
            : (yawRadians > 0.8 ? 0.8 : yawRadians);

  static const ArDioramaTiltSample zero = ArDioramaTiltSample();
}

/// Spatial anchor transform for positioning an interactive wildlife companion in AR / 2.5D.
class ArAnchorTransform {
  final String speciesId;
  final double scale;
  final double yawRadians;
  final double offsetX;
  final double offsetY;
  final double offsetZ;

  const ArAnchorTransform({
    required this.speciesId,
    double scale = 1.0,
    this.yawRadians = 0.0,
    this.offsetX = 0.0,
    this.offsetY = 0.0,
    this.offsetZ = 0.0,
  }) : scale = scale < 0.3
            ? 0.3
            : (scale > 3.0 ? 3.0 : scale);

  ArAnchorTransform copyWith({
    String? speciesId,
    double? scale,
    double? yawRadians,
    double? offsetX,
    double? offsetY,
    double? offsetZ,
  }) {
    return ArAnchorTransform(
      speciesId: speciesId ?? this.speciesId,
      scale: scale ?? this.scale,
      yawRadians: yawRadians ?? this.yawRadians,
      offsetX: offsetX ?? this.offsetX,
      offsetY: offsetY ?? this.offsetY,
      offsetZ: offsetZ ?? this.offsetZ,
    );
  }

  Map<String, dynamic> toMap() => {
        'speciesId': speciesId,
        'scale': scale,
        'yawRadians': yawRadians,
        'offsetX': offsetX,
        'offsetY': offsetY,
        'offsetZ': offsetZ,
      };

  factory ArAnchorTransform.fromMap(Map<String, dynamic> map) =>
      ArAnchorTransform(
        speciesId: map['speciesId'] as String? ?? 'red_panda',
        scale: (map['scale'] as num?)?.toDouble() ?? 1.0,
        yawRadians: (map['yawRadians'] as num?)?.toDouble() ?? 0.0,
        offsetX: (map['offsetX'] as num?)?.toDouble() ?? 0.0,
        offsetY: (map['offsetY'] as num?)?.toDouble() ?? 0.0,
        offsetZ: (map['offsetZ'] as num?)?.toDouble() ?? 0.0,
      );
}

/// Session-level spatial bridge interface implemented per platform without raw dart:io imports.
abstract interface class ArSanctuaryBridge {
  ArCapabilityMode get capabilityMode;
  ArCapabilityReport inspectCapabilities();
  Future<ArSurfacePlane> detectPrimarySurface();
  Future<ArLightEstimate> readAmbientLight();
  ArAnchorTransform resolveAnchorForSpecies(String speciesId);
}
