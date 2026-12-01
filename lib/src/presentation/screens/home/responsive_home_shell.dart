import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/beverage_type.dart';
import '../../../domain/models/hydration_biome.dart';
import '../../../domain/models/hydration_entry.dart';
import '../../controllers/ai_coach_controller.dart';
import '../../controllers/animal_habitat_controller.dart';
import '../../controllers/biome_controller.dart';
import '../../controllers/hydration_controller.dart';
import '../../controllers/shell_navigation_controller.dart';
import '../../controllers/wildlife_rotation_controller.dart';
import '../../widgets/ai/ai_coach_sheet.dart';
import '../../widgets/analytics/predictive_analytics_sheet.dart';
import '../../widgets/animal_fluid/animal_fluid_habitat_view.dart';
import '../../widgets/backup/data_backup_modal.dart';
import '../../widgets/beverages/quick_log_dock.dart';
import '../../widgets/biomes/biome_companion_selector_sheet.dart';
import '../../widgets/biomes/companion_evolution_modal.dart';
import '../../widgets/environmental/weather_activity_bar.dart';
import '../../widgets/gamification/achievements_gallery_sheet.dart';
import '../../widgets/gamification/streak_badge_chip.dart';
import '../../widgets/monetization/premium_storefront_modal.dart';
import '../../widgets/reminders/smart_reminders_sheet.dart';
import '../../widgets/shell/adaptive_tab_bodies.dart';
import '../../widgets/shortcuts/keyboard_shortcuts_modal.dart';
import '../../widgets/sync/sync_status_indicator.dart';
import '../../widgets/theme/theme_switcher_button.dart';
import '../../widgets/voice/voice_command_modal.dart';
import '../../widgets/widgets_preview/widget_preview_studio_modal.dart';
import '../../widgets/wildlife/migration_forecast_strip.dart';
import '../../widgets/wildlife/rare_sighting_celebration_modal.dart';
import '../../widgets/wildlife/weekly_collection_album_strip.dart';
import '../../widgets/wildlife/wildlife_almanac_sheet.dart';
import '../admin/admin_portal_screen.dart';

/// Responsive cross-platform layout shell adapting across Compact (Phone),
/// Medium (Tablet/Foldable), and Expanded (Desktop/Web/4K) screen breakpoints.
class ResponsiveHomeShell extends ConsumerWidget {
  const ResponsiveHomeShell({super.key});

  static const double compactBreakpoint = 700.0;
  static const double expandedBreakpoint = 1100.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final biomeState = ref.watch(biomeProvider);
    final activeBiome = biomeState.activeBiome;
    final isReducedMotion = MediaQuery.disableAnimationsOf(context);

