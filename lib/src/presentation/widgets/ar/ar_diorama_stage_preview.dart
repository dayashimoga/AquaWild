import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/ar_sanctuary_bridge_service.dart';
import '../../../core/services/audio_haptics_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/ar_sanctuary_models.dart';
import '../../controllers/animal_habitat_controller.dart';
import '../../controllers/ar_sanctuary_controller.dart';
import '../../controllers/hydration_controller.dart';
import '../../controllers/personalization_controller.dart';
import '../../controllers/wildlife_rotation_controller.dart';
import '../beverages/hydration_log_feedback.dart';
import '../biomes/companion_avatar_renderer.dart';
import '../../../domain/models/beverage_type.dart';

/// Interactive In-App AR Habitat Preview & 2.5D Desk Diorama Stage Modal.
/// Supports placing the active companion & daily visiting bird beside a live
/// translucent Desk Hydration Glass with tap-to-interact ripples and Web/Desktop
/// camera-free permission fallbacks.
class ArDioramaStagePreviewSheet extends ConsumerWidget {
  const ArDioramaStagePreviewSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const ArDioramaStagePreviewSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final arState = ref.watch(arSanctuaryProvider);
    final notifier = ref.read(arSanctuaryProvider.notifier);
    final companion = ref.watch(animalHabitatProvider).activeAnimal;
    final visitor =
        ref.watch(wildlifeRotationProvider).currentRotation.dailyVisitingBird;
    final hydration = ref.watch(hydrationProvider);
    final personalization = ref.watch(personalizationProvider);
    final reducedMotion = MediaQuery.disableAnimationsOf(context) ||
        personalization.sensory.forceReducedMotion;

