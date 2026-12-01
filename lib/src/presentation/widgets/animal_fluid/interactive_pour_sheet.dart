import 'dart:async';
import 'dart:math' as math;
import 'package:aquawild/src/core/services/audio_haptics_service.dart';
import 'package:aquawild/src/core/theme/app_colors.dart';
import 'package:aquawild/src/domain/models/beverage_type.dart';
import 'package:aquawild/src/presentation/controllers/beverage_preferences_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Redesigned v3.0 Interactive Pour Studio Modal:
/// - Wave-animated luminous glass vessel with drag-to-pour AND WCAG 2.2
///   tap steppers (-25ml / +25ml) + semantic slider actions
/// - Zero-overflow layout across 320px viewports, compact heights, and 200% text scaling
/// - Real-time bioavailability readout & safe Favorite beverage pinning
class InteractivePourSheet extends StatefulWidget {
  final BeverageType initialBeverage;
  final ValueChanged<double> onPourConfirmed;
  final void Function(BeverageType beverage, double volumeMl)?
      onBeveragePourConfirmed;

  const InteractivePourSheet({
    super.key,
    required this.initialBeverage,
    required this.onPourConfirmed,
    this.onBeveragePourConfirmed,
  });

  @override
  State<InteractivePourSheet> createState() => _InteractivePourSheetState();
}