    ref.listen<WildlifeRotationState>(wildlifeRotationProvider, (prev, next) {
      final encounter = next.pendingEncounter;
      if (encounter != null && prev?.pendingEncounter != encounter) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!context.mounted) return;
          RareSightingCelebrationModal.show(context, encounter: encounter);
        });
      }
    });

    return AnimatedContainer(
      duration: isReducedMotion
          ? Duration.zero
          : const Duration(milliseconds: 600),
      curve: Curves.easeInOutCubic,
      decoration: _buildBiomeBackgroundDecoration(activeBiome, context),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;

          if (width >= expandedBreakpoint) {
            return _buildExpandedDesktopLayout(context, ref);
          } else if (width >= compactBreakpoint) {
            return _buildMediumTabletLayout(context, ref);
          } else {
            return _buildCompactMobileLayout(context, ref);
          }
        },
      ),
    );
  }

  // =========================================================================
  // 1. COMPACT (MOBILE) LAYOUT (< 700px)
  // =========================================================================
  Widget _buildCompactMobileLayout(BuildContext context, WidgetRef ref) {
    final habitatState = ref.watch(animalHabitatProvider);
    final biomeState = ref.watch(biomeProvider);
    final activeAnimal = habitatState.activeAnimal;
    final activeBiome = biomeState.activeBiome;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.pets_rounded),
          tooltip: 'Companions & Biomes',
          onPressed: () => BiomeCompanionSelectorSheet.show(context),
        ),
        titleSpacing: 4.0,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              activeAnimal.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Text(
              '${activeBiome.name} • ${habitatState.currentStage.title}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: Theme.of(context).brightness == Brightness.dark
                    ? Color.lerp(activeAnimal.accentColor, Colors.white, 0.60)
                    : Theme.of(context).colorScheme.primary,
              ),
            ),
          ],
        ),
        actions: [
          const SizedBox(
            width: 82,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: StreakBadgeChip(),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'More Options',
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (val) {
              switch (val) {
                case 'almanac':
                  WildlifeAlmanacSheet.show(context);
                  break;
                case 'store':
                  PremiumStorefrontModal.show(context);
                  break;
                case 'widgets':
                  WidgetPreviewStudioModal.show(context);
                  break;
                case 'backup':
                  DataBackupModal.show(context);
                  break;
                case 'analytics':
                  PredictiveAnalyticsSheet.show(context);
                  break;
                case 'shortcuts':
                  KeyboardShortcutsModal.show(context);
                  break;
                case 'admin':
                  AdminPortalScreen.show(context);
                  break;
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'almanac',
                child: Row(
                  children: [
                    Icon(Icons.menu_book_rounded, size: 18, color: Color(0xFF00E5FF)),
                    SizedBox(width: 8),
                    Text('Wildlife Almanac (56)'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'store',
                child: Row(
                  children: [
                    Icon(Icons.workspace_premium_rounded, size: 18, color: Colors.amberAccent),
                    SizedBox(width: 8),
                    Text('AquaWild Pro Store'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'widgets',
                child: Row(
                  children: [
                    Icon(Icons.widgets_outlined, size: 18),
                    SizedBox(width: 8),
                    Text('Widget Studio'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'analytics',
                child: Row(
                  children: [
                    Icon(Icons.bar_chart_rounded, size: 18),
                    SizedBox(width: 8),
                    Text('Predictive Analytics'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'backup',
                child: Row(
                  children: [
                    Icon(Icons.backup_outlined, size: 18),
                    SizedBox(width: 8),
                    Text('Backup & Export'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'shortcuts',
                child: Row(
                  children: [
                    Icon(Icons.keyboard_outlined, size: 18),
                    SizedBox(width: 8),
                    Text('Keyboard Shortcuts'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'admin',
                child: Row(
                  children: [
                    Icon(Icons.admin_panel_settings_rounded, size: 18, color: Colors.cyanAccent),
                    SizedBox(width: 8),
                    Text('Admin Mission Control'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Voice Command Logger',
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.black,
        onPressed: () => VoiceCommandModal.show(context),
        child: const Icon(Icons.mic),
      ),
      bottomNavigationBar: NavigationBar(
        height: 68,
        backgroundColor: AppColors.surfaceAbyssal.withValues(alpha: 0.92),
        indicatorColor: AppColors.cyanPrimary.withValues(alpha: 0.20),
        selectedIndex: ref.watch(shellTabProvider).index,
        onDestinationSelected: ref.read(shellTabProvider.notifier).selectByIndex,
        destinations: SanctuaryTab.values
            .map(
              (tab) => NavigationDestination(
                icon: Semantics(
                  label: '${tab.label} tab. ${tab.semanticHint}',
                  child: Icon(tab.icon),
                ),
                selectedIcon: Icon(tab.selectedIcon, color: AppColors.cyanPrimary),
                label: tab.label,
              ),
            )
            .toList(growable: false),
      ),
      body: SafeArea(
        child: _buildCompactMobileTabBody(context, ref),
      ),
    );
  }

  Widget _buildCompactMobileTabBody(BuildContext context, WidgetRef ref) {
    final activeTab = ref.watch(shellTabProvider);
    switch (activeTab) {
      case SanctuaryTab.sanctuary:
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 88.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildNetHydrationCard(context, ref),
              const SizedBox(height: 12),
              const AnimalFluidHabitatView(),
              const SizedBox(height: 14),
              const QuickLogDock(),
            ],
          ),
        );
      case SanctuaryTab.collection:
        return const SanctuaryCollectionTabView();
      case SanctuaryTab.insights:
        return SanctuaryInsightsTabView(
          netHydrationCard: _buildNetHydrationCard(context, ref),
          aiCoachCard: _buildAiCoachCard(context, ref),
          todayEntriesList: _buildTodayEntriesList(context, ref),
        );
      case SanctuaryTab.studio:
        return const SanctuaryStudioTabView();
    }
  }

  // =========================================================================
  // 2. MEDIUM (TABLET / SPLIT) LAYOUT (700px - 1100px)
  // =========================================================================
  Widget _buildMediumTabletLayout(BuildContext context, WidgetRef ref) {
    final habitatState = ref.watch(animalHabitatProvider);
    final biomeState = ref.watch(biomeProvider);
    final activeAnimal = habitatState.activeAnimal;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Row(
          children: [
            // Tablet Navigation Rail
            NavigationRail(
              backgroundColor: Colors.transparent,
              selectedIndex: ref.watch(shellTabProvider).index,
              labelType: NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: CircleAvatar(
                  backgroundColor:
                      activeAnimal.accentColor.withValues(alpha: 0.2),
                  child:
                      Icon(Icons.water_drop, color: activeAnimal.accentColor),
                ),
              ),
              trailing: Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      const ThemeSwitcherButton(),
                      IconButton(
                        icon: const Icon(Icons.workspace_premium_rounded, color: Colors.amberAccent),
                        tooltip: 'AquaWild Pro Store',
                        onPressed: () => PremiumStorefrontModal.show(context),
                      ),
                      IconButton(
                        icon: const Icon(Icons.widgets_outlined),
                        tooltip: 'Widget Studio',
                        onPressed: () => WidgetPreviewStudioModal.show(context),
                      ),
                      IconButton(
                        icon: const Icon(Icons.keyboard_outlined),
                        tooltip: 'Shortcuts Guide',
                        onPressed: () => KeyboardShortcutsModal.show(context),
                      ),
                      IconButton(
                        icon: const Icon(Icons.admin_panel_settings_rounded, color: Colors.cyanAccent),
                        tooltip: 'Admin Mission Control',
                        onPressed: () => AdminPortalScreen.show(context),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
              destinations: SanctuaryTab.values
                  .map(
                    (tab) => NavigationRailDestination(
                      icon: Icon(tab.icon),
                      selectedIcon: Icon(tab.selectedIcon, color: AppColors.cyanPrimary),
                      label: Text(tab.label),
                    ),
                  )
                  .toList(growable: false),
              onDestinationSelected:
                  ref.read(shellTabProvider.notifier).selectByIndex,
            ),
            const VerticalDivider(width: 1, thickness: 1),

            // Adaptive Tablet Workspace (Tab 0 retains rich 2-column command deck)
            Expanded(
              child: Builder(
                builder: (context) {
                  final activeTab = ref.watch(shellTabProvider);
                  if (activeTab == SanctuaryTab.collection) {
                    return const SanctuaryCollectionTabView();
                  }
                  if (activeTab == SanctuaryTab.insights) {
                    return SanctuaryInsightsTabView(
                      netHydrationCard: _buildNetHydrationCard(context, ref),
                      aiCoachCard: _buildAiCoachCard(context, ref),
                      todayEntriesList: _buildTodayEntriesList(context, ref),
                    );
                  }
                  if (activeTab == SanctuaryTab.studio) {
                    return const SanctuaryStudioTabView();
                  }

                  return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left Tablet Column: Fluid Vessel & Quick Logging
                  Expanded(
                    flex: 6,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(18.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      activeAnimal.name,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      '${biomeState.activeBiome.name} • ${habitatState.currentStage.title}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: activeAnimal.accentColor,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              const StreakBadgeChip(),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _buildNetHydrationCard(context, ref),
                          const SizedBox(height: 16),
                          const AnimalFluidHabitatView(),
                          const SizedBox(height: 16),
                          const QuickLogDock(),
                        ],
                      ),
                    ),
                  ),
                  const VerticalDivider(width: 1, thickness: 1),

                  // Right Tablet Column: Weather, AI, Evolution, Logs
                  Expanded(
                    flex: 5,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(18.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const WeatherActivityBar(),
                          const SizedBox(height: 14),
                          _buildAiCoachCard(context, ref),
                          const SizedBox(height: 14),
                          _buildCompanionEvolutionCard(context, ref),
                          const SizedBox(height: 14),
                          const MigrationForecastStrip(),
                          const SizedBox(height: 14),
                          const WeeklyCollectionAlbumStrip(),
                          const SizedBox(height: 14),
                          _buildTodayEntriesList(context, ref),
                        ],
                      ),
                    ),
                  ),
                ],
              );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================================
  // 3. EXPANDED (DESKTOP / WEB) COMMAND CENTER LAYOUT (>= 1100px)
  // =========================================================================
  Widget _buildExpandedDesktopLayout(BuildContext context, WidgetRef ref) {
    final habitatState = ref.watch(animalHabitatProvider);
    final biomeState = ref.watch(biomeProvider);
    final activeAnimal = habitatState.activeAnimal;
    final activeBiome = biomeState.activeBiome;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1720),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Left Command Deck (260px)
                SizedBox(
                  width: 260,
              child: Container(
                color: Theme.of(context).cardColor.withValues(alpha: 0.3),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Brand Title
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor:
                              AppColors.cyanPrimary.withValues(alpha: 0.2),
                          child: const Icon(
                            Icons.water_drop,
                            color: AppColors.cyanPrimary,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'AquaWild',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Active Companion Pill
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.cardGlassDark,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: activeAnimal.accentColor.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor:
                                activeAnimal.accentColor.withValues(alpha: 0.2),
                            child: Icon(
                              Icons.pets,
                              color: activeAnimal.accentColor,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  activeAnimal.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                Text(
                                  '${activeBiome.name} • Stage ${habitatState.currentStage.stageNumber}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: activeAnimal.accentColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Quick Navigation List
                    Expanded(
                      child: ListView(
                        children: [
                          _buildDesktopNavTile(
                            icon: Icons.pets_rounded,
                            title: 'Biomes & Companions',
                            shortcut: 'B',
                            onTap: () =>
                                BiomeCompanionSelectorSheet.show(context),
                          ),
                          _buildDesktopNavTile(
                            icon: Icons.menu_book_rounded,
                            title: 'Wildlife Almanac',
                            shortcut: 'L',
                            onTap: () => WildlifeAlmanacSheet.show(context),
                          ),
                          _buildDesktopNavTile(
                            icon: Icons.psychology_rounded,
                            title: 'AI Hydration Coach',
                            shortcut: 'A',
                            onTap: () => AiCoachSheet.show(context),
                          ),
                          _buildDesktopNavTile(
                            icon: Icons.alarm_rounded,
                            title: 'Smart Reminders',
                            shortcut: 'R',
                            onTap: () => SmartRemindersSheet.show(context),
                          ),
                          _buildDesktopNavTile(
                            icon: Icons.bar_chart_rounded,
                            title: 'Predictive Analytics',
                            shortcut: 'P',
                            onTap: () =>
                                PredictiveAnalyticsSheet.show(context),
                          ),
                          _buildDesktopNavTile(
                            icon: Icons.military_tech_rounded,
                            title: 'Achievements & XP',
                            shortcut: 'G',
                            onTap: () =>
                                AchievementsGallerySheet.show(context),
                          ),
                          _buildDesktopNavTile(
                            icon: Icons.mic_rounded,
                            title: 'Voice Logger',
                            shortcut: 'V',
                            onTap: () => VoiceCommandModal.show(context),
                          ),
                          _buildDesktopNavTile(
                            icon: Icons.workspace_premium_rounded,
                            title: 'AquaWild Store',
                            shortcut: 'S',
                            onTap: () => PremiumStorefrontModal.show(context),
                          ),
                          _buildDesktopNavTile(
                            icon: Icons.widgets_outlined,
                            title: 'Widget Studio',
                            shortcut: 'W',
                            onTap: () => WidgetPreviewStudioModal.show(context),
                          ),
                          _buildDesktopNavTile(
                            icon: Icons.backup_outlined,
                            title: 'Backup & Export',
                            shortcut: 'X',
                            onTap: () => DataBackupModal.show(context),
                          ),
                          _buildDesktopNavTile(
                            icon: Icons.keyboard_outlined,
                            title: 'Keyboard Shortcuts',
                            shortcut: '?',
                            onTap: () =>
                                KeyboardShortcutsModal.show(context),
                          ),
                          _buildDesktopNavTile(
                            icon: Icons.admin_panel_settings_rounded,
                            title: 'Admin Portal',
                            shortcut: 'Ctrl+Shift+A',
                            onTap: () => AdminPortalScreen.show(context),
                          ),
                        ],
                      ),
                    ),

                    // Footer with Theme Switcher & Cloud Sync
                    const Divider(),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        SyncStatusIndicator(),
                        ThemeSwitcherButton(),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const VerticalDivider(width: 1, thickness: 1),

            // Center Interaction Deck (Flex: 6, max 920px)
            Expanded(
              flex: 6,
              child: FocusTraversalGroup(
                policy: ReadingOrderTraversalPolicy(),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 920),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 24,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildNetHydrationCard(context, ref),
                          const SizedBox(height: 20),
                          const AnimalFluidHabitatView(),
                          const SizedBox(height: 24),
                          const QuickLogDock(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const VerticalDivider(width: 1, thickness: 1),

            // Right Telemetry Deck (380px)
            SizedBox(
              width: 380,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const WeatherActivityBar(),
                    const SizedBox(height: 16),
                    _buildAiCoachCard(context, ref),
                    const SizedBox(height: 16),
                    _buildCompanionEvolutionCard(context, ref),
                    const SizedBox(height: 16),
                    const MigrationForecastStrip(),
                    const SizedBox(height: 16),
                    const WeeklyCollectionAlbumStrip(),
                    const SizedBox(height: 16),
                    _buildTodayEntriesList(context, ref),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);
  }

  // =========================================================================
  // REUSABLE SUB-COMPONENTS
  // =========================================================================

  /// Generates a fluid ambient atmospheric background gradient derived from the
  /// active biome's sky gradient and ambient colors, alpha-blended with the theme.
  BoxDecoration _buildBiomeBackgroundDecoration(
    HydrationBiome biome,
    BuildContext context,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final topColor = biome.skyGradient.isNotEmpty
        ? biome.skyGradient.first.withValues(alpha: isDark ? 0.35 : 0.12)
        : biome.ambientColor.withValues(alpha: isDark ? 0.25 : 0.08);
    final midColor = biome.skyGradient.length > 1
        ? biome.skyGradient[1].withValues(alpha: isDark ? 0.20 : 0.06)
        : biome.ambientColor.withValues(alpha: isDark ? 0.15 : 0.04);
    final baseColor = theme.scaffoldBackgroundColor;

    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.alphaBlend(topColor, baseColor),
          Color.alphaBlend(midColor, baseColor),
          baseColor,
        ],
        stops: const [0.0, 0.45, 1.0],
      ),
    );
  }

  Widget _buildDesktopNavTile({
    required IconData icon,
    required String title,
    required String shortcut,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        leading: Icon(icon, size: 20),
        title: Text(title, style: const TextStyle(fontSize: 13)),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.white10,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            shortcut,
            style: const TextStyle(
              fontSize: 10,
              fontFamily: 'monospace',
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        onTap: onTap,
      ),
    );
  }

  Widget _buildNetHydrationCard(BuildContext context, WidgetRef ref) {
    final hydrationState = ref.watch(hydrationProvider);
    final habitatState = ref.watch(animalHabitatProvider);
    final goal = hydrationState.goal;
    final activeAnimal = habitatState.activeAnimal;
    final progressPct = goal.progressPercent;
    final netMl = goal.netHydrationMl.toStringAsFixed(0);
    final targetMl = goal.effectiveGoalMl;

    return Semantics(
      button: true,
      label:
          '${activeAnimal.name} hydration status: $netMl of $targetMl milliliters, $progressPct percent complete. Tap to view analytics.',
      child: Card(
        margin: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => PredictiveAnalyticsSheet.show(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text(
                            'Net Hydration Today',
                            style: TextStyle(color: Colors.white70),
                          ),
                          SyncStatusIndicator(),
                        ],
                      ),
                      const SizedBox(height: 6),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '$netMl / $targetMl ml',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: AppColors.cyanPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${goal.remainingMl.toStringAsFixed(0)} ml remaining',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white54,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Semantics(
                  excludeSemantics: true,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 62,
                        height: 62,
                        child: CircularProgressIndicator(
                          value: goal.progressFraction,
                          strokeWidth: 5.5,
                          backgroundColor: AppColors.oceanDeep,
                          color: AppColors.cyanPrimary,
                        ),
                      ),
                      Text(
                        '$progressPct%',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAiCoachCard(BuildContext context, WidgetRef ref) {
    final aiState = ref.watch(aiCoachProvider);
    final recommendation = aiState.recommendation;
    final message = recommendation?.companionMessage ??
        'Staying hydrated throughout the day boosts cognitive clarity and vital metabolism.';
    final suggestedBeverage =
        recommendation?.suggestedBeverage ?? BeverageType.pureWater;
    final suggestedVolume = recommendation?.suggestedVolumeMl ?? 250.0;
    final swap = recommendation?.beverageSwap;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.psychology,
                  color: AppColors.cyanPrimary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'AI Hydration Coach',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.open_in_new, size: 16),
                  tooltip: 'Open AI Coach Dialogue',
                  onPressed: () => AiCoachSheet.show(context),
                ),
              ],
            ),
            if (recommendation != null) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.cyanPrimary.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${recommendation.scenario.iconEmoji} ${recommendation.scenario.label}',
                      style: const TextStyle(
                        color: AppColors.cyanPrimary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Text(
              message,
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
            if (swap != null && !aiState.proactiveBannerDismissed) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF26A69A).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFF26A69A).withValues(alpha: 0.4),
                  ),
                ),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '🔄 Swap ${swap.fromBeverage.name} → ${swap.toBeverage.name} (+${swap.netGainPercent}%)',
                      style: const TextStyle(
                        color: Color(0xFF80CBC4),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () {
                        unawaited(
                          ref.read(aiCoachProvider.notifier).acceptBeverageSwap(),
                        );
                      },
                      child: const Text(
                        'Swap Now',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () {
                ref.read(hydrationProvider.notifier).logDrink(
                      beverage: suggestedBeverage,
                      volumeMl: suggestedVolume,
                    );
                ref.read(animalHabitatProvider.notifier).addXp(
                      (suggestedVolume / 10).round(),
                    );
              },
              icon: const Icon(Icons.water_drop, size: 16),
              label: Text(
                'Log ${suggestedVolume.toStringAsFixed(0)}ml ${suggestedBeverage.name}',
                style: const TextStyle(fontSize: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: suggestedBeverage.primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompanionEvolutionCard(BuildContext context, WidgetRef ref) {
    final habitatState = ref.watch(animalHabitatProvider);
    final activeAnimal = habitatState.activeAnimal;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => CompanionEvolutionModal.show(
          context,
          animal: activeAnimal,
          stage: habitatState.currentStage,
          totalXp: habitatState.userXp,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.pets,
                    color: activeAnimal.accentColor,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Evolution Stage: ${habitatState.currentStage.title}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(
                    Icons.auto_awesome,
                    size: 16,
                    color: activeAnimal.accentColor,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                habitatState.currentStage.cosmeticPerk,
                style: const TextStyle(fontSize: 13, color: Colors.white70),
              ),
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: habitatState.stageProgressFraction,
                backgroundColor: AppColors.oceanDeep,
                color: activeAnimal.accentColor,
              ),
              const SizedBox(height: 6),
              Text(
                '${habitatState.xpUntilNextStage} XP needed for next stage • Tap to view perks',
                style: const TextStyle(fontSize: 11, color: Colors.white54),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTodayEntriesList(BuildContext context, WidgetRef ref) {
    final hydrationState = ref.watch(hydrationProvider);

    if (hydrationState.entries.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Today\'s Entries (${hydrationState.entries.length})',
                style: const TextStyle(fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            TextButton(
              onPressed: () {
                ref.read(hydrationRepositoryProvider).clearTodayEntries();
                ref.read(hydrationProvider.notifier).loadToday();
              },
              child: const Text('Clear All'),
            ),
          ],
        ),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: hydrationState.entries.length,
          itemBuilder: (BuildContext context, int index) {
            final HydrationEntry entry = hydrationState.entries[index];
            final bev = entry.beverage;
            return Material(
              color: Colors.transparent,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: bev.primaryColor.withValues(alpha: 0.2),
                  child:
                      Icon(Icons.water_drop, color: bev.primaryColor, size: 18),
                ),
                title: Text(bev.name),
                subtitle: Text(
                  '${entry.volumeMl.toStringAsFixed(0)}ml • Net: ${entry.netHydrationMl.toStringAsFixed(0)}ml',
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, size: 18),
                  onPressed: () {
                    ref.read(hydrationProvider.notifier).removeEntry(entry.id);
                  },
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
