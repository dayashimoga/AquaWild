import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'src/core/constants/app_constants.dart';
import 'src/core/router/app_router.dart';
import 'src/core/theme/theme_mode_notifier.dart';
import 'src/data/repositories/local_hydration_repository.dart';
import 'src/presentation/controllers/hydration_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SharedPreferences? prefs;
  try {
    prefs = await SharedPreferences.getInstance();
  } catch (_) {}

  runApp(
    ProviderScope(
      overrides: prefs == null
          ? const []
          : [
              hydrationRepositoryProvider.overrideWithValue(
                LocalHydrationRepository(prefs),
              ),
            ],
      child: const AquaWildApp(),
    ),
  );
}

/// AquaWild Root Application Widget
class AquaWildApp extends ConsumerWidget {
  const AquaWildApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeNotifier = ref.read(themeModeProvider.notifier);
    final appThemeMode = ref.watch(themeModeProvider);
    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    final effectiveTheme = themeNotifier.resolveThemeData(platformBrightness);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: effectiveTheme,
      themeMode: appThemeMode == AppThemeMode.system
          ? ThemeMode.system
          : (effectiveTheme.brightness == Brightness.light
              ? ThemeMode.light
              : ThemeMode.dark),
      routerConfig: router,
    );
  }
}
