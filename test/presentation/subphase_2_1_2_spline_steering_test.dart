import 'package:aquawild/src/domain/models/wildlife_species_v3.dart';
import 'package:aquawild/src/presentation/widgets/pool/interactive_pool_view.dart';
import 'package:aquawild/src/presentation/widgets/pool/wildlife_locomotion_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Subphase 2.1.2: C1 Cubic Bezier Interception & Spatial Steering Tests', () {
    const Rect testBounds = Rect.fromLTRB(60, 120, 440, 640);

    test('Mid-transit tap interception preserves incoming velocity direction smoothly', () {
      final controller = WildlifeLocomotionController(
        initialPosition: const Offset(100, 320),
        autonomousEnabled: false,
      );

      // Move East along X
      controller.moveTo(const Offset(400, 320), boundaryRect: testBounds);
      for (int i = 0; i < 12; i++) {
        controller.update(0.02, boundaryRect: testBounds);
      }
      final Offset preInterceptVelocity = controller.state.velocity;
      expect(preInterceptVelocity.dx, greaterThan(30.0));

      // Redirect North mid-swim
      controller.moveTo(const Offset(260, 160), boundaryRect: testBounds);
      controller.update(0.02, boundaryRect: testBounds);
      final Offset postInterceptVelocity = controller.state.velocity;

      // Velocity dot product must remain positive (continuous forward momentum curve, no abrupt snap)
      final double dot = (preInterceptVelocity.dx * postInterceptVelocity.dx) +
          (preInterceptVelocity.dy * postInterceptVelocity.dy);
      expect(dot, greaterThan(0.0));

      // Completes trajectory cleanly at destination
      for (int i = 0; i < 90; i++) {
        controller.update(0.03, boundaryRect: testBounds);
      }
      expect((controller.position - const Offset(260, 160)).distance, lessThan(2.0));
    });

    test('Organic S-arc curvature & spatial obstacle exclusion deflects cleanly', () {
      final controller = WildlifeLocomotionController(
        initialPosition: const Offset(100, 300),
        autonomousEnabled: false,
      );
      const List<Rect> obstacles = [
        Rect.fromLTRB(320, 260, 420, 380),
      ];

      // Tap inside obstacle -> destination clamped outside obstacle
      controller.moveTo(
        const Offset(360, 310),
        boundaryRect: testBounds,
        obstacleRects: obstacles,
      );
      for (int i = 0; i < 80; i++) {
        controller.update(0.03, boundaryRect: testBounds);
      }
      expect(obstacles.first.contains(controller.position), isFalse);
      expect(testBounds.contains(controller.position), isTrue);
    });

    test('Nearby splash ripple wakes resting wildlife into curious observing gaze', () {
      final controller = WildlifeLocomotionController(
        initialPosition: const Offset(220, 320),
        autonomousEnabled: false,
      );
      controller.enterState(WildlifeGait.resting);
      expect(controller.activeGait, equals(WildlifeGait.resting));

      // Nearby splash right of creature
      controller.reactToNearbyRipple(const Offset(300, 320));
      expect(controller.activeGait, equals(WildlifeGait.observing));
      expect(controller.state.headLookOffset.dx, greaterThan(0.3));
    });

    testWidgets('InteractivePoolView executes mid-transit tap curve & hover tracking smoothly', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: InteractivePoolView(),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 100));
      // Tap 1: start moving right
      await tester.tapAt(const Offset(380, 320));
      await tester.pump(const Duration(milliseconds: 180));
      // Tap 2: intercept mid-swim downward
      await tester.tapAt(const Offset(240, 460));
      await tester.pump(const Duration(milliseconds: 350));

      expect(tester.takeException(), isNull);
    });
  });
}
