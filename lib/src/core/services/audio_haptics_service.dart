import 'package:flutter/services.dart';

/// Multimodal feedback service coordinating adaptive haptics and synthesized sounds
class AudioHapticsService {
  AudioHapticsService._();

  static final AudioHapticsService instance = AudioHapticsService._();

  /// Sensory profile switches synchronized by PersonalizationNotifier.
  static bool hapticsEnabled = true;
  static bool soundEffectsEnabled = true;

  /// Static helper for light tap feedback
  static Future<void> playTap() => instance.onKeypadPress();

  /// Static helper for drink logged/poured feedback
  static Future<void> playPour() => instance.onDrinkLogged();

  /// Static helper for goal achievement/milestone feedback
  static Future<void> playGoalCelebration() => instance.onEvolutionAchieved();

  /// Gentle haptic pulse during pour slider adjustment
  Future<void> onSliderTick() async {
    if (!hapticsEnabled) return;
    try {
      await HapticFeedback.selectionClick();
    } catch (_) {}
  }

  /// Alias for volume changes
  Future<void> onVolumeChanged() => onSliderTick();

  /// Tactile feedback when a drink entry is successfully logged and liquid splashes into vessel
  Future<void> onDrinkLogged() async {
    try {
      if (hapticsEnabled) {
        await HapticFeedback.mediumImpact();
      }
      if (soundEffectsEnabled) {
        await SystemSound.play(SystemSoundType.click);
      }
    } catch (_) {}
  }

  /// Jubilant tactile burst when an evolution stage or milestone is achieved
  Future<void> onEvolutionAchieved() async {
    if (!hapticsEnabled) return;
    try {
      await HapticFeedback.heavyImpact();
      await Future<void>.delayed(const Duration(milliseconds: 120));
      await HapticFeedback.heavyImpact();
    } catch (_) {}
  }

  /// Subtle click on keypad press
  Future<void> onKeypadPress() async {
    if (!hapticsEnabled) return;
    try {
      await HapticFeedback.lightImpact();
    } catch (_) {}
  }
}
