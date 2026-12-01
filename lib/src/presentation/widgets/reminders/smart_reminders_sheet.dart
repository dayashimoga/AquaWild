import 'dart:async';
import 'package:aquawild/src/core/services/audio_haptics_service.dart';
import 'package:aquawild/src/core/services/smart_reminder_service.dart';
import 'package:aquawild/src/core/theme/app_colors.dart';
import 'package:aquawild/src/domain/models/beverage_type.dart';
import 'package:aquawild/src/domain/models/smart_reminder.dart';
import 'package:aquawild/src/presentation/controllers/hydration_controller.dart';
import 'package:aquawild/src/presentation/controllers/smart_reminders_controller.dart';
import 'package:aquawild/src/presentation/controllers/weather_activity_controller.dart';
import 'package:aquawild/src/presentation/widgets/beverages/hydration_log_feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Upgraded Circadian Smart Hydration Reminders Studio bottom sheet:
/// - Persisted master switch, quiet hours wind-down, & tone profile
/// - Wake/sleep circadian window steppers synced with calibration profile
/// - Per-window enable/disable toggle and 1-tap logging with Undo toast
class SmartRemindersSheet extends ConsumerWidget {
  const SmartRemindersSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const SmartRemindersSheet(),
    );
  }

  void _shiftTime(
    SmartRemindersNotifier notifier,
    SmartRemindersState state,
    int deltaMins,
    bool isWake,
  ) {
    unawaited(AudioHapticsService.playTap());
    final current = isWake ? state.wakeTime : state.sleepTime;
    final nextTotal = (current.hour * 60 + current.minute + deltaMins + 1440) % 1440;
    final next = TimeOfDay(hour: nextTotal ~/ 60, minute: nextTotal % 60);
    unawaited(
      notifier.setCircadianWindow(
        wakeTime: isWake ? next : state.wakeTime,
        sleepTime: isWake ? state.sleepTime : next,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hydrationState = ref.watch(hydrationProvider);
    final weatherState = ref.watch(weatherActivityNotifierProvider);
    final reminderSettings = ref.watch(smartRemindersProvider);
    final settingsNotifier = ref.read(smartRemindersProvider.notifier);

    final reminders = SmartReminderService().generateCircadianSchedule(
      dailyTargetMl: weatherState.dynamicTargetMl,
      currentIntakeMl: hydrationState.goal.netHydrationMl,
      wakeTime: reminderSettings.wakeTime,
      sleepTime: reminderSettings.sleepTime,
    );

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.90,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF0E1A2F).withValues(alpha: 0.98),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border.all(
          color: const Color(0xFF9D4EDD).withValues(alpha: 0.35),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF9D4EDD).withValues(alpha: 0.2),
            blurRadius: 40,
            spreadRadius: 2,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '🔔 Circadian Hydration Studio',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Adaptive rhythm aligned with wake/sleep windows & acoustic alerts.',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Colors.white60, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: reminderSettings.enabled,
                    activeTrackColor: AppColors.cyanPrimary,
                    onChanged: (v) => settingsNotifier.setEnabled(v),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Studio Controls Panel (overflow-free Wrap for narrow screens & 200% scaling)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF162947).withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _WindowChip(
                          label: 'Wake',
                          timeText: reminderSettings.wakeTime.format(context),
                          onMinus: () => _shiftTime(
                            settingsNotifier,
                            reminderSettings,
                            -30,
                            true,
                          ),
                          onPlus: () => _shiftTime(
                            settingsNotifier,
                            reminderSettings,
                            30,
                            true,
                          ),
                        ),
                        _WindowChip(
                          label: 'Sleep',
                          timeText: reminderSettings.sleepTime.format(context),
                          onMinus: () => _shiftTime(
                            settingsNotifier,
                            reminderSettings,
                            -30,
                            false,
                          ),
                          onPlus: () => _shiftTime(
                            settingsNotifier,
                            reminderSettings,
                            30,
                            false,
                          ),
                        ),
                        FilterChip(
                          label: const Text('Quiet Hours'),
                          selected: reminderSettings.quietHoursEnabled,
                          onSelected: (v) =>
                              settingsNotifier.setQuietHoursEnabled(v),
                          selectedColor: const Color(0xFF9D4EDD).withValues(alpha: 0.35),
                          labelStyle: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: ReminderSoundMode.values.map((mode) {
                        final selected = reminderSettings.soundMode == mode;
                        return ChoiceChip(
                          avatar: Icon(
                            mode.icon,
                            size: 14,
                            color: selected ? Colors.black : Colors.white70,
                          ),
                          label: Text(mode.label),
                          selected: selected,
                          selectedColor: AppColors.cyanPrimary,
                          labelStyle: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: selected ? Colors.black : Colors.white70,
                          ),
                          onSelected: (_) =>
                              settingsNotifier.setSoundMode(mode),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Schedule Slots List
              Expanded(
                child: ListView.separated(
                  itemCount: reminders.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final r = reminders[index];
                    final bev = BeverageType.findById(r.suggestedBeverageId);
                    final slotActive = reminderSettings.enabled &&
                        reminderSettings.isCategoryEnabled(r.category);
                    final bool isEveningQuiet =
                        reminderSettings.quietHoursEnabled &&
                            r.category == ReminderCategory.eveningWindDown;

                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF162947).withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: r.isCompleted
                              ? const Color(0xFF26A69A).withValues(alpha: 0.5)
                              : (slotActive
                                  ? AppColors.cyanPrimary.withValues(alpha: 0.35)
                                  : Colors.white10),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: r.isCompleted
                                  ? const Color(0xFF26A69A)
                                      .withValues(alpha: 0.2)
                                  : Colors.white10,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              r.isCompleted ? '✅' : r.category.defaultIcon,
                              style: const TextStyle(fontSize: 20),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 8,
                                  children: [
                                    Text(
                                      r.title,
                                      style: TextStyle(
                                        color: r.isCompleted
                                            ? Colors.white60
                                            : Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        decoration: r.isCompleted
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                    Text(
                                      r.targetTime.format(context),
                                      style: const TextStyle(
                                        color: Color(0xFF00E5FF),
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  r.body,
                                  style: const TextStyle(
                                    color: Colors.white60,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      '${bev.iconEmoji} ${r.recommendedVolumeMl}ml ${bev.name}',
                                      style: const TextStyle(
                                        color: Color(0xFFFFB703),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    if (isEveningQuiet)
                                      const Text(
                                        '• Silent Wind-Down',
                                        style: TextStyle(
                                          color: Color(0xFFCE93D8),
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!r.isCompleted)
                                IconButton(
                                  icon: const Icon(
                                    Icons.add_circle_outline,
                                    color: Color(0xFF00B4D8),
                                  ),
                                  tooltip: 'Log Target Volume',
                                  onPressed: () {
                                    HydrationLogFeedback.logWithUndoToast(
                                      context: context,
                                      ref: ref,
                                      beverage: bev,
                                      volumeMl: r.recommendedVolumeMl.toDouble(),
                                      sourceTag: 'Reminder',
                                    );
                                  },
                                ),
                              Switch.adaptive(
                                value: slotActive,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                onChanged: reminderSettings.enabled
                                    ? (_) => settingsNotifier
                                        .toggleCategory(r.category)
                                    : null,
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WindowChip extends StatelessWidget {
  final String label;
  final String timeText;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  const _WindowChip({
    required this.label,
    required this.timeText,
    required this.onMinus,
    required this.onPlus,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black26,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 2,
        children: [
          Text(
            '$label $timeText',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
            tooltip: '$label minus 30m',
            onPressed: onMinus,
            icon: const Icon(Icons.remove, size: 14, color: Colors.white70),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
            tooltip: '$label plus 30m',
            onPressed: onPlus,
            icon: const Icon(Icons.add, size: 14, color: AppColors.cyanPrimary),
          ),
        ],
      ),
    );
  }
}
