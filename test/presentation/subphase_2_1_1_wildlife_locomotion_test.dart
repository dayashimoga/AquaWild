import 'package:aquawild/src/domain/models/wildlife_species_v3.dart';
import 'package:aquawild/src/presentation/widgets/pool/interactive_pool_view.dart';
import 'package:aquawild/src/presentation/widgets/pool/wildlife_locomotion_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Subphase 2.1.1: 6-Gait Autonomous Wildlife Locomotion Tests', () {
    const Rect testBounds = Rect.fromLTRB(60, 120, 420, 620);

    test('Supports all 6 gaits: walking, flying, swimming, resting, observing, reacting', () {
      // Avian actor (flying + observing + resting + reacting)
      final bird = WildlifeLocomotionController(
        initialPosition: const Offset(200, 300),
        supportedGaits: const [
          WildlifeGait.flying,
          WildlifeGait.observing,
          WildlifeGait.resting,
          WildlifeGait.reacting,
        ],
      );

      bird.moveTo(const Offset(360, 200), boundaryRect: testBounds);
      expect(bird.activeGait, equals(WildlifeGait.flying));
      for (int i = 0; i < 15; i++) {
        bird.update(0.03, boundaryRect: testBounds);
      }
      expect(bird.state.altitude, greaterThan(0.0));
      expect(bird.state.gaitCyclePhase, greaterThan(0.0));

      // Amphibian / swimmer actor (swimming + walking)
      final panda = WildlifeLocomotionController(
        initialPosition: const Offset(200, 300),
        supportedGaits: const [
          WildlifeGait.swimming,
          WildlifeGait.walking,
          WildlifeGait.resting,
          WildlifeGait.observing,
          WildlifeGait.reacting,
        ],
      );
      panda.moveTo(
        const Offset(340, 420),
        boundaryRect: testBounds,
        preferredGait: WildlifeGait.swimming,
      );
      expect(panda.activeGait, equals(WildlifeGait.swimming));

      bool emittedWake = false;
      for (int i = 0; i < 20; i++) {
        panda.update(0.03, boundaryRect: testBounds);
        if (panda.state.shouldEmitWake) emittedWake = true;
      }
      expect(emittedWake, isTrue);

      // Walking gait
      panda.moveTo(
        const Offset(100, 500),
        boundaryRect: testBounds,
        preferredGait: WildlifeGait.walking,
      );
      expect(panda.activeGait, equals(WildlifeGait.walking));

      // Resting, Observing & Reacting states
      panda.enterState(WildlifeGait.resting);
      expect(panda.activeGait, equals(WildlifeGait.resting));
      panda.enterState(WildlifeGait.observing);
      expect(panda.activeGait, equals(WildlifeGait.observing));
      panda.triggerReaction(intensity: 0.9);
      expect(panda.activeGait, equals(WildlifeGait.reacting));
      expect(panda.state.reactionIntensity, equals(0.9));
    });

    test('Autonomous patrol continuously transitions behaviors and moves inside bounds', () {
      final controller = WildlifeLocomotionController(
        initialPosition: const Offset(200, 300),
        autonomousEnabled: true,
        randomSeed: 7,
      );

      final Set<WildlifeGait> observedGaits = {controller.activeGait};
      double maxDisplacement = 0.0;

      // Simulate 12 seconds of continuous living behavior
      for (int step = 0; step < 300; step++) {
        controller.update(0.04, boundaryRect: testBounds);
        observedGaits.add(controller.activeGait);
        maxDisplacement = (controller.position - const Offset(200, 300)).distance >
                maxDisplacement
            ? (controller.position - const Offset(200, 300)).distance
            : maxDisplacement;
        expect(testBounds.contains(controller.position), isTrue);
      }

      // Must explore noticeably and visit multiple gaits autonomously
      expect(maxDisplacement, greaterThan(25.0));
      expect(observedGaits.length, greaterThanOrEqualTo(2));
    });

    test('Reduced-motion accessibility mode pauses roaming calmly inside bounds', () {
      final controller = WildlifeLocomotionController(
        initialPosition: const Offset(200, 300),
        autonomousEnabled: true,
      );
      controller.moveTo(
        const Offset(350, 450),
        boundaryRect: testBounds,
      );
      controller.update(0.016, boundaryRect: testBounds, reducedMotion: true);

      expect(controller.isInTransit, isFalse);
      expect(controller.state.velocity, equals(Offset.zero));
      expect(controller.activeGait, equals(WildlifeGait.resting));
      expect(testBounds.contains(controller.position), isTrue);
    });

    test('120 FPS performance budget for 10 simultaneous multi-gait actors (< 0.5ms/frame)', () {
      final actors = List.generate(
        10,
        (i) => WildlifeLocomotionController(
          initialPosition: Offset(100.0 + i * 20, 200.0 + i * 15),
          randomSeed: 100 + i,
        ),
      );

      final stopwatch = Stopwatch()..start();
      for (int frame = 0; frame < 120; frame++) {
        for (final actor in actors) {
          actor.update(0.0083, boundaryRect: testBounds);
        }
      }
      stopwatch.stop();

      final avgMsPerFrame = stopwatch.elapsedMicroseconds / 120.0 / 1000.0;
      expect(avgMsPerFrame, lessThan(0.5));
    });

    testWidgets('InteractivePoolView continuously animates autonomous Ruby and responds to tap', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: InteractivePoolView(),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tapAt(const Offset(320, 280));
      await tester.pump(const Duration(milliseconds: 200));

      expect(tester.takeException(), isNull);
    });
  });
}
