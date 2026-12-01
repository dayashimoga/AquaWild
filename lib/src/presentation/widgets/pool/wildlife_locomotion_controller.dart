import 'dart:math' as math;
import 'package:flutter/animation.dart';
import '../../../domain/models/wildlife_species_v3.dart';

/// Immutable kinematic snapshot for any autonomous or interactive wildlife actor.
class WildlifeActorState {
  final Offset position;
  final Offset velocity;
  final double headingAngle;
  final WildlifeGait activeGait;
  final double momentumTilt;
  final double verticalSquash;
  final double landingBounce;
  final double altitude; // 0.0 on ground/water, >0.0 up to 1.0 when soaring/hopping
  final double gaitCyclePhase; // Continuous radians for stride / wingbeat / swim stroke
  final Offset headLookOffset; // Autonomous curiosity gaze (-1.0..1.0)
  final bool shouldEmitWake;
  final bool isFacingLeft;
  final double reactionIntensity;

  const WildlifeActorState({
    required this.position,
    this.velocity = Offset.zero,
    this.headingAngle = 0.0,
    this.activeGait = WildlifeGait.observing,
    this.momentumTilt = 0.0,
    this.verticalSquash = 1.0,
    this.landingBounce = 0.0,
    this.altitude = 0.0,
    this.gaitCyclePhase = 0.0,
    this.headLookOffset = Offset.zero,
    this.shouldEmitWake = false,
    this.isFacingLeft = false,
    this.reactionIntensity = 0.0,
  });
}

/// Unified 6-Gait Autonomous & Interactive Wildlife Locomotion Engine:
/// - Drives continuous autonomous behavior across `walking`, `flying`, `swimming`,
///   `resting`, `observing`, and `reacting` gaits filtered by species capabilities.
/// - Smoothly intercepts any user tap/click (`moveTo`) with $C^1$-continuous spline travel.
/// - Enforces viewport-responsive boundary anchoring (`ensureWithinBounds`) and calm
///   reduced-motion fallbacks at zero per-frame object allocations.
class WildlifeLocomotionController {
  final List<WildlifeGait> supportedGaits;
  final math.Random _random;
  final bool autonomousEnabled;

  Offset _currentPosition;
  Offset _startPosition;
  Offset _targetPosition;
  Offset _velocity = Offset.zero;
  Offset _headLookOffset = Offset.zero;

  // Pre-allocated C1 cubic Bezier spline control points (zero GC allocations)
  Offset _cp0 = Offset.zero;
  Offset _cp1 = Offset.zero;
  Offset _cp2 = Offset.zero;
  Offset _cp3 = Offset.zero;

  WildlifeGait _activeGait;
  double _headingAngle = 0.0;
  double _momentumTilt = 0.0;
  double _verticalSquash = 1.0;
  double _landingBounce = 0.0;
  double _altitude = 0.0;
  double _gaitCyclePhase = 0.0;
  double _reactionIntensity = 0.0;
  bool _isFacingLeft = false;

  double _phaseTimer = 0.0;
  double _phaseDuration = 1.8;
  double _distanceSinceLastWake = 0.0;
  bool _emitWakeThisFrame = false;
  bool _isTransitUserDriven = false;
  int _autonomousStepCounter = 0;

  WildlifeLocomotionController({
    required Offset initialPosition,
    this.supportedGaits = const [
      WildlifeGait.swimming,
      WildlifeGait.walking,
      WildlifeGait.resting,
      WildlifeGait.observing,
      WildlifeGait.reacting,
    ],
    this.autonomousEnabled = true,
    int randomSeed = 42,
  })  : _currentPosition = initialPosition,
        _startPosition = initialPosition,
        _targetPosition = initialPosition,
        _random = math.Random(randomSeed),
        _activeGait = supportedGaits.contains(WildlifeGait.observing)
            ? WildlifeGait.observing
            : supportedGaits.first;

  WildlifeActorState get state => WildlifeActorState(
        position: _currentPosition,
        velocity: _velocity,
        headingAngle: _headingAngle,
        activeGait: _activeGait,
        momentumTilt: _momentumTilt,
        verticalSquash: _verticalSquash,
        landingBounce: _landingBounce,
        altitude: _altitude,
        gaitCyclePhase: _gaitCyclePhase,
        headLookOffset: _headLookOffset,
        shouldEmitWake: _emitWakeThisFrame,
        isFacingLeft: _isFacingLeft,
        reactionIntensity: _reactionIntensity,
      );

  Offset get position => _currentPosition;
  WildlifeGait get activeGait => _activeGait;

