import 'package:aquawild/src/domain/models/wildlife_species_v3.dart';
import 'package:aquawild/src/presentation/widgets/biomes/companion_avatar_renderer.dart';
import 'package:aquawild/src/presentation/widgets/gamification/achievements_gallery_sheet.dart';
import 'package:aquawild/src/presentation/widgets/wildlife/rare_sighting_celebration_modal.dart';
import 'package:aquawild/src/presentation/widgets/wildlife/weekly_collection_album_strip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Subphase 4.2.1: Editorial Mon-Sun Weekly Collection Album Strip', () {
    testWidgets('Populated Mon-Fri reference album renders 5 critters, 2 dotted placeholders & 5 / 7 badge', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final referenceAlbum = WeeklyCollectionAlbum(
        weekStartMonday: DateTime.utc(2026, 11, 30),
        slots: [
          WeeklyCollectionStamp(
            dayOfWeek: 1,
            speciesId: 'andean_llama',
            rarity: SpeciesRarity.uncommon,
            discoverySource: EncounterDiscoverySource.daily,
            earnedAt: DateTime.utc(2026, 11, 30),
          ),
          WeeklyCollectionStamp(
            dayOfWeek: 2,
            speciesId: 'grizzly_bear',
            rarity: SpeciesRarity.starter,
            discoverySource: EncounterDiscoverySource.daily,
            earnedAt: DateTime.utc(2026, 12, 1),
          ),
          WeeklyCollectionStamp(
            dayOfWeek: 3,
            speciesId: 'hawksbill_sea_turtle',
            rarity: SpeciesRarity.common,
            discoverySource: EncounterDiscoverySource.weekly,
            earnedAt: DateTime.utc(2026, 12, 2),
          ),
          WeeklyCollectionStamp(
            dayOfWeek: 4,
            speciesId: 'bengal_tiger',
            rarity: SpeciesRarity.rare,
            discoverySource: EncounterDiscoverySource.rareSpawn,
            earnedAt: DateTime.utc(2026, 12, 3),
          ),
          WeeklyCollectionStamp(
            dayOfWeek: 5,
            speciesId: 'mallard_duck',
            rarity: SpeciesRarity.common,
            discoverySource: EncounterDiscoverySource.seasonal,
            earnedAt: DateTime.utc(2026, 12, 4),
          ),
          const WeeklyCollectionStamp(dayOfWeek: 6),
          const WeeklyCollectionStamp(dayOfWeek: 7),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(12.0),
                child: WeeklyCollectionAlbumStrip(
                  overrideAlbum: referenceAlbum,
                  useEditorialCreamSurface: true,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('5 / 7'), findsOneWidget);
      expect(find.text('Mon'), findsOneWidget);
      expect(find.text('Wed'), findsOneWidget);
      expect(find.byType(CompanionAvatarRenderer), findsNWidgets(5));
      expect(tester.takeException(), isNull);

      // Tapping Wednesday collected slot opens celebration card for Coral the Sea Turtle
      final wedSlot = find.bySemanticsLabel(
        RegExp(r'Wed: Collected Coral the Sea Turtle'),
      );
      await tester.ensureVisible(wedSlot);
      await tester.tap(wedSlot);
      await tester.pumpAndSettle();

      expect(find.byType(RareSightingCelebrationModal), findsOneWidget);
      expect(find.text('Coral the Sea Turtle'), findsOneWidget);

      await tester.ensureVisible(find.text('Collect & Continue'));
      await tester.tap(find.text('Collect & Continue'));
      await tester.pumpAndSettle();
    });

    testWidgets('Empty album renders cleanly on 320px screen with 200% text scaling and inside AchievementsGallerySheet', (tester) async {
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
              child: Scaffold(
                body: AchievementsGallerySheet(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byType(WeeklyCollectionAlbumStrip),
        160.0,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(WeeklyCollectionAlbumStrip), findsOneWidget);
      expect(find.text('0 / 7'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
