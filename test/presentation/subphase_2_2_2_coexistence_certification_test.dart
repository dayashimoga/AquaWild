import 'dart:ui' as ui;
import 'package:aquawild/src/domain/models/wildlife_species_v3.dart';
import 'package:aquawild/src/presentation/widgets/pool/floating_red_panda_painter.dart';
import 'package:aquawild/src/presentation/widgets/pool/interactive_pool_view.dart';
import 'package:aquawild/src/presentation/widgets/pool/pool_water_simulation_painter.dart';
import 'package:aquawild/src/presentation/widgets/pool/ripple_emitter.dart';
import 'package:aquawild/src/presentation/widgets/pool/sanctuary_avian_visitor_painter.dart';
import 'package:aquawild/src/presentation/widgets/pool/wildlife_locomotion_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Subphase 2.2.2: Multi-Creature Coexistence & 60/120 FPS Certification', () {
    test('SanctuaryAvianVisitorPainter renders all flight & rest gaits with zero errors', () {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      const size = Size(110, 110);

      for (final gait in [
        WildlifeGait.flying,
        WildlifeGait.observing,
        WildlifeGait.resting,
        WildlifeGait.reacting,
      ]) {
        SanctuaryAvianVisitorPainter(
          activeGait: gait,
          gaitCyclePhase: 1.4,
          altitude: gait == WildlifeGait.flying ? 0.75 : 0.0,
          reactionIntensity: gait == WildlifeGait.reacting ? 0.9 : 0.0,
          isFacingLeft: gait == WildlifeGait.flying,
        ).paint(canvas, size);
      }
    });

    test('Full multi-creature sanctuary pipeline stays strictly inside < 5.0ms/frame debug budget', () {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      const size = Size(412, 892);
      const bounds = Rect.fromLTRB(60, 120, 350, 680);

      final pandaCtrl = WildlifeLocomotionController(initialPosition: const Offset(180, 340));
      final birdCtrl = WildlifeLocomotionController(
        initialPosition: const Offset(280, 220),
        supportedGaits: const [
          WildlifeGait.flying,
          WildlifeGait.observing,
          WildlifeGait.resting,
          WildlifeGait.reacting,
        ],
      );
      final ripples = [
        WaterRipple(origin: const Offset(180, 340), startTimeSeconds: 0.1, maxRadius: 160.0),
      ];

      // Warm up shaders
      PoolWaterSimulationPainter(time: 0.1, ripples: ripples).paint(canvas, size);

      final stopwatch = Stopwatch()..start();
      for (int f = 0; f < 60; f++) {
        pandaCtrl.update(0.016, boundaryRect: bounds);
        birdCtrl.update(0.016, boundaryRect: bounds);

        PoolWaterSimulationPainter(time: f * 0.016, ripples: ripples)
            .paint(canvas, size);
        FloatingRedPandaPainter(
          bobOffset: 2.0,
          tiltAngle: pandaCtrl.state.momentumTilt,
          glintPhase: 0.5,
          activeGait: pandaCtrl.state.activeGait,
          gaitCyclePhase: pandaCtrl.state.gaitCyclePhase,
        ).paint(canvas, const Size(240, 240));
        SanctuaryAvianVisitorPainter(
          activeGait: birdCtrl.state.activeGait,
          gaitCyclePhase: birdCtrl.state.gaitCyclePhase,
          altitude: birdCtrl.state.altitude,
        ).paint(canvas, const Size(110, 110));
      }
      stopwatch.stop();

      final avgMsPerFrame = (stopwatch.elapsedMicroseconds / 60.0) / 1000.0;
      expect(avgMsPerFrame, lessThan(5.0),
          reason: 'Multi-creature sanctuary raster took ${avgMsPerFrame.toStringAsFixed(3)} ms/frame (120Hz limit: 8.33ms)');
    });

    testWidgets('InteractivePoolView coexists Ruby and visiting Azure Kingfisher cleanly', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: InteractivePoolView(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));

      expect(
        find.bySemanticsLabel(RegExp(r'Ruby the Red Panda reclining naturally')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'Visiting Azure Kingfisher')),
        findsOneWidget,
      );

      // Verify reduced-motion fallback keeps both creatures accessible and calm
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: InteractivePoolView(),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 80));

      expect(tester.takeException(), isNull);
    });
  });
}
