import 'dart:async';
import 'package:aquawild/src/core/constants/app_constants.dart';
import 'package:aquawild/src/core/theme/app_colors.dart';
import 'package:aquawild/src/domain/models/wildlife_catalog_v3.dart';
import 'package:aquawild/src/presentation/controllers/wildlife_rotation_controller.dart';
import 'package:aquawild/src/presentation/widgets/onboarding/hydration_calibration_sheet.dart';
import 'package:aquawild/src/presentation/widgets/pool/interactive_pool_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Launch screen displaying the detailed animated SVG Red Panda relaxing
/// on a floating tube over top-view procedural pool water with realistic
/// floating physics, ripples, reflections, shadows, parallax, particles,
/// and seamless Hero transition to the hydration studio.
class LaunchScreen extends StatelessWidget {
  const LaunchScreen({super.key});

  WildlifeSpeciesEntry? _resolveDailyVisitingBird(BuildContext context) {
    final hasScope =
        context.findAncestorWidgetOfExactType<UncontrolledProviderScope>() !=
            null;
    if (!hasScope) return null;
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      return container.read(wildlifeRotationProvider).currentRotation.dailyVisitingBird;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final visitingBird = _resolveDailyVisitingBird(context);
    return Scaffold(
      backgroundColor: AppColors.surfaceAbyssal,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Interactive 60/120 FPS Procedural Pool Simulation & Daily Rotated Bird Visitor
          InteractivePoolView(
            visitingBird: visitingBird,
            onDiveInPressed: () => context.go('/home'),
          ),

          // 2. Top Status Pill (Non-blocking alignment)
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.cardGlassDark,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: AppColors.cardGlassBorderDark,
                      width: 1,
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.waves_rounded,
                        size: 16,
                        color: AppColors.cyanPrimary,
                      ),
                      SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Bamboo Misty Springs • Relax Mode',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // 3. Bottom Modern-Futuristic Call-To-Action Card (Non-blocking alignment)
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 14.0),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceAbyssal.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(32),
                        border: Border.all(
                          color: AppColors.cardGlassBorderDark,
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.cyanPrimary.withValues(alpha: 0.15),
                            blurRadius: 32,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            AppConstants.appName,
                            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.2,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Track hydration, evolve exotic animal companions & restore living biomes.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Colors.white70,
                                ),
                          ),
                          const SizedBox(height: 14),
                          ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 52),
                            child: SizedBox(
                              width: double.infinity,
                              child: Semantics(
                                button: true,
                                label: 'Dive into hydration habitat',
                                child: ElevatedButton(
                                  autofocus: true,
                                  onPressed: () => context.go('/home'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.cyanPrimary,
                                    foregroundColor: AppColors.surfaceAbyssal,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(28),
                                    ),
                                    elevation: 4,
                                  ),
                                  child: const FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          'Dive Into Habitat',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                        SizedBox(width: 8),
                                        Icon(Icons.arrow_forward_rounded, size: 20),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: Semantics(
                              button: true,
                              label: 'Personalize daily hydration goal and match sanctuary companion',
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  unawaited(
                                    HydrationCalibrationSheet.show(
                                      context,
                                      onCompleted: () => context.go('/home'),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.tune_rounded, size: 17),
                                label: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text('Personalize Goal & Companion'),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: BorderSide(
                                    color: AppColors.cyanPrimary.withValues(alpha: 0.45),
                                  ),
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Tap pool to swim Ruby • Tap Ruby to pet • Move cursor to guide hazel gaze',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 11, color: Colors.white54),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