  bool get isInTransit =>
      _activeGait == WildlifeGait.swimming ||
      _activeGait == WildlifeGait.walking ||
      _activeGait == WildlifeGait.flying;

  /// Picks the primary locomotion gait matching this species' natural physiology.
  WildlifeGait resolveTransitGait({WildlifeGait? preferredGait}) {
    if (preferredGait != null && supportedGaits.contains(preferredGait)) {
      return preferredGait;
    }
    // When alternating patrols, alternate swimming & walking if species does both
    final hasSwim = supportedGaits.contains(WildlifeGait.swimming);
    final hasWalk = supportedGaits.contains(WildlifeGait.walking);
    if (supportedGaits.contains(WildlifeGait.flying)) {
      return WildlifeGait.flying;
    }
    if (hasSwim && hasWalk) {
      return (_autonomousStepCounter.isEven)
          ? WildlifeGait.swimming
          : WildlifeGait.walking;
    }
    if (hasSwim) return WildlifeGait.swimming;
    if (hasWalk) return WildlifeGait.walking;
    return supportedGaits.first;
  }

  /// Ensures positions stay strictly inside [boundaryRect], recovering from degenerate origins.
  void ensureWithinBounds(
    Rect boundaryRect, {
    Offset? fallbackCenter,
  }) {
    final bool wasDegenerate =
        _currentPosition.dx < 20.0 || _currentPosition.dy < 20.0;

    if (wasDegenerate && fallbackCenter != null) {
      final Offset safeCenter = _clampToRect(fallbackCenter, boundaryRect);
      _currentPosition = safeCenter;
      _startPosition = safeCenter;
      _targetPosition = safeCenter;
      _velocity = Offset.zero;
      return;
    }

    _currentPosition = _clampToRect(_currentPosition, boundaryRect);
    _startPosition = _clampToRect(_startPosition, boundaryRect);
    _targetPosition = _clampToRect(_targetPosition, boundaryRect);
  }

  /// Commands immediate or smooth C1-continuous cubic Bezier transit toward [target].
  /// Accepts optional [obstacleRects] to steer curves smoothly around sanctuary cards or rocks.
  void moveTo(
    Offset target, {
    required Rect boundaryRect,
    List<Rect> obstacleRects = const [],
    WildlifeGait? preferredGait,
    bool immediate = false,
    bool userDriven = true,
  }) {
    final Offset clampedTarget = _avoidObstacles(
      _clampToRect(target, boundaryRect),
      boundaryRect: boundaryRect,
      obstacleRects: obstacleRects,
    );

    if (immediate) {
      _currentPosition = clampedTarget;
      _startPosition = clampedTarget;
      _targetPosition = clampedTarget;
      _cp0 = clampedTarget;
      _cp1 = clampedTarget;
      _cp2 = clampedTarget;
      _cp3 = clampedTarget;
      _velocity = Offset.zero;
      _momentumTilt = 0.0;
      _verticalSquash = 1.0;
      _landingBounce = 0.0;
      _altitude = 0.0;
      _activeGait = WildlifeGait.observing;
      _phaseTimer = 0.0;
      _phaseDuration = 2.0;
      _emitWakeThisFrame = false;
      return;
    }

    final Offset chord = clampedTarget - _currentPosition;
    final double distance = chord.distance;
    if (distance < 10.0) {
      triggerReaction(intensity: 0.75);
      return;
    }

    // Preserve incoming velocity tangent before updating state for C1 redirection continuity
    final Offset entryVelocity = _velocity;

    _startPosition = _currentPosition;
    _targetPosition = clampedTarget;
    _isTransitUserDriven = userDriven;
    _activeGait = resolveTransitGait(preferredGait: preferredGait);
    _phaseTimer = 0.0;
    _distanceSinceLastWake = 0.0;
    _emitWakeThisFrame = _activeGait == WildlifeGait.swimming;

    // Speed varies cleanly by gait: flying is swift, walking/swimming glide naturally
    final double speedPxPerSec = switch (_activeGait) {
      WildlifeGait.flying => 240.0,
      WildlifeGait.swimming => 165.0,
      WildlifeGait.walking => 115.0,
      _ => 140.0,
    };
    _phaseDuration = (distance / speedPxPerSec).clamp(0.55, 2.6);

    // Construct cubic Bezier spline control points (P0..P3)
    _cp0 = _startPosition;
    _cp3 = _targetPosition;

    final Offset unitChord = chord / distance;
    final Offset perp = Offset(-unitChord.dy, unitChord.dx);
    final double arcDirection = (_autonomousStepCounter.isEven) ? 1.0 : -1.0;
    final double naturalArcAmp = (distance * 0.16).clamp(12.0, 56.0) * arcDirection;

    if (entryVelocity.distance > 12.0) {
      // Mid-transit redirection: inherit instantaneous tangent scaled cleanly by time
      final double tangentScale = (_phaseDuration * 0.26).clamp(0.10, 0.42);
      final Offset rawCp1 = _cp0 + entryVelocity * tangentScale;
      final Offset rawCp2 = _cp3 - (unitChord * (distance * 0.25)) + (perp * (naturalArcAmp * 0.45));
      _cp1 = _avoidObstacles(_clampToRect(rawCp1, boundaryRect),
          boundaryRect: boundaryRect, obstacleRects: obstacleRects);
      _cp2 = _avoidObstacles(_clampToRect(rawCp2, boundaryRect),
          boundaryRect: boundaryRect, obstacleRects: obstacleRects);
    } else {
      // Gentle organic S-arc departure from rest
      final Offset rawCp1 = _cp0 + (unitChord * (distance * 0.30)) + (perp * naturalArcAmp);
      final Offset rawCp2 = _cp3 - (unitChord * (distance * 0.30)) + (perp * (naturalArcAmp * 0.65));
      _cp1 = _avoidObstacles(_clampToRect(rawCp1, boundaryRect),
          boundaryRect: boundaryRect, obstacleRects: obstacleRects);
      _cp2 = _avoidObstacles(_clampToRect(rawCp2, boundaryRect),
          boundaryRect: boundaryRect, obstacleRects: obstacleRects);
    }

    final double dx = clampedTarget.dx - _currentPosition.dx;
    if (dx.abs() > 4.0) {
      _isFacingLeft = dx < 0;
    }
  }