class _InteractivePourSheetState extends State<InteractivePourSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveTicker;
  late BeverageType _selectedBeverage;
  double _volumeMl = 300.0;
  bool _isPinnedLocal = false;
  static const double _minMl = 50.0;
  static const double _maxMl = 1000.0;

  @override
  void initState() {
    super.initState();
    _selectedBeverage = widget.initialBeverage;
    _volumeMl = widget.initialBeverage.presetVolumesMl.isNotEmpty
        ? widget.initialBeverage.presetVolumesMl.first.toDouble()
        : 300.0;
    _waveTicker = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPinnedState();
  }

  @override
  void dispose() {
    _waveTicker.dispose();
    super.dispose();
  }

  ProviderContainer? _maybeContainer() {
    try {
      return ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      return null;
    }
  }

  void _syncPinnedState() {
    final container = _maybeContainer();
    if (container == null) return;
    _isPinnedLocal = container
        .read(beveragePreferencesProvider)
        .isFavorite(_selectedBeverage.id);
  }

  Future<void> _togglePinFavorite() async {
    unawaited(AudioHapticsService.playTap());
    final container = _maybeContainer();
    if (container != null) {
      await container
          .read(beveragePreferencesProvider.notifier)
          .toggleFavorite(_selectedBeverage.id);
      if (!mounted) return;
      setState(() {
        _isPinnedLocal = container
            .read(beveragePreferencesProvider)
            .isFavorite(_selectedBeverage.id);
      });
    } else {
      setState(() {
        _isPinnedLocal = !_isPinnedLocal;
      });
    }
  }

  void _updateVolume(double newVol) {
    final clamped = newVol.clamp(_minMl, _maxMl);
    // Snap to nearest 10ml
    final snapped = (clamped / 10).round() * 10.0;
    if (snapped != _volumeMl) {
      AudioHapticsService.instance.onSliderTick();
      if (!MediaQuery.disableAnimationsOf(context)) {
        _waveTicker.forward(from: 0.0);
      }
      setState(() {
        _volumeMl = snapped;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final bool reducedMotion = media.disableAnimations;
    final netHydration = _selectedBeverage.calculateNetHydration(_volumeMl);
    final heightFraction =
        ((_volumeMl - _minMl) / (_maxMl - _minMl)).clamp(0.06, 1.0);
    final double maxSheetHeight =
        math.min(660.0, math.max(360.0, media.size.height * 0.90));
    final bool compactViewport = media.size.height < 640 ||
        media.textScaler.scale(1.0) > 1.35;

    final beverages = _maybeContainer()
            ?.read(beveragePreferencesProvider)
            .orderedBeverages(BeverageType.allBeverages) ??
        BeverageType.allBeverages;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxSheetHeight),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surfaceDark,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          border: Border(
            top: BorderSide(color: AppColors.cardGlassBorderDark, width: 1.5),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drag handle pill
                Container(
                  width: 48,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 12),

                // Header Row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _selectedBeverage.primaryColor
                            .withValues(alpha: 0.18),
                        border: Border.all(
                          color: _selectedBeverage.primaryColor
                              .withValues(alpha: 0.5),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _selectedBeverage.iconEmoji,
                        style: const TextStyle(fontSize: 18),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _selectedBeverage.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            'Net Hydration: ${netHydration.toStringAsFixed(0)} ml (${(_selectedBeverage.hydrationIndex * 100).round()}% bioavailable)',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: _selectedBeverage.primaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: _isPinnedLocal
                          ? 'Unpin ${_selectedBeverage.name} from favorites'
                          : 'Pin ${_selectedBeverage.name} to favorites',
                      child: IconButton(
                        icon: Icon(
                          _isPinnedLocal
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: _isPinnedLocal
                              ? const Color(0xFFFFD54F)
                              : Colors.white60,
                        ),
                        tooltip: _isPinnedLocal
                            ? 'Pinned Favorite'
                            : 'Pin to Favorites',
                        onPressed: _togglePinFavorite,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white70),
                      tooltip: 'Close',
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Intrinsic-height horizontal beverage chip selector (200% text-scale safe)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: beverages.map((bev) {
                      final isSelected = bev.id == _selectedBeverage.id;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          avatar: CircleAvatar(
                            backgroundColor: bev.primaryColor,
                            radius: 6,
                          ),
                          label: Text(
                            '${bev.iconEmoji} ${bev.name.split(' ').first}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: isSelected ? Colors.white : Colors.white70,
                            ),
                          ),
                          selected: isSelected,
                          selectedColor:
                              bev.primaryColor.withValues(alpha: 0.35),
                          backgroundColor: const Color(0xFF162947),
                          checkmarkColor: Colors.white,
                          side: BorderSide(
                            color: isSelected
                                ? bev.primaryColor
                                : Colors.white12,
                          ),
                          onSelected: (val) {
                            if (val) {
                              AudioHapticsService.playTap();
                              if (!reducedMotion) {
                                _waveTicker.forward(from: 0.0);
                              }
                              setState(() {
                                _selectedBeverage = bev;
                              });
                              _syncPinnedState();
                            }
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 14),

                // Interactive Luminous Pour Vessel + Accessible Stepper Controls
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Semantics(
                      button: true,
                      label: 'Decrease pour volume by 25 milliliters',
                      child: IconButton.outlined(
                        onPressed: _volumeMl > _minMl
                            ? () => _updateVolume(_volumeMl - 25.0)
                            : null,
                        icon: const Icon(Icons.remove_rounded),
                        tooltip: '-25 ml',
                        style: IconButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white24),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Semantics(
                      slider: true,
                      label: 'Interactive pour volume vessel for ${_selectedBeverage.name}',
                      value: '${_volumeMl.toInt()} ml',
                      increasedValue:
                          '${(_volumeMl + 25).clamp(_minMl, _maxMl).toInt()} ml',
                      decreasedValue:
                          '${(_volumeMl - 25).clamp(_minMl, _maxMl).toInt()} ml',
                      onIncrease: () => _updateVolume(_volumeMl + 25.0),
                      onDecrease: () => _updateVolume(_volumeMl - 25.0),
                      child: GestureDetector(
                        onVerticalDragUpdate: (details) {
                          final delta = details.primaryDelta;
                          if (delta == null) return;
                          _updateVolume(_volumeMl - (delta * 3.0));
                        },
                        child: Container(
                          width: compactViewport ? 124 : 148,
                          height: compactViewport ? 164 : 210,
                          decoration: BoxDecoration(
                            color: AppColors.cardGlassDark,
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: _selectedBeverage.primaryColor
                                  .withValues(alpha: 0.65),
                              width: 2.0,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(26),
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: AnimatedBuilder(
                                    animation: _waveTicker,
                                    builder: (context, _) => CustomPaint(
                                      painter: _PourStudioWavePainter(
                                        fillFraction: heightFraction,
                                        primaryColor:
                                            _selectedBeverage.primaryColor,
                                        secondaryColor:
                                            _selectedBeverage.secondaryColor,
                                        phase: reducedMotion
                                            ? 0.0
                                            : _waveTicker.value *
                                                math.pi *
                                                2.0,
                                        reducedMotion: reducedMotion,
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned.fill(
                                  child: Center(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Padding(
                                        padding: const EdgeInsets.all(8.0),
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              _volumeMl.toStringAsFixed(0),
                                              style: const TextStyle(
                                                fontSize: 36,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white,
                                                shadows: [
                                                  Shadow(
                                                    color: Colors.black54,
                                                    blurRadius: 8,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const Text(
                                              'ml',
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white70,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const Positioned(
                                  right: 10,
                                  bottom: 10,
                                  child: Icon(
                                    Icons.unfold_more_rounded,
                                    color: Colors.white38,
                                    size: 18,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Semantics(
                      button: true,
                      label: 'Increase pour volume by 25 milliliters',
                      child: IconButton.outlined(
                        onPressed: _volumeMl < _maxMl
                            ? () => _updateVolume(_volumeMl + 25.0)
                            : null,
                        icon: const Icon(Icons.add_rounded),
                        tooltip: '+25 ml',
                        style: IconButton.styleFrom(
                          foregroundColor: _selectedBeverage.primaryColor,
                          side: BorderSide(
                            color: _selectedBeverage.primaryColor
                                .withValues(alpha: 0.6),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Preset Quick Buttons (Single Wrap prevents overflow at 320px & 200% scaling)
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8.0,
                  runSpacing: 6.0,
                  children: [150.0, 250.0, 350.0, 500.0].map((v) {
                    final isSelected = (_volumeMl - v).abs() < 5;
                    return ChoiceChip(
                      label: Text('${v.toInt()}ml'),
                      selected: isSelected,
                      onSelected: (_) => _updateVolume(v),
                      selectedColor: _selectedBeverage.primaryColor,
                      labelStyle: TextStyle(
                        color: isSelected
                            ? AppColors.surfaceAbyssal
                            : Colors.white70,
                        fontWeight: FontWeight.bold,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),

                // Confirm Action Button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () {
                      AudioHapticsService.instance.onDrinkLogged();
                      widget.onPourConfirmed(_volumeMl);
                      widget.onBeveragePourConfirmed
                          ?.call(_selectedBeverage, _volumeMl);
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _selectedBeverage.primaryColor,
                      foregroundColor: AppColors.surfaceAbyssal,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Log +${_volumeMl.toStringAsFixed(0)} ml ${_selectedBeverage.name}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PourStudioWavePainter extends CustomPainter {
  final double fillFraction;
  final Color primaryColor;
  final Color secondaryColor;
  final double phase;
  final bool reducedMotion;

  _PourStudioWavePainter({
    required this.fillFraction,
    required this.primaryColor,
    required this.secondaryColor,
    required this.phase,
    required this.reducedMotion,
  });

  final Paint _fillPaint = Paint()..style = PaintingStyle.fill;
  final Paint _meniscusPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0;
  final Paint _bubblePaint = Paint()..style = PaintingStyle.fill;

  @override
  void paint(Canvas canvas, Size size) {
    final double surfaceY = size.height * (1.0 - fillFraction.clamp(0.0, 1.0));
    final double amp = reducedMotion ? 0.0 : 4.5;

    final Path wavePath = Path()..moveTo(0, size.height);
    wavePath.lineTo(0, surfaceY);

    final Path crestPath = Path()..moveTo(0, surfaceY);
    const int segments = 24;
    for (int i = 0; i <= segments; i++) {
      final double t = i / segments;
      final double x = t * size.width;
      final double waveY =
          surfaceY + math.sin((t * math.pi * 2.5) + phase) * amp;
      wavePath.lineTo(x, waveY);
      if (i == 0) {
        crestPath.moveTo(x, waveY);
      } else {
        crestPath.lineTo(x, waveY);
      }
    }
    wavePath
      ..lineTo(size.width, size.height)
      ..close();

    final rect = Offset.zero & size;
    _fillPaint.shader = LinearGradient(
      begin: Alignment.bottomCenter,
      end: Alignment.topCenter,
      colors: [
        secondaryColor.withValues(alpha: 0.92),
        primaryColor.withValues(alpha: 0.78),
      ],
    ).createShader(rect);
    canvas.drawPath(wavePath, _fillPaint);

    _meniscusPaint.color = Colors.white.withValues(alpha: 0.45);
    canvas.drawPath(crestPath, _meniscusPaint);

    if (!reducedMotion && fillFraction > 0.15) {
      _bubblePaint.color = Colors.white.withValues(alpha: 0.25);
      for (int b = 0; b < 4; b++) {
        final double bx = size.width * (0.2 + b * 0.2);
        final double rise = ((phase / (math.pi * 2.0)) + b * 0.27) % 1.0;
        final double by =
            size.height - (rise * (size.height - surfaceY - 12.0));
        if (by > surfaceY + 6.0 && by < size.height - 6.0) {
          canvas.drawCircle(Offset(bx, by), 2.5 + (b % 2), _bubblePaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PourStudioWavePainter oldDelegate) {
    return oldDelegate.fillFraction != fillFraction ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.secondaryColor != secondaryColor ||
        oldDelegate.phase != phase ||
        oldDelegate.reducedMotion != reducedMotion;
  }
}
