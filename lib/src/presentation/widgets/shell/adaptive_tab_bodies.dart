import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/audio_haptics_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../controllers/animal_habitat_controller.dart';
import '../../controllers/family_profiles_controller.dart';
import '../../controllers/wildlife_rotation_controller.dart';
import '../biomes/biome_companion_selector_sheet.dart';
import '../biomes/companion_evolution_modal.dart';
import '../environmental/weather_activity_bar.dart';
import '../family/family_profile_switcher_sheet.dart';
import '../family/shared_family_pond_card.dart';
import '../gamification/achievements_gallery_sheet.dart';
import '../gamification/quests_synergy_panel.dart';
import '../monetization/premium_storefront_modal.dart';
import '../onboarding/hydration_calibration_sheet.dart';
import '../personalization/personalization_studio_sheet.dart';
import '../reminders/smart_reminders_sheet.dart';
import '../shortcuts/keyboard_shortcuts_modal.dart';
import '../theme/theme_switcher_button.dart';
import '../widgets_preview/widget_preview_studio_modal.dart';
import '../wildlife/migration_forecast_strip.dart';
import '../wildlife/weekly_collection_album_strip.dart';
import '../wildlife/wildlife_almanac_sheet.dart';
import '../analytics/multi_horizon_charts.dart';
import '../analytics/predictive_analytics_sheet.dart';
import '../ar/ar_diorama_stage_preview.dart';
import '../backup/data_backup_modal.dart';
import '../../screens/admin/admin_portal_screen.dart';

/// Collection tab presenting the weekly wildlife book, migration forecast,
/// and direct launchers into the 56-species Almanac & Biome/Companion Switcher.
class SanctuaryCollectionTabView extends ConsumerWidget {
  const SanctuaryCollectionTabView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rotationState = ref.watch(wildlifeRotationProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        const WeeklyCollectionAlbumStrip(),
        const SizedBox(height: 14),
        const MigrationForecastStrip(),
        const SizedBox(height: 14),

        // 56-Species Almanac Card
        _CollectionActionCard(
          icon: Icons.menu_book_rounded,
          accentColor: AppColors.cyanPrimary,
          title: '56-Species Wildlife Almanac',
          subtitle:
              '${rotationState.discoveredCount} of ${rotationState.totalCatalogCount} animals & exotic birds discovered',
          actionLabel: 'Open Almanac',
          onTap: () => WildlifeAlmanacSheet.show(context),
        ),
        const SizedBox(height: 12),

        // In-App AR Desk Glass Preview Card
        _CollectionActionCard(
          icon: Icons.view_in_ar_rounded,
          accentColor: const Color(0xFF4DD0E1),
          title: 'In-App AR Habitat Preview',
          subtitle: 'Place your companion & visiting bird beside your desk glass',
          actionLabel: 'AR Desk Mode',
          onTap: () => ArDioramaStagePreviewSheet.show(context),
        ),
        const SizedBox(height: 12),

        // Companions & Biomes Card
        _CollectionActionCard(
          icon: Icons.pets_rounded,
          accentColor: const Color(0xFFFFB74D),
          title: 'Companions & Living Biomes',
          subtitle: 'Switch active companions, play bio-acoustic calls & explore 6 habitats',
          actionLabel: 'Browse All',
          onTap: () => BiomeCompanionSelectorSheet.show(context),
        ),
        const SizedBox(height: 12),

        // Badges & Seasonal Challenges
        _CollectionActionCard(
          icon: Icons.military_tech_rounded,
          accentColor: const Color(0xFFFFB703),
          title: 'Achievements & Quests',
          subtitle: 'View streak shields, rare discovery stamps & seasonal badges',
          actionLabel: 'View Badges',
          onTap: () => AchievementsGallerySheet.show(context),
        ),
        const SizedBox(height: 14),
        const QuestsSynergyPanel(),
        const SizedBox(height: 14),
        const SharedFamilyPondCard(),
      ],
    );
  }
}

/// Insights tab uniting adaptive weather/workout targets, AI coaching,
/// predictive analytics charts, and today's chronological drink entries.
class SanctuaryInsightsTabView extends StatelessWidget {
  final Widget netHydrationCard;
  final Widget aiCoachCard;
  final Widget todayEntriesList;

  const SanctuaryInsightsTabView({
    super.key,
    required this.netHydrationCard,
    required this.aiCoachCard,
    required this.todayEntriesList,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        netHydrationCard,
        const SizedBox(height: 14),
        const WeatherActivityBar(),
        const SizedBox(height: 14),
        aiCoachCard,
        const SizedBox(height: 14),
        const Text(
          'Predictive Analytics & Risk Curves',
          style: TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        MultiHorizonInsightsPanel(
          onOpenFullSheet: () => PredictiveAnalyticsSheet.show(context),
        ),
        const SizedBox(height: 16),
        todayEntriesList,
      ],
    );
  }
}

