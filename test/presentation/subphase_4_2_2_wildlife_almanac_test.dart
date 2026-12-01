import 'package:aquawild/src/presentation/widgets/wildlife/weekly_collection_album_strip.dart';
import 'package:aquawild/src/presentation/widgets/wildlife/wildlife_almanac_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Subphase 4.2.2: 56-Species Wildlife Almanac & Field Guide', () {
    testWidgets('Almanac displays 56-species counter, filters Exotic Birds & searches cleanly', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(420, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(body: WildlifeAlmanacSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Wildlife Almanac & Field Guide'), findsOneWidget);
      expect(find.text('4 / 56 Species Discovered'), findsOneWidget);
      expect(find.text('All (56)'), findsOneWidget);

      // Switch filter to Exotic Birds (ensure chip scrolled cleanly into 420px view)
      await tester.ensureVisible(find.text('Exotic Birds'));
      await tester.tap(find.text('Exotic Birds'));
      await tester.pumpAndSettle();

      // Search for Macaw inside Birds filter
      await tester.enterText(find.byType(TextField), 'Macaw');
      await tester.pumpAndSettle();

      expect(find.text('Rio the Scarlet Macaw'), findsOneWidget);
      expect(find.text('Ruby the Red Panda'), findsNothing);

      // Tap species row to open detailed Conservation & Gait Field Guide
      await tester.tap(find.text('Rio the Scarlet Macaw'));
      await tester.pumpAndSettle();

      expect(find.text('ECOLOGICAL FACT & BEHAVIOR'), findsOneWidget);
      expect(find.text('FLYING'), findsOneWidget);
      expect(find.text('Hear Call'), findsOneWidget);

      // Stamp discovery updates discovered counter to 5 / 56
      await tester.tap(find.text('Stamp Note'));
      await tester.pumpAndSettle();
      expect(find.text('5 / 56 Species Discovered'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Almanac opens from WeeklyCollectionAlbumStrip & renders safely on 320px at 200% text scale', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: Size(320, 720),
                textScaler: TextScaler.linear(2.0),
              ),
              child: Scaffold(body: WeeklyCollectionAlbumStrip()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final almanacButton = find.byTooltip('Open Wildlife Almanac');
      expect(almanacButton, findsOneWidget);
      await tester.tap(almanacButton);
      await tester.pumpAndSettle();

      expect(find.byType(WildlifeAlmanacSheet), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
