import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/models/smart_reminder.dart';

enum ReminderSoundMode {
  gentleChime('Gentle Chime', Icons.notifications_active_rounded),
  bioAcoustic('Bird Call', Icons.music_note_rounded),
  silentVibe('Silent Haptic', Icons.vibration_rounded);

  final String label;
  final IconData icon;

  const ReminderSoundMode(this.label, this.icon);
}

class SmartRemindersState {
  final bool enabled;
  final bool quietHoursEnabled;
  final TimeOfDay wakeTime;
  final TimeOfDay sleepTime;
  final ReminderSoundMode soundMode;
  final Set<ReminderCategory> enabledCategories;

  const SmartRemindersState({
    this.enabled = true,
    this.quietHoursEnabled = true,
    this.wakeTime = const TimeOfDay(hour: 7, minute: 30),
    this.sleepTime = const TimeOfDay(hour: 22, minute: 30),
    this.soundMode = ReminderSoundMode.gentleChime,
    this.enabledCategories = const {
      ReminderCategory.morningKickstart,
      ReminderCategory.midDayMaintenance,
      ReminderCategory.afternoonBoost,
      ReminderCategory.eveningWindDown,
    },
  });

  bool isCategoryEnabled(ReminderCategory category) =>
      enabledCategories.contains(category);

  SmartRemindersState copyWith({
    bool? enabled,
    bool? quietHoursEnabled,
    TimeOfDay? wakeTime,
    TimeOfDay? sleepTime,
    ReminderSoundMode? soundMode,
    Set<ReminderCategory>? enabledCategories,
  }) {
    return SmartRemindersState(
      enabled: enabled ?? this.enabled,
      quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
      wakeTime: wakeTime ?? this.wakeTime,
      sleepTime: sleepTime ?? this.sleepTime,
      soundMode: soundMode ?? this.soundMode,
      enabledCategories: enabledCategories ?? this.enabledCategories,
    );
  }
}

class SmartRemindersNotifier extends Notifier<SmartRemindersState> {
  static const String _enabledKey = 'aquawild_rem_enabled_v3';
  static const String _quietKey = 'aquawild_rem_quiet_v3';
  static const String _wakeMinsKey = 'aquawild_rem_wake_mins_v3';
  static const String _sleepMinsKey = 'aquawild_rem_sleep_mins_v3';
  static const String _soundIdxKey = 'aquawild_rem_sound_idx_v3';

  bool _hasUserMutation = false;

  @override
  SmartRemindersState build() {
    Future.microtask(_load);
    return const SmartRemindersState();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted || _hasUserMutation) return;
      final wakeMins = prefs.getInt(_wakeMinsKey);
      final sleepMins = prefs.getInt(_sleepMinsKey);
      final soundIdx = prefs.getInt(_soundIdxKey);

      state = SmartRemindersState(
        enabled: prefs.getBool(_enabledKey) ?? true,
        quietHoursEnabled: prefs.getBool(_quietKey) ?? true,
        wakeTime: wakeMins != null
            ? TimeOfDay(hour: (wakeMins ~/ 60) % 24, minute: wakeMins % 60)
            : const TimeOfDay(hour: 7, minute: 30),
        sleepTime: sleepMins != null
            ? TimeOfDay(hour: (sleepMins ~/ 60) % 24, minute: sleepMins % 60)
            : const TimeOfDay(hour: 22, minute: 30),
        soundMode: soundIdx != null &&
                soundIdx >= 0 &&
                soundIdx < ReminderSoundMode.values.length
            ? ReminderSoundMode.values[soundIdx]
            : ReminderSoundMode.gentleChime,
      );
    } catch (_) {}
  }

  Future<void> setEnabled(bool val) async {
    _hasUserMutation = true;
    state = state.copyWith(enabled: val);
    await _persistBool(_enabledKey, val);
  }

  Future<void> setQuietHoursEnabled(bool val) async {
    _hasUserMutation = true;
    state = state.copyWith(quietHoursEnabled: val);
    await _persistBool(_quietKey, val);
  }

  Future<void> setSoundMode(ReminderSoundMode mode) async {
    _hasUserMutation = true;
    state = state.copyWith(soundMode: mode);
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted) return;
      await prefs.setInt(_soundIdxKey, mode.index);
    } catch (_) {}
  }

  Future<void> setCircadianWindow({
    required TimeOfDay wakeTime,
    required TimeOfDay sleepTime,
  }) async {
    _hasUserMutation = true;
    state = state.copyWith(wakeTime: wakeTime, sleepTime: sleepTime);
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted) return;
      await prefs.setInt(_wakeMinsKey, wakeTime.hour * 60 + wakeTime.minute);
      await prefs.setInt(_sleepMinsKey, sleepTime.hour * 60 + sleepTime.minute);
    } catch (_) {}
  }

  void toggleCategory(ReminderCategory category) {
    final next = Set<ReminderCategory>.from(state.enabledCategories);
    if (next.contains(category)) {
      next.remove(category);
    } else {
      next.add(category);
    }
    state = state.copyWith(enabledCategories: Set.unmodifiable(next));
  }

  Future<void> _persistBool(String key, bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted) return;
      await prefs.setBool(key, value);
    } catch (_) {}
  }
}

final smartRemindersProvider =
    NotifierProvider<SmartRemindersNotifier, SmartRemindersState>(
  SmartRemindersNotifier.new,
);
