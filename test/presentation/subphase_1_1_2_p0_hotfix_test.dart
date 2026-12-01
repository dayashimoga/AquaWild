import 'package:aquawild/src/domain/models/beverage_type.dart';
import 'package:aquawild/src/presentation/screens/home/home_screen.dart';
import 'package:aquawild/src/presentation/widgets/animal_fluid/interactive_pour_sheet.dart';
import 'package:aquawild/src/presentation/widgets/biomes/biome_companion_selector_sheet.dart';
import 'package:aquawild/src/presentation/widgets/pool/interactive_pool_view.dart';
import 'package:aquawild/src/presentation/widgets/pool/mascot_kinematic_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Subphase 1.1.2 P0 Screenshot Defect Regression Tests', () {
    test('MascotKinematicController.ensureWithinBounds recovers from zero/offscreen origin', () {
      final controller = MascotKinematicController(
        initialPosition: Offset.zero,
      );
      const safeBounds = Rect.fromLTRB(80, 140, 280, 560);
      const fallback = Offset(180, 320);

      controller.ensureWithinBounds(safeBounds, fallbackCenter: fallback);

      expect(controller.position.dx, equals(180.0));
      expect(controller.position.dy, equals(320.0));
      expect(safeBounds.contains(controller.position), isTrue);
    });

    testWidgets(
      'InteractivePoolView re-centers mascot cleanly when viewport expands from 0x0 degenerate bounds',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        double boxWidth = 0.0;
        double boxHeight = 0.0;
        late StateSetter setHostState;

        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  padding: const EdgeInsets.only(top: 32, bottom: 24),
                ),
                child: Scaffold(
                  body: StatefulBuilder(
                    builder: (context, setState) {
                      setHostState = setState;
                      return SizedBox(
                        width: boxWidth,
                        height: boxHeight,
                        child: const InteractivePoolView(),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 30));

        // Expand viewport from degenerate 0x0 to mobile 360x800
        setHostState(() {
          boxWidth = 360.0;
          boxHeight = 800.0;
        });
        await tester.pump(const Duration(milliseconds: 50));

        final mascotPositionedFinder = find.byWidgetPredicate(
          (w) => w is Positioned && w.width == 240 && w.height == 240,
        );
        expect(mascotPositionedFinder, findsOneWidget);

        final Positioned mascotWidget = tester.widget(mascotPositionedFinder);
        // Mascot center X should be ~180 (left ~ 60), NOT -120 pinned at top-left!
        expect(mascotWidget.left ?? -999, greaterThanOrEqualTo(0.0));
        expect(mascotWidget.top ?? -999, greaterThan(20.0));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'InteractivePourSheet renders zero RenderFlex overflow on narrow 320px and 360px phones',
      (tester) async {
        for (final width in [320.0, 360.0]) {
          tester.view.physicalSize = Size(width, 640);
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            MaterialApp(
              home: Builder(
                builder: (context) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    padding: const EdgeInsets.only(top: 28, bottom: 24),
                  ),
                  child: Scaffold(
                    body: Align(
                      alignment: Alignment.bottomCenter,
                      child: InteractivePourSheet(
                        initialBeverage: BeverageType.pureWater,
                        onPourConfirmed: (_) {},
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.byType(Wrap), findsOneWidget);
          expect(find.text('150ml'), findsOneWidget);
          expect(find.text('500ml'), findsOneWidget);
        }

        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      },
    );

    testWidgets(
      'BiomeCompanionSelectorSheet displays untruncated ACTIVE COMPANION header and SafeArea bottom inset',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              home: Builder(
                builder: (context) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    padding: const EdgeInsets.only(bottom: 32),
                  ),
                  child: const Scaffold(
                    body: BiomeCompanionSelectorSheet(),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('ACTIVE COMPANION'), findsOneWidget);
        expect(find.text('Ruby the Red Panda'), findsAtLeastNWidgets(1));
        expect(find.byType(SafeArea), findsAtLeastNWidgets(1));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Mobile HomeScreen AppBar renders full readable title/subtitle with zero overflow on 360px viewport',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: HomeScreen(),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('Ruby the Red Panda'), findsOneWidget);
        expect(find.textContaining('Bamboo Misty Springs'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