  /// Alerts observing/resting wildlife to turn curiously toward nearby water ripples.
  void reactToNearbyRipple(Offset rippleOrigin) {
    final Offset delta = rippleOrigin - _currentPosition;
    if (delta.distance > 180.0 || isInTransit) return;
    _headLookOffset = Offset(
      (delta.dx / 120.0).clamp(-1.0, 1.0),
      (delta.dy / 120.0).clamp(-1.0, 1.0),
    );
    if (_activeGait == WildlifeGait.resting &&
        supportedGaits.contains(WildlifeGait.observing)) {
      enterState(WildlifeGait.observing, durationSeconds: 2.0);
    }
  }

  /// Triggers an affectionate tap/petting reaction or milestone celebration hop.
  void triggerReaction({double intensity = 1.0}) {
    _reactionIntensity = intensity.clamp(0.2, 1.0);
    if (supportedGaits.contains(WildlifeGait.reacting)) {
      _activeGait = WildlifeGait.reacting;
      _phaseTimer = 0.0;
      _phaseDuration = 0.75;
    }
  }

  /// Forces a specific non-transit behavioral state (`resting`, `observing`) cleanly.
  void enterState(WildlifeGait gait, {double durationSeconds = 2.5}) {
    if (!supportedGaits.contains(gait)) return;
    _activeGait = gait;
    _phaseTimer = 0.0;
    _phaseDuration = durationSeconds;
    if (!isInTransit) {
      _velocity = Offset.zero;
    }
  }

