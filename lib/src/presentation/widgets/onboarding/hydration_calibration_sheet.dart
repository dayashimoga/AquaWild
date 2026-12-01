import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/audio_haptics_service.dart';
import '../../../core/services/smart_reminder_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/exotic_animal.dart';
import '../../../domain/models/hydration_calibration.dart';
import '../../controllers/onboarding_calibration_controller.dart';
import '../biomes/companion_avatar_renderer.dart';

/// Interactive 3-Step Hydration Calibration & Companion Matchmaker Wizard:
/// 1) Body weight, activity intensity & climate formula goal preview
/// 2) Living Sanctuary vibe quiz & starter companion matcher
/// 3) Circadian wake/sleep anchors & live schedule confirmation
class HydrationCalibrationSheet extends ConsumerStatefulWidget {
  final VoidCallback? onCompleted;
  final bool asFullScreen;

  const HydrationCalibrationSheet({
    super.key,
    this.onCompleted,
    this.asFullScreen = false,
  });

  static Future<void> show(
    BuildContext context, {
    VoidCallback? onCompleted,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => HydrationCalibrationSheet(onCompleted: onCompleted),
    );
  }

  @override
  ConsumerState<HydrationCalibrationSheet> createState() =>
      _HydrationCalibrationSheetState();
}

