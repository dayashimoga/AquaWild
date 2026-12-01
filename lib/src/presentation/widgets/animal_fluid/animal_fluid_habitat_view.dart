import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/audio_haptics_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/beverage_type.dart';
import '../../controllers/animal_habitat_controller.dart';
import '../../controllers/beverage_preferences_controller.dart';
import '../../controllers/hydration_controller.dart';
import '../../controllers/personalization_controller.dart';
import '../beverages/hydration_log_feedback.dart';
import 'animal_fluid_vessel_painter.dart';
import 'custom_numeric_keypad_modal.dart';
import 'interactive_pour_sheet.dart';
import 'wave_column_solver.dart';

/// Centerpiece interactive animal fluid vessel:
/// - 64-column coupled shallow-water wave solver
/// - Density-stratified multi-beverage liquid layers
/// - Tap-to-slosh impulses & Long-Press Continuous Pour with live readout
/// - Overflow-free Pour sheet & numeric keypad triggers with Undo toast
class AnimalFluidHabitatView extends ConsumerStatefulWidget {
  const AnimalFluidHabitatView({super.key});

  @override
  ConsumerState<AnimalFluidHabitatView> createState() =>
      _AnimalFluidHabitatViewState();
}

class _AnimalFluidHabitatViewState extends ConsumerState<AnimalFluidHabitatView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ticker;
  late final WaveColumnSolver _waveSolver;
  late final ValueNotifier<double> _livePourMlNotifier;
  double _timeSeconds = 0.0;
  int _lastEntryCount = 0;
  double _interactionPulse = 0.0;
  double _displayedFillFraction = 0.0;
  double _fillVelocity = 0.0;
  bool _hasInitializedFill = false;
  bool _isContinuousPouring = false;
  int _pourColumn = 32;
  int _lastPourTickStep = 0;

  @override
  void initState() {
    super.initState();
    _waveSolver = WaveColumnSolver(columnCount: 64);
    _livePourMlNotifier = ValueNotifier<double>(0.0);
    _ticker = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat();
  }

  @override
  void dispose() {
    _isContinuousPouring = false;
    _livePourMlNotifier.dispose();
    _ticker.dispose();
    super.dispose();
  }

  void _triggerSplash(double fillHeight, [int col = 32]) {
    _waveSolver.splash(col, 22.0);
    AudioHapticsService.instance.onDrinkLogged();
  }

  void _startContinuousPour(Offset localPosition, double vesselWidth) {
    _pourColumn = ((localPosition.dx / vesselWidth) * 64).floor().clamp(4, 59);
    _lastPourTickStep = 0;
    _isContinuousPouring = true;
    _interactionPulse = 1.0;
    _livePourMlNotifier.value = 25.0;
    _waveSolver.splash(_pourColumn, 14.0);
    AudioHapticsService.instance.onKeypadPress();
  }

  void _updateContinuousPourColumn(Offset localPosition, double vesselWidth) {
    if (!_isContinuousPouring) return;
    _pourColumn = ((localPosition.dx / vesselWidth) * 64).floor().clamp(4, 59);
  }

  void _endContinuousPour(BuildContext context, BeverageType activePourBeverage) {
    if (!_isContinuousPouring) return;
    _isContinuousPouring = false;
    final rawMl = _livePourMlNotifier.value;
    _livePourMlNotifier.value = 0.0;
    final snappedMl = ((rawMl / 10.0).round() * 10.0).clamp(20.0, 1000.0);
    HydrationLogFeedback.logWithUndoToast(
      context: context,
      ref: ref,
      beverage: activePourBeverage,
      volumeMl: snappedMl,
      sourceTag: 'Vessel Pour',
    );
  }

  void _cancelContinuousPour() {
    _isContinuousPouring = false;
    _livePourMlNotifier.value = 0.0;
  }

  void _openPourSheet(BuildContext context, BeverageType beverage) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => InteractivePourSheet(
        initialBeverage: beverage,
        onBeveragePourConfirmed: (selectedBev, volumeMl) {
          HydrationLogFeedback.logWithUndoToast(
            context: context,
            ref: ref,
            beverage: selectedBev,
            volumeMl: volumeMl,
            sourceTag: 'Pour Studio',
          );
          _triggerSplash(ref.read(hydrationProvider).goal.progressFraction);
        },
        onPourConfirmed: (_) {},
      ),
    );
  }

  void _openKeypadModal(BuildContext context, BeverageType beverage) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CustomNumericKeypadModal(
        beverage: beverage,
        onAmountConfirmed: (volumeMl) {
          HydrationLogFeedback.logWithUndoToast(
            context: context,
            ref: ref,
            beverage: beverage,
            volumeMl: volumeMl,
            sourceTag: 'Exact Keypad',
          );
          _triggerSplash(ref.read(hydrationProvider).goal.progressFraction);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hydrationState = ref.watch(hydrationProvider);
    final habitatState = ref.watch(animalHabitatProvider);
    final beveragePrefs = ref.watch(beveragePreferencesProvider);
    final activePourBeverage = beveragePrefs.activePourBeverage;
    final activeAnimal = habitatState.activeAnimal;
    final progressFraction = hydrationState.goal.progressFraction;
    final int effectiveGoalMl = math.max(1, hydrationState.goal.effectiveGoalMl);
    final personalization = ref.watch(personalizationProvider);
    final bool reducedMotion = MediaQuery.disableAnimationsOf(context) ||
        personalization.sensory.forceReducedMotion;

    // Initial sync of fill level
    if (!_hasInitializedFill) {
      _displayedFillFraction = progressFraction;
      _hasInitializedFill = true;
    }

    // Trigger splash wave whenever a new drink is logged
    if (hydrationState.entries.length > _lastEntryCount) {
      _lastEntryCount = hydrationState.entries.length;
      _triggerSplash(progressFraction);
    } else {
      _lastEntryCount = hydrationState.entries.length;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final double vesselWidth = math.min(constraints.maxWidth * 0.88, 320.0);
        final double vesselHeight = vesselWidth * 1.15;

        return AnimatedBuilder(
          animation: _ticker,
          builder: (context, child) {
            _timeSeconds += 0.016;
            const double dt = 0.016;

            if (_isContinuousPouring) {
              // Continuous pour stream (~180 ml/sec, capped at 1000 ml per hold)
              final double nextMl =
                  (_livePourMlNotifier.value + (dt * 180.0)).clamp(25.0, 1000.0);
              _livePourMlNotifier.value = nextMl;
              _interactionPulse = 0.85;

              final int tickStep = (nextMl / 50.0).floor();
              if (tickStep > _lastPourTickStep) {
                _lastPourTickStep = tickStep;
                AudioHapticsService.instance.onSliderTick();
              }

              if (!reducedMotion) {
                _waveSolver.splash(_pourColumn, 3.6);
              }
            }

            final double previewNetMl = _isContinuousPouring
                ? activePourBeverage.calculateNetHydration(
                    _livePourMlNotifier.value,
                  )
                : 0.0;
            final double targetFillFraction = ((hydrationState.goal.netHydrationMl +
                        previewNetMl) /
                    effectiveGoalMl)
                .clamp(0.0, 1.0);

            if (reducedMotion) {
              _displayedFillFraction = targetFillFraction;
              _fillVelocity = 0.0;
            } else {
              _waveSolver.step(dt: 1.0);
              if (!_isContinuousPouring) {
                _interactionPulse = math.max(0.0, _interactionPulse - 0.04);
              }

              // Smooth critically-damped spring-damper interpolation for fill level
              final double fillDelta =
                  targetFillFraction - _displayedFillFraction;
              if (fillDelta.abs() > 0.0005) {
                // Hooke's spring constant k=16.0, damping c=8.5 for smooth zero-overshoot rise
                final double springAcc =
                    (fillDelta * 16.0) - (_fillVelocity * 8.5);
                _fillVelocity += springAcc * dt;
                _displayedFillFraction += _fillVelocity * dt;

                // Continuous pour stream ripple excitation during active liquid level rise
                if (_fillVelocity.abs() > 0.02) {
                  final int rippleCol =
                      24 + ((_timeSeconds * 12).floor() % 16);
                  _waveSolver.splash(rippleCol, _fillVelocity * 2.8);
                }
              } else {
                _displayedFillFraction = targetFillFraction;
                _fillVelocity = 0.0;
              }
            }

            return Column(
              children: [
                // Animal Fluid Silhouette Vessel Canvas
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    key: const Key('animal_fluid_vessel_gesture'),
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (details) {
                      final int col =
                          ((details.localPosition.dx / vesselWidth) * 64)
                              .floor()
                              .clamp(0, 63);
                      _triggerSplash(progressFraction, col);
                      _interactionPulse = 1.0;
                    },
                    onLongPressStart: (details) => _startContinuousPour(
                      details.localPosition,
                      vesselWidth,
                    ),
                    onLongPressMoveUpdate: (details) =>
                        _updateContinuousPourColumn(
                      details.localPosition,
                      vesselWidth,
                    ),
                    onLongPressEnd: (_) =>
                        _endContinuousPour(context, activePourBeverage),
                    onLongPressCancel: _cancelContinuousPour,
                    child: Semantics(
                      label:
                          '${activeAnimal.name} hydration container: ${hydrationState.goal.netHydrationMl.toInt()} of ${hydrationState.goal.effectiveGoalMl} ml consumed (${hydrationState.goal.progressPercent}%). Tap to slosh liquid waves. Press and hold to continuously pour ${activePourBeverage.name}.',
                      button: true,
                      child: SizedBox(
                        width: vesselWidth,
                        height: vesselHeight,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            CustomPaint(
                              size: Size(vesselWidth, vesselHeight),
                              painter: AnimalFluidVesselPainter(
                                animalId: activeAnimal.id,
                                fillFraction: _displayedFillFraction,
                                stratifiedLayers:
                                    hydrationState.stratifiedLayers,
                                waveSolver: _waveSolver,
                                time: _timeSeconds,
                                accentColor: activeAnimal.accentColor,
                                reducedMotion: reducedMotion,
                                interactionPulse: _interactionPulse,
                                equippedAccessoryId:
                                    personalization.equippedAccessoryId,
                              ),
                            ),
                            Positioned(
                              top: 6,
                              left: 8,
                              right: 8,
                              child: ValueListenableBuilder<double>(
                                valueListenable: _livePourMlNotifier,
                                builder: (context, pourMl, _) {
                                  if (pourMl <= 0) {
                                    return const SizedBox.shrink();
                                  }
                                  return Center(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.surfaceAbyssal
                                            .withValues(alpha: 0.92),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color:
                                              activePourBeverage.primaryColor,
                                          width: 1.5,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            activePourBeverage.iconEmoji,
                                            style: const TextStyle(fontSize: 14),
                                          ),
                                          const SizedBox(width: 6),
                                          Flexible(
                                            child: Text(
                                              'Pouring ${activePourBeverage.name.split(' ').first} +${pourMl.round()} ml',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                                color: activePourBeverage
                                                    .primaryColor,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Tap wave to slosh • Hold to pour ${activePourBeverage.name.split(' ').first}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.white60,
                  ),
                ),
                const SizedBox(height: 10),

                // Interactive Custom Pour & Precision Keypad Action Row
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    Semantics(
                      button: true,
                      label: 'Open custom pour studio',
                      child: OutlinedButton.icon(
                        onPressed: () => _openPourSheet(
                          context,
                          activePourBeverage,
                        ),
                        icon: const Icon(Icons.water_drop, size: 16),
                        label: const Text('Custom Pour'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.cyanPrimary,
                          side: const BorderSide(color: AppColors.cyanPrimary),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: 'Open precision numeric keypad',
                      child: OutlinedButton.icon(
                        onPressed: () => _openKeypadModal(
                          context,
                          activePourBeverage,
                        ),
                        icon: const Icon(Icons.dialpad, size: 16),
                        label: const Text('Exact Keypad'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white70,
                          side: const BorderSide(color: Colors.white24),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }
}
