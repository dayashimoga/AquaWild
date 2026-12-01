import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Primary 4-tab adaptive information architecture for AquaWild v3.0.
enum SanctuaryTab {
  sanctuary(
    label: 'Sanctuary',
    semanticHint: 'Hydration vessel, quick logging and living habitat',
    icon: Icons.water_drop_outlined,
    selectedIcon: Icons.water_drop_rounded,
  ),
  collection(
    label: 'Collection',
    semanticHint: 'Weekly wildlife album, migration forecast and 56-species almanac',
    icon: Icons.menu_book_outlined,
    selectedIcon: Icons.menu_book_rounded,
  ),
  insights(
    label: 'Insights',
    semanticHint: 'Hydration analytics, AI coach, weather and daily drink history',
    icon: Icons.insights_outlined,
    selectedIcon: Icons.insights_rounded,
  ),
  studio(
    label: 'Studio',
    semanticHint: 'Themes, reminders, companion evolution, Pro store and backups',
    icon: Icons.tune_outlined,
    selectedIcon: Icons.tune_rounded,
  );

  final String label;
  final String semanticHint;
  final IconData icon;
  final IconData selectedIcon;

  const SanctuaryTab({
    required this.label,
    required this.semanticHint,
    required this.icon,
    required this.selectedIcon,
  });
}

/// Manages active adaptive shell destination cleanly across mobile and tablet layouts.
class ShellTabNotifier extends Notifier<SanctuaryTab> {
  @override
  SanctuaryTab build() => SanctuaryTab.sanctuary;

  void selectTab(SanctuaryTab tab) {
    state = tab;
  }

  void selectByIndex(int index) {
    final safeIdx = index.clamp(0, SanctuaryTab.values.length - 1);
    state = SanctuaryTab.values[safeIdx];
  }
}

final shellTabProvider = NotifierProvider<ShellTabNotifier, SanctuaryTab>(
  ShellTabNotifier.new,
);