    const bridge = PlatformArSanctuaryBridge();
    final parallax = bridge.computeGyroParallaxOffset(
      arState.tilt,
      reducedMotion: reducedMotion,
    );
    final intensity = arState.lightEstimate.normalizedIntensity;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.92,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF0A172D).withValues(alpha: 0.98),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(
          color: AppColors.cyanPrimary.withValues(alpha: 0.4),
          width: 1.5,
        ),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 14,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),

            Row(
              children: [
                const Expanded(
                  child: Text(
                    '🧊 AR Spatial Bridge & Desk Glass Preview',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Close AR Bridge Preview',
                  icon: const Icon(Icons.close_rounded, color: Colors.white70),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),

            // Capability & Camera Fallback Status Pill
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF132946),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.cyanPrimary.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      Text(
                        '${arState.capabilityReport.platformLabel} • ${arState.capabilityReport.resolvedMode.name}',
                        style: const TextStyle(
                          color: AppColors.cyanPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        '${arState.lightEstimate.ambientLux.round()} lx • ${arState.lightEstimate.colorTemperatureKelvin}K',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${arState.capabilityReport.readinessSummary} • ${arState.cameraPermissionState.label}',
                    style: const TextStyle(color: Colors.white60, fontSize: 11),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Environmental & Camera-Free Fallback Guardrail Notice
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF102A43),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFF26A69A).withValues(alpha: 0.45),
                ),
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    '🛡️ Keep desk space clear of hot liquids • Web/Desktop runs camera-free safely',
                    style: TextStyle(color: Color(0xFF80CBC4), fontSize: 11),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.videocam_off_outlined, size: 14),
                    label: const Text('Camera / Fallback Check', style: TextStyle(fontSize: 11)),
                    onPressed: () {
                      AudioHapticsService.playTap();
                      notifier.requestCameraOrFallbackPermission();
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Interactive 2.5D Desk Glass & Placed Creature / Visiting Bird Stage
            GestureDetector(
              onTap: () {
                AudioHapticsService.playTap();
                if (!arState.isPlacedOnDesk) {
                  notifier.placeCreatureOnDesk();
                } else {
                  notifier.triggerPlacedCreatureInteraction();
                }
              },
              onPanUpdate: (details) {
                notifier.updateDioramaTilt(
                  pitchRadians: (arState.tilt.pitchRadians +
                          details.delta.dy * 0.008)
                      .clamp(-0.6, 0.6),
                  rollRadians: (arState.tilt.rollRadians +
                          details.delta.dx * 0.008)
                      .clamp(-0.6, 0.6),
                  reducedMotion: reducedMotion,
                );
              },
              child: Container(
                constraints: const BoxConstraints(minHeight: 205),
                clipBehavior: Clip.antiAlias,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color.lerp(
                        const Color(0xFF0A1D37),
                        const Color(0xFF1D4E68),
                        intensity - 0.5,
                      )!,
                      const Color(0xFF071224),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white12),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _SurfacePlaneGridPainter(
                          tilt: reducedMotion
                              ? ArDioramaTiltSample.zero
                              : arState.tilt,
                          accentColor: AppColors.cyanPrimary,
                        ),
                      ),
                    ),
                    Transform.translate(
                      offset: parallax +
                          Offset(arState.anchor.offsetX * 90.0, 0.0),
                      child: Transform.scale(
                        scale: arState.anchor.scale.clamp(0.6, 1.5),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Wrap(
                              spacing: 14,
                              runSpacing: 8,
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.end,
                              children: [
                                // Placed Sanctuary Companion (Tap-to-Interact)
                                Semantics(
                                  button: true,
                                  label:
                                      'Tap ${companion.name} placed beside desk glass to interact',
                                  child: InkWell(
                                    onTap: () {
                                      AudioHapticsService.playTap();
                                      notifier.placeCreatureOnDesk(
                                        offsetX: arState.anchor.offsetX,
                                      );
                                      notifier.triggerPlacedCreatureInteraction();
                                    },
                                    child: CompanionAvatarRenderer(
                                      animal: companion,
                                      size: 76,
                                      isUnlocked: true,
                                      animate: !reducedMotion,
                                    ),
                                  ),
                                ),

                                // Live Desk Hydration Glass beside companion
                                SizedBox(
                                  width: 44,
                                  height: 68,
                                  child: CustomPaint(
                                    painter: _DeskGlassPainter(
                                      fillFraction:
                                          hydration.goal.progressFraction,
                                    ),
                                  ),
                                ),

                                // Visiting Exotic Bird beside the glass
                                if (arState.showVisitingBird)
                                  Semantics(
                                    button: true,
                                    label:
                                        'Tap visiting bird ${visitor.animal.name} beside desk glass',
                                    child: InkWell(
                                      onTap: () {
                                        AudioHapticsService.playTap();
                                        notifier.triggerPlacedCreatureInteraction(
                                          isBird: true,
                                          visitorName: visitor.animal.name,
                                        );
                                      },
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            visitor.animal.avatarEmoji,
                                            style: const TextStyle(fontSize: 28),
                                          ),
                                          Text(
                                            visitor.animal.name,
                                            style: const TextStyle(
                                              color: Color(0xFFFFD54F),
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              arState.lastInteractionMessage ??
                                  'Desk Anchor: ${arState.surfacePlane.extentWidthMeters.toStringAsFixed(2)}m × ${arState.surfacePlane.extentDepthMeters.toStringAsFixed(2)}m • Tap companion or bird!',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Placement & Scale Sliders
            Text(
              'Anchor Scale (${arState.anchor.scale.toStringAsFixed(2)}x) & Desk Position',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            Slider(
              value: arState.anchor.scale,
              min: 0.6,
              max: 1.5,
              divisions: 9,
              label: '${arState.anchor.scale.toStringAsFixed(2)}x',
              onChanged: (v) => notifier.updateAnchor(scale: v),
            ),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              children: [
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.cyanPrimary,
                    foregroundColor: Colors.black,
                  ),
                  icon: const Icon(Icons.location_on_rounded, size: 16),
                  label: Text(
                    arState.isPlacedOnDesk
                        ? 'Re-Center Beside Glass'
                        : 'Place Beside Glass',
                  ),
                  onPressed: () {
                    AudioHapticsService.playTap();
                    notifier.placeCreatureOnDesk();
                  },
                ),
                OutlinedButton.icon(
                  icon: Icon(
                    arState.showVisitingBird
                        ? Icons.flutter_dash_rounded
                        : Icons.visibility_off_outlined,
                    size: 16,
                  ),
                  label: Text(
                    arState.showVisitingBird ? 'Bird Visible' : 'Show Bird',
                  ),
                  onPressed: () {
                    AudioHapticsService.playTap();
                    notifier.toggleVisitingBird();
                  },
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.water_drop_rounded, size: 16),
                  label: const Text('Log 150ml Desk Sip'),
                  onPressed: () {
                    unawaited(
                      HydrationLogFeedback.logWithUndoToast(
                        context: context,
                        ref: ref,
                        beverage: BeverageType.pureWater,
                        volumeMl: 150.0,
                      ),
                    );
                  },
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.radar_rounded, size: 16),
                  label: Text(
                    arState.isScanning ? 'Scanning...' : 'Scan Surface & Light',
                  ),
                  onPressed: () {
                    AudioHapticsService.playTap();
                    unawaited(notifier.scanEnvironment());
                  },
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF26A69A),
                    foregroundColor: Colors.white,
                  ),
                  icon: Icon(
                    arState.safetyDisclaimerAccepted
                        ? Icons.verified_rounded
                        : Icons.health_and_safety_rounded,
                    size: 16,
                  ),
                  label: Text(
                    arState.safetyDisclaimerAccepted
                        ? 'Safety Guardrail Ready'
                        : 'Confirm Desk Space Safe',
                  ),
                  onPressed: () {
                    AudioHapticsService.playTap();
                    notifier.acceptSafetyDisclaimer();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DeskGlassPainter extends CustomPainter {
  final double fillFraction;

  _DeskGlassPainter({required this.fillFraction});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final glassPath = Path()
      ..moveTo(w * 0.14, h * 0.08)
      ..lineTo(w * 0.86, h * 0.08)
      ..lineTo(w * 0.76, h * 0.94)
      ..lineTo(w * 0.24, h * 0.94)
      ..close();

    final fillRatio = fillFraction.clamp(0.12, 1.0);
    final fillTop = h * 0.94 - (h * 0.80 * fillRatio);

    canvas.save();
    canvas.clipPath(glassPath);
    canvas.drawRect(
      Rect.fromLTRB(0, fillTop, w, h),
      Paint()..color = const Color(0xAA00E5FF),
    );
    canvas.restore();

    canvas.drawPath(
      glassPath,
      Paint()
        ..color = Colors.white70
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
  }

  @override
  bool shouldRepaint(covariant _DeskGlassPainter oldDelegate) =>
      oldDelegate.fillFraction != fillFraction;
}

class _SurfacePlaneGridPainter extends CustomPainter {
  final ArDioramaTiltSample tilt;
  final Color accentColor;

  _SurfacePlaneGridPainter({
    required this.tilt,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = accentColor.withValues(alpha: 0.22)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    final shiftX = tilt.rollRadians * 18.0;
    final shiftY = tilt.pitchRadians * 14.0;
    final horizonY = size.height * 0.56 + shiftY;

    for (int i = 0; i <= 4; i++) {
      final t = i / 4.0;
      final y = horizonY + t * (size.height - horizonY);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
    for (int i = -3; i <= 3; i++) {
      final topX = size.width * 0.5 + (i * 22.0) + shiftX * 0.4;
      final bottomX = size.width * 0.5 + (i * 58.0) + shiftX;
      canvas.drawLine(
        Offset(topX, horizonY),
        Offset(bottomX, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SurfacePlaneGridPainter oldDelegate) =>
      oldDelegate.tilt.pitchRadians != tilt.pitchRadians ||
      oldDelegate.tilt.rollRadians != tilt.rollRadians;
}
