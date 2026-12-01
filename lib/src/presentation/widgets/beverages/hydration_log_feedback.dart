import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/audio_haptics_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/beverage_type.dart';
import '../../controllers/animal_habitat_controller.dart';
import '../../controllers/beverage_preferences_controller.dart';
import '../../controllers/hydration_controller.dart';

/// Shared hydration logging + XP progression + accessible Undo Toast coordinator
/// used across QuickLogDock shortcuts, continuous vessel pour, and modals.
class HydrationLogFeedback {
  HydrationLogFeedback._();

  static Future<bool> logWithUndoToast({
    required BuildContext context,
    required WidgetRef ref,
    required BeverageType beverage,
    required double volumeMl,
    String? notes,
    String? sourceTag,
    bool triggerFeedback = true,
  }) async {
    if (volumeMl <= 0) return false;
    final sanitizedVolume = volumeMl.clamp(1.0, 5000.0);
    final int xpGained = (sanitizedVolume / 10).round();

    // Capture notifiers & messenger eagerly before async gaps.
    final messenger = ScaffoldMessenger.maybeOf(context);
    final hydrationNotifier = ref.read(hydrationProvider.notifier);
    final habitatNotifier = ref.read(animalHabitatProvider.notifier);
    final prefsNotifier = ref.read(beveragePreferencesProvider.notifier);

    if (triggerFeedback) {
      unawaited(AudioHapticsService.instance.onDrinkLogged());
    }

    await habitatNotifier.ensureLoaded();
    final entry = await hydrationNotifier.logDrink(
      beverage: beverage,
      volumeMl: sanitizedVolume,
      notes: notes,
    );
    await habitatNotifier.addXp(xpGained);
    unawaited(prefsNotifier.setActivePourBeverage(beverage.id));

    if (messenger != null && messenger.mounted) {
      final netMl = beverage.calculateNetHydration(sanitizedVolume);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
            backgroundColor: AppColors.surfaceDark,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: beverage.primaryColor.withValues(alpha: 0.65),
              ),
            ),
            content: Row(
              children: [
                Text(beverage.iconEmoji, style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '+${sanitizedVolume.toStringAsFixed(0)} ml ${beverage.name} (${netMl.toStringAsFixed(0)} ml net)${sourceTag != null ? ' • $sourceTag' : ''}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            action: entry == null
                ? null
                : SnackBarAction(
                    label: 'UNDO',
                    textColor: AppColors.cyanPrimary,
                    onPressed: () {
                      hydrationNotifier.removeEntry(entry.id);
                      habitatNotifier.deductXp(xpGained);
                    },
                  ),
          ),
        );
    }

    return entry != null;
  }
}