  /// Advances physics & autonomous state machine by [dt] seconds.
  void update(
    double dt, {
    required Rect boundaryRect,
    bool reducedMotion = false,
  }) {
    final double safeDt = dt.clamp(0.001, 0.05);
    _emitWakeThisFrame = false;

    if (reducedMotion) {
      if (isInTransit) {
        _currentPosition = _clampToRect(_targetPosition, boundaryRect);
        _startPosition = _currentPosition;
      }
      _velocity = Offset.zero;
      _momentumTilt = 0.0;
      _verticalSquash = 1.0;
      _landingBounce = 0.0;
      _altitude = 0.0;
      _reactionIntensity = 0.0;
      _activeGait = supportedGaits.contains(WildlifeGait.resting)
          ? WildlifeGait.resting
          : WildlifeGait.observing;
      return;
    }

    _phaseTimer += safeDt;
    _reactionIntensity = math.max(0.0, _reactionIntensity - safeDt * 1.1);

    switch (_activeGait) {
      case WildlifeGait.flying:
      case WildlifeGait.swimming:
      case WildlifeGait.walking:
        _stepTransit(safeDt, boundaryRect);
        break;

      case WildlifeGait.reacting:
        final double progress = (_phaseTimer / _phaseDuration).clamp(0.0, 1.0);
        final double decay = math.exp(-progress * 3.8);
        _landingBounce = -math.sin(progress * math.pi * 2.5).abs() * 14.0 * decay;
        _verticalSquash = 1.0 + math.sin(progress * math.pi * 3.0) * 0.08 * decay;
        _momentumTilt = math.sin(progress * math.pi * 4.0) * 0.08 * decay;
        _altitude = math.sin(progress * math.pi) * 0.25;
        _velocity = Offset.zero;

        if (_phaseTimer >= _phaseDuration) {
          _landingBounce = 0.0;
          _verticalSquash = 1.0;
          _momentumTilt = 0.0;
          _altitude = 0.0;
          _chooseNextAutonomousBehavior(boundaryRect);
        }
        break;

      case WildlifeGait.observing:
        _velocity = Offset.zero;
        _momentumTilt = _lerpDouble(_momentumTilt, 0.0, 0.12);
        _verticalSquash = _lerpDouble(_verticalSquash, 1.0, 0.12);
        _landingBounce = _lerpDouble(_landingBounce, 0.0, 0.12);
        _altitude = _lerpDouble(_altitude, 0.0, 0.12);
        // Gentle curious head look sweeping across pool highlights
        final double sweep = (_phaseTimer / _phaseDuration) * math.pi * 2;
        _headLookOffset = Offset(
          math.sin(sweep) * 0.55,
          math.cos(sweep * 0.7) * 0.25,
        );
        _gaitCyclePhase += safeDt * 1.4;

        if (autonomousEnabled && _phaseTimer >= _phaseDuration) {
          _chooseNextAutonomousBehavior(boundaryRect);
        }
        break;

      case WildlifeGait.resting:
        _velocity = Offset.zero;
        _momentumTilt = _lerpDouble(_momentumTilt, 0.0, 0.10);
        _verticalSquash = _lerpDouble(_verticalSquash, 0.98, 0.10);
        _landingBounce = _lerpDouble(_landingBounce, 0.0, 0.10);
        _altitude = _lerpDouble(_altitude, 0.0, 0.12);
        _headLookOffset = Offset.lerp(_headLookOffset, Offset.zero, 0.08) ?? Offset.zero;
        _gaitCyclePhase += safeDt * 0.8;

        if (autonomousEnabled && _phaseTimer >= _phaseDuration) {
          _chooseNextAutonomousBehavior(boundaryRect);
        }
        break;
    }
  }

  void _stepTransit(double safeDt, Rect boundaryRect) {
    final double progress = (_phaseTimer / _phaseDuration).clamp(0.0, 1.0);
    // Use smooth easeInOutSine along parametric Bezier u so terminal deceleration is silky
    final double u = Curves.easeInOutSine.transform(progress);
    final double oneMinusU = 1.0 - u;

    final Offset prevPosition = _currentPosition;
    final Offset bezierPoint = Offset(
      (oneMinusU * oneMinusU * oneMinusU) * _cp0.dx +
          (3 * oneMinusU * oneMinusU * u) * _cp1.dx +
          (3 * oneMinusU * u * u) * _cp2.dx +
          (u * u * u) * _cp3.dx,
      (oneMinusU * oneMinusU * oneMinusU) * _cp0.dy +
          (3 * oneMinusU * oneMinusU * u) * _cp1.dy +
          (3 * oneMinusU * u * u) * _cp2.dy +
          (u * u * u) * _cp3.dy,
    );
    _currentPosition = _clampToRect(bezierPoint, boundaryRect);
    _velocity = (_currentPosition - prevPosition) / safeDt;

    if (_velocity.distanceSquared > 2.0) {
      _headingAngle = _velocity.direction;
      if (_velocity.dx.abs() > 6.0) {
        _isFacingLeft = _velocity.dx < 0;
      }
    }

    // Gait-specific oscillation cadence, squash, & altitude lift
    if (_activeGait == WildlifeGait.flying) {
      _gaitCyclePhase += safeDt * 14.0;
      _altitude = math.sin(progress * math.pi) * 0.95;
      _verticalSquash = 1.0 + math.sin(_gaitCyclePhase) * 0.04;
      _landingBounce = -math.sin(_gaitCyclePhase) * 3.0;
    } else if (_activeGait == WildlifeGait.walking) {
      _gaitCyclePhase += safeDt * 9.5;
      _altitude = 0.0;
      _landingBounce = -math.sin(_gaitCyclePhase).abs() * 5.0;
      _verticalSquash = 1.0 + math.cos(_gaitCyclePhase * 2.0) * 0.035;
    } else {
      // Swimming gait
      _gaitCyclePhase += safeDt * 6.0;
      _altitude = 0.0;
      _landingBounce = math.sin(_gaitCyclePhase) * 2.0;
      _verticalSquash = 1.0 + (_velocity.distance / 520.0).clamp(0.0, 0.05);

      final double stepDist = (_currentPosition - prevPosition).distance;
      _distanceSinceLastWake += stepDist;
      if (_distanceSinceLastWake >= 28.0) {
        _emitWakeThisFrame = true;
        _distanceSinceLastWake = 0.0;
      }
    }

    final double targetTilt = (_velocity.dx / 380.0).clamp(-0.20, 0.20);
    _momentumTilt = _lerpDouble(_momentumTilt, targetTilt, 0.20);

    if (_phaseTimer >= _phaseDuration) {
      _currentPosition = _clampToRect(_targetPosition, boundaryRect);
      _velocity = Offset.zero;
      _altitude = 0.0;
      _landingBounce = 0.0;
      _verticalSquash = 1.0;
      _emitWakeThisFrame = _activeGait == WildlifeGait.swimming;

      if (_isTransitUserDriven) {
        _isTransitUserDriven = false;
        triggerReaction(intensity: 0.65);
      } else {
        _chooseNextAutonomousBehavior(boundaryRect);
      }
    }
  }