/// Studio tab centralizing customization themes, companion evolution,
/// reminders studio, widgets preview, Pro storefront, backup, and admin tools.
class SanctuaryStudioTabView extends ConsumerWidget {
  const SanctuaryStudioTabView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habitat = ref.watch(animalHabitatProvider);
    final family = ref.watch(familyProfilesProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        _CollectionActionCard(
          icon: Icons.family_restroom_rounded,
          accentColor: Color(family.activeProfile.avatarAccentHex),
          title:
              '${family.activeProfile.ageGroup.iconEmoji} ${family.activeProfile.displayName}',
          subtitle:
              '${family.activeProfile.ageGroup.label} (${family.activeProfile.dailyTargetMl} ml/day) • ${family.members.length} profiles',
          actionLabel: 'Switch / PIN',
          onTap: () => FamilyProfileSwitcherSheet.show(context),
        ),
        const SizedBox(height: 12),

        // Companion Evolution Card
        _CollectionActionCard(
          icon: Icons.auto_awesome_rounded,
          accentColor: habitat.activeAnimal.accentColor,
          title: '${habitat.activeAnimal.name} • ${habitat.currentStage.title}',
          subtitle: '${habitat.userXp} XP • ${habitat.currentStage.cosmeticPerk}',
          actionLabel: 'Evolution',
          onTap: () => CompanionEvolutionModal.show(
            context,
            animal: habitat.activeAnimal,
            stage: habitat.currentStage,
            totalXp: habitat.userXp,
          ),
        ),
        const SizedBox(height: 12),

        // Theme Picker Surface
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF0E1F3A).withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white12),
          ),
          child: const Row(
            children: [
              Icon(Icons.palette_rounded, color: AppColors.cyanPrimary),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Visual Sanctuary Theme',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    Text(
                      'Switch Hydro-Glass, Minimal Zen & high-contrast palettes',
                      style: TextStyle(color: Colors.white60, fontSize: 11),
                    ),
                  ],
                ),
              ),
              ThemeSwitcherButton(),
            ],
          ),
        ),
        const SizedBox(height: 12),

        _CollectionActionCard(
          icon: Icons.checkroom_rounded,
          accentColor: const Color(0xFFFFB703),
          title: 'Harmonies, Wardrobe & Sensory',
          subtitle: 'Adaptive Daylight/Dawn/Night palettes, companion caps/scarves & calm motion',
          actionLabel: 'Customize',
          onTap: () => PersonalizationStudioSheet.show(context),
        ),
        const SizedBox(height: 12),

        _CollectionActionCard(
          icon: Icons.tune_rounded,
          accentColor: AppColors.cyanPrimary,
          title: 'Goal Calibration & Matchmaker',
          subtitle: 'Recalculate daily ml from body weight, activity & climate vibe',
          actionLabel: 'Calibrate',
          onTap: () => HydrationCalibrationSheet.show(context),
        ),
        const SizedBox(height: 12),

        _CollectionActionCard(
          icon: Icons.alarm_rounded,
          accentColor: const Color(0xFF4DD0E1),
          title: 'Smart Hydration Reminders',
          subtitle: 'Customize circadian nudge windows & gentle quiet hours',
          actionLabel: 'Configure',
          onTap: () => SmartRemindersSheet.show(context),
        ),
        const SizedBox(height: 12),

        _CollectionActionCard(
          icon: Icons.view_in_ar_rounded,
          accentColor: const Color(0xFF4DD0E1),
          title: 'AR Spatial Bridge & 2.5D Diorama',
          subtitle: 'Inspect surface plane, ambient light & gyro 2.5D sanctuary readiness',
          actionLabel: 'Preview AR',
          onTap: () => ArDioramaStagePreviewSheet.show(context),
        ),
        const SizedBox(height: 12),

        _CollectionActionCard(
          icon: Icons.widgets_outlined,
          accentColor: const Color(0xFF81C784),
          title: 'Home & Lock Widget Studio',
          subtitle: 'Preview 2x2, 4x2 & Live Activity hydration widgets',
          actionLabel: 'Open Studio',
          onTap: () => WidgetPreviewStudioModal.show(context),
        ),
        const SizedBox(height: 12),

        _CollectionActionCard(
          icon: Icons.workspace_premium_rounded,
          accentColor: Colors.amberAccent,
          title: 'AquaWild Store & Pro',
          subtitle: 'Manage Sanctuary passes, biome bundles & restore purchases',
          actionLabel: 'View Store',
          onTap: () => PremiumStorefrontModal.show(context),
        ),
        const SizedBox(height: 12),

        _CollectionActionCard(
          icon: Icons.backup_outlined,
          accentColor: Colors.white70,
          title: 'Backup, Shortcuts & Admin',
          subtitle: 'JSON/CSV export, keyboard commands & diagnostics',
          actionLabel: 'Export / Backup',
          onTap: () => DataBackupModal.show(context),
        ),
        const SizedBox(height: 8),

        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => KeyboardShortcutsModal.show(context),
              icon: const Icon(Icons.keyboard_outlined, size: 16),
              label: const Text('Shortcuts', style: TextStyle(fontSize: 12)),
            ),
            OutlinedButton.icon(
              onPressed: () => AdminPortalScreen.show(context),
              icon: const Icon(Icons.admin_panel_settings_rounded, size: 16, color: Colors.cyanAccent),
              label: const Text('Admin Portal', style: TextStyle(fontSize: 12)),
            ),
          ],
        ),
      ],
    );
  }
}

class _CollectionActionCard extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onTap;

  const _CollectionActionCard({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0E1F3A).withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accentColor.withValues(alpha: 0.30)),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            unawaited(AudioHapticsService.playTap());
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                final useCompactVertical =
                    constraints.maxWidth < 320 || textScale > 1.35;

                final iconBadge = Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: accentColor, size: 22),
                );

                final titleColumn = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                );

                final actionChip = Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        actionLabel,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: accentColor,
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: accentColor,
                      size: 18,
                    ),
                  ],
                );

                if (useCompactVertical) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          iconBadge,
                          const SizedBox(width: 12),
                          Expanded(child: titleColumn),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: actionChip,
                      ),
                    ],
                  );
                }

                return Row(
                  children: [
                    iconBadge,
                    const SizedBox(width: 12),
                    Expanded(child: titleColumn),
                    const SizedBox(width: 8),
                    actionChip,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
