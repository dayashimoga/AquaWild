import 'dart:async';
import 'package:aquawild/src/core/services/audio_haptics_service.dart';
import 'package:aquawild/src/core/theme/app_colors.dart';
import 'package:aquawild/src/domain/models/history_rollup_models.dart';
import 'package:aquawild/src/presentation/controllers/analytics_controller.dart';
import 'package:aquawild/src/presentation/widgets/analytics/multi_horizon_charts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Modal sheet presenting pinned Daily, Weekly, Monthly, and Yearly hydration
/// horizons, circadian curve tooltips, consistency rings, heatmaps & forecast.
class PredictiveAnalyticsSheet extends ConsumerStatefulWidget {
  final AnalyticsTimeHorizon initialHorizon;

  const PredictiveAnalyticsSheet({
    super.key,
    this.initialHorizon = AnalyticsTimeHorizon.weekly,
  });

  static Future<void> show(
    BuildContext context, {
    AnalyticsTimeHorizon initialHorizon = AnalyticsTimeHorizon.weekly,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          PredictiveAnalyticsSheet(initialHorizon: initialHorizon),
    );
  }

  @override
  ConsumerState<PredictiveAnalyticsSheet> createState() =>
      _PredictiveAnalyticsSheetState();
}

class _PredictiveAnalyticsSheetState
    extends ConsumerState<PredictiveAnalyticsSheet> {
  late AnalyticsTimeHorizon _selectedHorizon;

  @override
  void initState() {
    super.initState();
    _selectedHorizon = widget.initialHorizon;
  }

  @override
  Widget build(BuildContext context) {
    final analyticsState = ref.watch(analyticsProvider);
    final report = analyticsState.report;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.90,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF0B1728).withValues(alpha: 0.98),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border.all(
          color: const Color(0xFF00B4D8).withValues(alpha: 0.35),
          width: 1.5,
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      '📊 Predictive Hydration Analytics',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white70),
                    tooltip: 'Close Analytics',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Pinned Horizon Selector Strip
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: AnalyticsTimeHorizon.values.map((h) {
                  final selected = h == _selectedHorizon;
                  return ChoiceChip(
                    label: Text(MultiHorizonInsightsPanel.horizonLabel(h)),
                    selected: selected,
                    selectedColor: AppColors.cyanPrimary,
                    backgroundColor: const Color(0xFF14243B),
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color:
                          selected ? AppColors.surfaceAbyssal : Colors.white70,
                    ),
                    onSelected: (_) {
                      unawaited(AudioHapticsService.playTap());
                      setState(() => _selectedHorizon = h);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),

              Expanded(
                child: report == null
                    ? const Center(child: CircularProgressIndicator())
                    : ListView(
                        physics: const BouncingScrollPhysics(),
                        children: [
                          MultiHorizonInsightsPanel(
                            controlledHorizon: _selectedHorizon,
                            showHorizonSelector: false,
                          ),
                          const SizedBox(height: 18),
                          OutlinedButton.icon(
                            icon: const Icon(
                              Icons.refresh_rounded,
                              size: 16,
                              color: Colors.white70,
                            ),
                            label: const Text(
                              'Recalculate Predictive Forecast',
                              style: TextStyle(color: Colors.white70),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.white24),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onPressed: () {
                              unawaited(AudioHapticsService.playTap());
                              unawaited(
                                ref
                                    .read(analyticsProvider.notifier)
                                    .refreshAnalytics(),
                              );
                            },
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