class _HydrationCalibrationSheetState
    extends ConsumerState<HydrationCalibrationSheet> {
  int _stepIndex = 0;

  void _shiftTime(TimeOfDay current, int deltaMinutes, bool isWake) {
    final total = ((current.hour * 60 + current.minute) + deltaMinutes + 1440) % 1440;
    final shifted = TimeOfDay(hour: total ~/ 60, minute: total % 60);
    unawaited(AudioHapticsService.playTap());
    final notifier = ref.read(onboardingCalibrationProvider.notifier);
    if (isWake) {
      notifier.updateCircadianWindow(wakeTime: shifted);
    } else {
      notifier.updateCircadianWindow(sleepTime: shifted);
    }
  }

  Future<void> _commitAndFinish() async {
    unawaited(AudioHapticsService.playGoalCelebration());
    await ref.read(onboardingCalibrationProvider.notifier).applyCalibration();
    if (!mounted) return;
    if (!widget.asFullScreen && Navigator.canPop(context)) {
      Navigator.pop(context);
    }
    widget.onCompleted?.call();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(onboardingCalibrationProvider);
    final notifier = ref.read(onboardingCalibrationProvider.notifier);
    final media = MediaQuery.of(context);
    final maxH = widget.asFullScreen
        ? media.size.height
        : math.min(720.0, media.size.height * 0.92);

    final Widget sheetBody = Container(
      constraints: BoxConstraints(maxHeight: maxH),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: widget.asFullScreen
            ? BorderRadius.zero
            : const BorderRadius.vertical(top: Radius.circular(32)),
        border: widget.asFullScreen
            ? null
            : const Border(
                top: BorderSide(color: AppColors.cardGlassBorderDark, width: 1.5),
              ),
      ),
      child: SafeArea(
        top: widget.asFullScreen,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!widget.asFullScreen)
                Center(
                  child: Container(
                    width: 48,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              if (!widget.asFullScreen) const SizedBox(height: 12),

              // Header & Step Indicator
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sanctuary Goal Calibration',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Tailor daily hydration science & your companion match',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Colors.white60, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  if (!widget.asFullScreen)
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, color: Colors.white70),
                      tooltip: 'Close Calibration',
                    ),
                ],
              ),
              const SizedBox(height: 12),

              // 3-Step Pill Bar
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _buildStepPill(0, '1. Physiology'),
                  _buildStepPill(1, '2. Matchmaker'),
                  _buildStepPill(2, '3. Circadian'),
                ],
              ),
              const SizedBox(height: 16),

              // Live Daily Target Banner
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.cyanPrimary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppColors.cyanPrimary.withValues(alpha: 0.45),
                  ),
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    const Text(
                      'Calibrated Daily Goal',
                      style: TextStyle(
                        color: Colors.white70,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      '${profile.recommendedDailyGoalMl} ml / day',
                      style: const TextStyle(
                        color: AppColors.cyanPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (_stepIndex == 0) _buildPhysiologyStep(profile, notifier),
              if (_stepIndex == 1) _buildMatchmakerStep(profile, notifier),
              if (_stepIndex == 2) _buildCircadianStep(profile),

              const SizedBox(height: 18),

              // Step Footer Navigation
              Row(
                children: [
                  if (_stepIndex > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          unawaited(AudioHapticsService.playTap());
                          setState(() => _stepIndex--);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white70,
                          side: const BorderSide(color: Colors.white24),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text('Back'),
                      ),
                    ),
                  if (_stepIndex > 0) const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_stepIndex < 2) {
                          unawaited(AudioHapticsService.playTap());
                          setState(() => _stepIndex++);
                        } else {
                          unawaited(_commitAndFinish());
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.cyanPrimary,
                        foregroundColor: AppColors.surfaceAbyssal,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _stepIndex < 2
                              ? 'Continue'
                              : 'Apply & Enter Sanctuary',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (widget.asFullScreen) {
      return Scaffold(
        backgroundColor: AppColors.surfaceDark,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: sheetBody,
          ),
        ),
      );
    }

    return sheetBody;
  }

  Widget _buildStepPill(int index, String label) {
    final active = _stepIndex == index;
    final done = _stepIndex > index;
    return ChoiceChip(
      label: Text(label),
      selected: active,
      onSelected: (_) {
        unawaited(AudioHapticsService.playTap());
        setState(() => _stepIndex = index);
      },
      selectedColor: AppColors.cyanPrimary.withValues(alpha: 0.25),
      backgroundColor:
          done ? Colors.teal.withValues(alpha: 0.20) : const Color(0xFF162947),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: active ? FontWeight.bold : FontWeight.w500,
        color: active ? AppColors.cyanPrimary : Colors.white70,
      ),
      side: BorderSide(
        color: active
            ? AppColors.cyanPrimary
            : (done ? Colors.tealAccent.withValues(alpha: 0.4) : Colors.white12),
      ),
    );
  }

  Widget _buildPhysiologyStep(
    HydrationCalibrationProfile profile,
    OnboardingCalibrationNotifier notifier,
  ) {
    final lbs = (profile.weightKg * 2.20462).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            Text(
              'Body Weight: ${profile.weightKg.round()} kg ($lbs lbs)',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Decrease weight 5 kg',
                  onPressed: () =>
                      notifier.updateWeightKg(profile.weightKg - 5.0),
                  icon: const Icon(Icons.remove_circle_outline,
                      color: Colors.white70, size: 20),
                ),
                IconButton(
                  tooltip: 'Increase weight 5 kg',
                  onPressed: () =>
                      notifier.updateWeightKg(profile.weightKg + 5.0),
                  icon: const Icon(Icons.add_circle_outline,
                      color: AppColors.cyanPrimary, size: 20),
                ),
              ],
            ),
          ],
        ),
        Semantics(
          slider: true,
          label: 'Body weight in kilograms',
          value: '${profile.weightKg.round()} kilograms',
          child: Slider(
            value: profile.weightKg,
            min: 35,
            max: 160,
            divisions: 125,
            activeColor: AppColors.cyanPrimary,
            onChanged: notifier.updateWeightKg,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Daily Activity Intensity',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ActivityIntensity.values.map((item) {
            final selected = profile.activity == item;
            return ChoiceChip(
              label: Text('${item.label} (+${item.bonusMl}ml)'),
              selected: selected,
              onSelected: (_) => notifier.updateActivity(item),
              selectedColor: AppColors.cyanPrimary.withValues(alpha: 0.25),
              labelStyle: TextStyle(
                color: selected ? Colors.white : Colors.white70,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        const Text(
          'Local Climate & Humidity',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ClimateExposure.values.map((item) {
            final selected = profile.climate == item;
            return ChoiceChip(
              label: Text('${item.label} (+${item.bonusMl}ml)'),
              selected: selected,
              onSelected: (_) => notifier.updateClimate(item),
              selectedColor: AppColors.cyanPrimary.withValues(alpha: 0.25),
              labelStyle: TextStyle(
                color: selected ? Colors.white : Colors.white70,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildMatchmakerStep(
    HydrationCalibrationProfile profile,
    OnboardingCalibrationNotifier notifier,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Choose Your Habitat Atmosphere',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Your vibe unlocks a tailored starter companion to care for.',
          style: TextStyle(color: Colors.white60, fontSize: 12),
        ),
        const SizedBox(height: 12),
        ...SanctuaryVibePreference.values.map((vibe) {
          final animal = ExoticAnimal.findById(vibe.matchedAnimalId);
          final selected = profile.vibePreference == vibe;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: () {
                unawaited(AudioHapticsService.playTap());
                notifier.updateVibe(vibe);
              },
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: selected
                      ? animal.accentColor.withValues(alpha: 0.20)
                      : const Color(0xFF162947),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: selected ? animal.accentColor : Colors.white12,
                    width: selected ? 1.8 : 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    CompanionAvatarRenderer(
                      animal: animal,
                      size: 52,
                      isSelected: selected,
                      animate: false,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            animal.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            vibe.label,
                            style: TextStyle(
                              color: animal.accentColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            vibe.description,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (selected)
                      const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.cyanPrimary,
                      ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildCircadianStep(HydrationCalibrationProfile profile) {
    final schedule = SmartReminderService().generateCircadianSchedule(
      dailyTargetMl: profile.recommendedDailyGoalMl.toDouble(),
      currentIntakeMl: 0,
      wakeTime: profile.wakeTime,
      sleepTime: profile.sleepTime,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Align Gentle Reminder Anchors',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            _buildTimeAnchorChip(
              title: 'Wake-Up',
              timeText: profile.wakeTime.format(context),
              onMinus: () => _shiftTime(profile.wakeTime, -30, true),
              onPlus: () => _shiftTime(profile.wakeTime, 30, true),
            ),
            _buildTimeAnchorChip(
              title: 'Sleep Wind-Down',
              timeText: profile.sleepTime.format(context),
              onMinus: () => _shiftTime(profile.sleepTime, -30, false),
              onPlus: () => _shiftTime(profile.sleepTime, 30, false),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'Generated Daily Pacing Windows:',
          style: TextStyle(
            color: Colors.white70,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 8),
        ...schedule.map(
          (slot) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  slot.targetTime.format(context),
                  style: const TextStyle(
                    color: AppColors.cyanPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                Text(
                  slot.title,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
                Text(
                  '+${slot.recommendedVolumeMl}ml',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTimeAnchorChip({
    required String title,
    required String timeText,
    required VoidCallback onMinus,
    required VoidCallback onPlus,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF162947),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 4,
        runSpacing: 2,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: const TextStyle(color: Colors.white60, fontSize: 10),
              ),
              Text(
                timeText,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: '$title earlier 30 min',
            onPressed: onMinus,
            icon: const Icon(Icons.remove, size: 16, color: Colors.white70),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: '$title later 30 min',
            onPressed: onPlus,
            icon: const Icon(Icons.add, size: 16, color: AppColors.cyanPrimary),
          ),
        ],
      ),
    );
  }
}