  void _chooseNextAutonomousBehavior(Rect boundaryRect) {
    if (!autonomousEnabled) {
      enterState(
        supportedGaits.contains(WildlifeGait.observing)
            ? WildlifeGait.observing
            : supportedGaits.first,
        durationSeconds: 2.0,
      );
      return;
    }

    _autonomousStepCounter++;
    final double roll = _random.nextDouble();

    // Alternate thoughtfully between quiet observation/rest and exploring a fresh waypoint
    if ((_activeGait == WildlifeGait.observing || _activeGait == WildlifeGait.resting) ||
        roll < 0.55) {
      if (boundaryRect.width > 24.0 && boundaryRect.height > 24.0) {
        final double nextX = boundaryRect.left +
            _random.nextDouble() * math.max(1.0, boundaryRect.width);
        final double nextY = boundaryRect.top +
            _random.nextDouble() * math.max(1.0, boundaryRect.height);
        final Offset waypoint = Offset(nextX, nextY);
        if ((waypoint - _currentPosition).distance >= 28.0) {
          moveTo(waypoint, boundaryRect: boundaryRect, userDriven: false);
          return;
        }
      }
    }

    if (roll < 0.78 && supportedGaits.contains(WildlifeGait.observing)) {
      enterState(
        WildlifeGait.observing,
        durationSeconds: 1.6 + _random.nextDouble() * 1.4,
      );
    } else if (supportedGaits.contains(WildlifeGait.resting)) {
      enterState(
        WildlifeGait.resting,
        durationSeconds: 2.2 + _random.nextDouble() * 1.6,
      );
    } else {
      enterState(
        supportedGaits.first,
        durationSeconds: 1.8,
      );
    }
  }

  static Offset _avoidObstacles(
    Offset candidate, {
    required Rect boundaryRect,
    required List<Rect> obstacleRects,
  }) {
    Offset adjusted = candidate;
    for (final obstacle in obstacleRects) {
      final Rect padded = obstacle.inflate(14.0);
      if (padded.contains(adjusted)) {
        final double distLeft = (adjusted.dx - padded.left).abs();
        final double distRight = (padded.right - adjusted.dx).abs();
        final double distTop = (adjusted.dy - padded.top).abs();
        final double distBottom = (padded.bottom - adjusted.dy).abs();
        final double minDist = math.min(
          math.min(distLeft, distRight),
          math.min(distTop, distBottom),
        );
        if (minDist == distLeft) {
          adjusted = Offset(padded.left - 2.0, adjusted.dy);
        } else if (minDist == distRight) {
          adjusted = Offset(padded.right + 2.0, adjusted.dy);
        } else if (minDist == distTop) {
          adjusted = Offset(adjusted.dx, padded.top - 2.0);
        } else {
          adjusted = Offset(adjusted.dx, padded.bottom + 2.0);
        }
      }
    }
    return _clampToRect(adjusted, boundaryRect);
  }

  static Offset _clampToRect(Offset point, Rect rect) {
    final double left = math.min(rect.left, rect.right);
    final double right = math.max(rect.left, rect.right);
    final double top = math.min(rect.top, rect.bottom);
    final double bottom = math.max(rect.top, rect.bottom);
    return Offset(
      point.dx.clamp(left, right),
      point.dy.clamp(top, bottom),
    );
  }

  static double _lerpDouble(double a, double b, double t) => a + (b - a) * t;
}
