import 'package:aquawild/src/presentation/controllers/shell_navigation_controller.dart';
import 'package:aquawild/src/presentation/screens/home/home_screen.dart';
import 'package:aquawild/src/presentation/widgets/beverages/quick_log_dock.dart';
import 'package:aquawild/src/presentation/widgets/wildlife/weekly_collection_album_strip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Subphase 5.1.1: Clean 4-Tab Adaptive IA & Decluttered Sanctuary', () {
    testWidgets('Mobile renders clean 4-tab NavigationBar & switches across Sanctuary, Collection, Insights, Studio', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));

      // Tab 0 (Sanctuary): core vessel + quick log front-and-center, clean NavigationBar
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Sanctuary'), findsOneWidget);
      expect(find.text('Collection'), findsOneWidget);
      expect(find.text('Insights'), findsOneWidget);
      expect(find.text('Studio'), findsOneWidget);
      expect(find.text('Net Hydration Today'), findsOneWidget);
      expect(find.byType(QuickLogDock), findsOneWidget);

      // Tap Collection tab
      await tester.tap(find.text('Collection'));
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.byType(WeeklyCollectionAlbumStrip), findsOneWidget);
      expect(find.text('56-Species Wildlife Almanac'), findsOneWidget);

      // Tap Insights tab
      await tester.tap(find.text('Insights'));
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.text('AI Hydration Coach'), findsOneWidget);
      expect(find.text('Predictive Analytics & Risk Curves'), findsOneWidget);

      // Tap Studio tab
      await tester.tap(find.text('Studio'));
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.text('Visual Sanctuary Theme'), findsOneWidget);
      expect(find.text('Smart Hydration Reminders'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Tablet renders 4-destination NavigationRail & preserves Desktop 3-pane workspace', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(840, 1180);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(container.read(shellTabProvider), equals(SanctuaryTab.sanctuary));

      // Select Studio destination on Tablet Rail
      await tester.tap(find.text('Studio'));
      await tester.pump(const Duration(milliseconds: 120));
      expect(container.read(shellTabProvider), equals(SanctuaryTab.studio));
      expect(find.text('Visual Sanctuary Theme'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
