import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_theme.dart';

/// Available theme modes in AquaWild
enum AppThemeMode {
  hydroGlass,
  dark,
  light,
  highContrast,
  system,
  neonBioluminescence,
  minimalZen,
  cyberOcean;

  /// Whether this theme requires an active AquaWild Pro subscription or theme pack entitlement
  bool get isPremium {
    switch (this) {
      case AppThemeMode.neonBioluminescence:
      case AppThemeMode.minimalZen:
      case AppThemeMode.cyberOcean:
        return true;
      default:
        return false;
    }
  }

  /// Unique SKU identifier used in monetization entitlement resolution
  String? get themeId {
    switch (this) {
      case AppThemeMode.neonBioluminescence:
        return 'neon_bioluminescence';
      case AppThemeMode.minimalZen:
        return 'minimal_zen';
      case AppThemeMode.cyberOcean:
        return 'cyber_ocean';
      default:
        return null;
    }
  }

  String get displayName {
    switch (this) {
      case AppThemeMode.hydroGlass:
        return 'Hydro-Glass (Futuristic)';
      case AppThemeMode.dark:
        return 'Abyssal Dark';
      case AppThemeMode.light:
        return 'Crisp Light';
      case AppThemeMode.highContrast:
        return 'High Contrast (WCAG AAA)';
      case AppThemeMode.system:
        return 'System Default';
      case AppThemeMode.neonBioluminescence:
        return 'Neon Bioluminescence (PRO)';
      case AppThemeMode.minimalZen:
        return 'Minimal Zen (PRO)';
      case AppThemeMode.cyberOcean:
        return 'Cyber Ocean (PRO)';
    }
  }

  IconData get icon {
    switch (this) {
      case AppThemeMode.hydroGlass:
        return Icons.water_drop_outlined;
      case AppThemeMode.dark:
        return Icons.dark_mode_rounded;
      case AppThemeMode.light:
        return Icons.light_mode_rounded;
      case AppThemeMode.highContrast:
        return Icons.contrast_rounded;
      case AppThemeMode.system:
        return Icons.brightness_auto_rounded;
      case AppThemeMode.neonBioluminescence:
        return Icons.auto_awesome_rounded;
      case AppThemeMode.minimalZen:
        return Icons.spa_rounded;
      case AppThemeMode.cyberOcean:
        return Icons.waves_rounded;
    }
  }
}

/// State notifier managing the active theme mode with SharedPreferences persistence
class ThemeModeNotifier extends Notifier<AppThemeMode> {
  static const String _prefsKey = 'aquawild_theme_mode_v1';
  bool _hasUserMutation = false;

  @override
  AppThemeMode build() {
    Future.microtask(() => loadSavedTheme());
    return AppThemeMode.hydroGlass;
  }

  /// Hydrates the user's persisted theme unless an explicit change occurred first.
  Future<void> loadSavedTheme() async {
    if (_hasUserMutation) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted || _hasUserMutation) return;
      final savedName = prefs.getString(_prefsKey);
      if (savedName == null || savedName.isEmpty) return;
      final parsed = AppThemeMode.values.firstWhere(
        (m) => m.name == savedName,
        orElse: () => AppThemeMode.hydroGlass,
      );
      state = parsed;
    } catch (_) {}
  }

  Future<void> _persistTheme(AppThemeMode mode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, mode.name);
    } catch (_) {}
  }

  /// Sets the explicit theme mode
  void setTheme(AppThemeMode mode) {
    _hasUserMutation = true;
    state = mode;
    unawaited(_persistTheme(mode));
  }

  /// Cycles to the next theme mode in sequence
  void cycleTheme() {
    _hasUserMutation = true;
    const values = AppThemeMode.values;
    final nextIndex = (values.indexOf(state) + 1) % values.length;
    final nextMode = values[nextIndex];
    state = nextMode;
    unawaited(_persistTheme(nextMode));
  }

  /// Resolves the effective ThemeData based on the current mode and brightness
  ThemeData resolveThemeData(Brightness platformBrightness) {
    switch (state) {
      case AppThemeMode.hydroGlass:
        return AppTheme.hydroGlassTheme;
      case AppThemeMode.dark:
        return AppTheme.darkTheme;
      case AppThemeMode.light:
        return AppTheme.lightTheme;
      case AppThemeMode.highContrast:
        return AppTheme.highContrastTheme;
      case AppThemeMode.neonBioluminescence:
        return AppTheme.neonBioluminescenceTheme;
      case AppThemeMode.minimalZen:
        return AppTheme.minimalZenTheme;
      case AppThemeMode.cyberOcean:
        return AppTheme.cyberOceanTheme;
      case AppThemeMode.system:
        return platformBrightness == Brightness.dark
            ? AppTheme.hydroGlassTheme
            : AppTheme.lightTheme;
    }
  }
}

/// Riverpod provider for active application theme mode
final themeModeProvider =
    NotifierProvider<ThemeModeNotifier, AppThemeMode>(() {
  return ThemeModeNotifier();
});
