import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/audio_haptics_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/models/beverage_type.dart';
import '../../../domain/models/history_rollup_models.dart';
import '../../../domain/models/predictive_analytics.dart';
import '../../controllers/analytics_controller.dart';
import '../../controllers/hydration_controller.dart';

/// Embeddable interactive Daily / Weekly / Monthly / Yearly analytics panel
/// backed by authentic persisted multi-year rollups and full WCAG 2.2 semantics.
class MultiHorizonInsightsPanel extends ConsumerStatefulWidget {
  final AnalyticsTimeHorizon initialHorizon;
  final AnalyticsTimeHorizon? controlledHorizon;
  final ValueChanged<AnalyticsTimeHorizon>? onHorizonChanged;
  final VoidCallback? onOpenFullSheet;
  final bool showHorizonSelector;

  const MultiHorizonInsightsPanel({
    super.key,
    this.initialHorizon = AnalyticsTimeHorizon.weekly,
    this.controlledHorizon,
    this.onHorizonChanged,
    this.onOpenFullSheet,
    this.showHorizonSelector = true,
  });

  static String horizonLabel(AnalyticsTimeHorizon h) {
    switch (h) {
      case AnalyticsTimeHorizon.daily:
        return 'Daily';
      case AnalyticsTimeHorizon.weekly:
        return 'Weekly';
      case AnalyticsTimeHorizon.monthly:
        return 'Monthly';
      case AnalyticsTimeHorizon.yearly:
        return 'Yearly';
    }
  }

  @override
  ConsumerState<MultiHorizonInsightsPanel> createState() =>
      _MultiHorizonInsightsPanelState();
}

class _MultiHorizonInsightsPanelState
    extends ConsumerState<MultiHorizonInsightsPanel> {
  late AnalyticsTimeHorizon _internalHorizon;
  int? _inspectedHour;
  int? _inspectedDay;
  int? _inspectedMonthIndex;

  AnalyticsTimeHorizon get _activeHorizon =>
      widget.controlledHorizon ?? _internalHorizon;

  @override
  void initState() {
    super.initState();
    _internalHorizon = widget.initialHorizon;
  }

  @override
  Widget build(BuildContext context) {
    final analyticsState = ref.watch(analyticsProvider);
    final hydration = ref.watch(hydrationProvider);
    final report = analyticsState.report;

    if (report == null) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showHorizonSelector) ...[
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ...AnalyticsTimeHorizon.values.map((h) {
                final selected = h == _activeHorizon;
                return ChoiceChip(
                  label: Text(MultiHorizonInsightsPanel.horizonLabel(h)),
                  selected: selected,
                  selectedColor: AppColors.cyanPrimary,
                  backgroundColor: const Color(0xFF14243B),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: selected ? AppColors.surfaceAbyssal : Colors.white70,
                  ),
                  onSelected: (_) {
                    unawaited(AudioHapticsService.playTap());
                    setState(() => _internalHorizon = h);
                    widget.onHorizonChanged?.call(h);
                  },
                );
              }),
              if (widget.onOpenFullSheet != null)
                IconButton(
                  tooltip: 'Expand Full Analytics',
                  onPressed: widget.onOpenFullSheet,
                  icon: const Icon(
                    Icons.open_in_full_rounded,
                    size: 18,
                    color: AppColors.cyanPrimary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],

        // 2. Selected Horizon Visualization (Primary Above-the-Fold Focus)
        if (_activeHorizon == AnalyticsTimeHorizon.daily)
          _buildDailyCircadianView(report),
        if (_activeHorizon == AnalyticsTimeHorizon.weekly)
          _buildWeeklyConsistencyView(report),
        if (_activeHorizon == AnalyticsTimeHorizon.monthly)
          _buildMonthlyHeatmapAndCaffeineView(
            analyticsState.currentMonthRollup,
            hydration.goal.effectiveGoalMl.toDouble(),
          ),
        if (_activeHorizon == AnalyticsTimeHorizon.yearly)
          _buildYearlyMilestonesView(analyticsState.currentYearOverview),
        const SizedBox(height: 14),

        // 3. Predictive Risk Summary Card
        Semantics(
          container: true,
          label:
              'Dehydration risk ${report.riskLabel}, ${(report.dehydrationRiskScore * 100).round()} percent. Projected end of day intake ${report.predictedEodIntakeMl.round()} milliliters.',
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Color(report.riskBadgeColorHex).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Color(report.riskBadgeColorHex).withValues(alpha: 0.42),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      report.riskLabel,
                      style: TextStyle(
                        color: Color(report.riskBadgeColorHex),
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      'Risk: ${(report.dehydrationRiskScore * 100).toStringAsFixed(0)}%',
                      style: TextStyle(
                        color: Color(report.riskBadgeColorHex),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  report.predictiveInsight,
                  style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                ),
                const SizedBox(height: 8),
                Text(
                  'Projected EOD: ${report.predictedEodIntakeMl.toStringAsFixed(0)} ml • 7d Active Avg: ${report.weeklyAverageMl.toStringAsFixed(0)} ml',
                  style: const TextStyle(color: Colors.white60, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDailyCircadianView(PredictiveAnalyticsReport report) {
    final maxBucket = report.todayHourlyDistribution.fold<double>(
      250.0,
      (m, b) => math.max(m, b.volumeMl),
    );
    final inspected = _inspectedHour != null
        ? report.todayHourlyDistribution[_inspectedHour!.clamp(0, 23)]
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Daily Circadian Curve (24h Rhythm)',
          style: TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          container: true,
          label:
              'Daily 24-hour circadian hydration curve chart. Select an hourly bar below to inspect intake.',
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF14243B),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 100,
                  child: CustomPaint(
                    painter: _CircadianCurvePainter(
                      buckets: report.todayHourlyDistribution,
                      maxMl: maxBucket,
                      selectedHour: _inspectedHour,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: report.todayHourlyDistribution.map((b) {
                      final active = b.volumeMl > 0;
                      final selected = _inspectedHour == b.hour;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Semantics(
                          button: true,
                          label:
                              'Hour ${b.label}: ${b.volumeMl.round()} milliliters',
                          child: InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () {
                              unawaited(AudioHapticsService.playTap());
                              setState(() => _inspectedHour = b.hour);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.cyanPrimary
                                    : (active
                                        ? const Color(0xFFFFB703)
                                            .withValues(alpha: 0.22)
                                        : Colors.white10),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${b.hour}h',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: selected
                                      ? Colors.black
                                      : (active
                                          ? const Color(0xFFFFB703)
                                          : Colors.white54),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                if (inspected != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Hour ${inspected.label}: ${inspected.volumeMl.toStringAsFixed(0)} ml net hydration logged',
                    style: const TextStyle(
                      color: AppColors.cyanPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWeeklyConsistencyView(PredictiveAnalyticsReport report) {
    final completedDays = report.last7Days.where((d) => d.goalAchieved).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            const Text(
              '7-Day Rolling Intake History',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '$completedDays / ${report.last7Days.length} goals hit',
              style: const TextStyle(
                color: AppColors.cyanPrimary,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Consistency Rings Row (Wrap for 320px + 200% scaling)
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF14243B),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            children: [
              Wrap(
                alignment: WrapAlignment.spaceAround,
                spacing: 10,
                runSpacing: 10,
                children: report.last7Days.map((summary) {
                  final pct = summary.progressFraction.clamp(0.0, 1.0);
                  return Semantics(
                    container: true,
                    label:
                        '${summary.weekdayShort}: ${summary.netHydrationMl.round()} of ${summary.targetGoalMl.round()} milliliters, ${summary.goalAchieved ? 'goal achieved' : 'in progress'}',
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 36,
                          height: 36,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CircularProgressIndicator(
                                value: pct,
                                strokeWidth: 3.5,
                                backgroundColor: Colors.white12,
                                color: summary.goalAchieved
                                    ? const Color(0xFF00E676)
                                    : AppColors.cyanPrimary,
                              ),
                              Text(
                                '${(pct * 100).round()}%',
                                style: const TextStyle(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          summary.weekdayShort,
                          style: TextStyle(
                            color: summary.goalAchieved
                                ? const Color(0xFF00E676)
                                : Colors.white70,
                            fontSize: 11,
                            fontWeight: summary.goalAchieved
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: report.last7Days.map((summary) {
                  final barHeight = (summary.progressFraction * 52).clamp(6.0, 62.0);
                  return Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${summary.netHydrationMl.toStringAsFixed(0)}m',
                            maxLines: 1,
                            style: const TextStyle(color: Colors.white54, fontSize: 8.5),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          width: 18,
                          height: barHeight,
                          decoration: BoxDecoration(
                            color: summary.goalAchieved
                                ? const Color(0xFF00E5FF)
                                : const Color(0xFF00B4D8).withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMonthlyHeatmapAndCaffeineView(
    MonthlyRollupRecord? rollup,
    double fallbackGoalMl,
  ) {
    final record = rollup ?? MonthlyRollupRecord(yearMonth: _currentYearMonth());
    final parts = record.yearMonth.split('-');
    final year = int.tryParse(parts.first) ?? DateTime.now().year;
    final month = int.tryParse(parts.last) ?? DateTime.now().month;
    final daysInMonth = DateTime(year, month + 1, 0).day;

    // Estimate monthly caffeine exposure from logged beverages
    double totalCaffeineMg = 0.0;
    for (final entry in record.beverageTotalsMl.entries) {
      final bev = BeverageType.findById(entry.key);
      totalCaffeineMg += (entry.value / 100.0) * bev.caffeineMgPer100ml;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 8,
          children: [
            Text(
              'Monthly Heatmap (${record.yearMonth})',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '${record.daysGoalAchieved} goal days • ${record.averageDailyNetMl.round()} ml avg',
              style: const TextStyle(
                color: AppColors.cyanPrimary,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF14243B),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: List.generate(daysInMonth, (index) {
                  final day = index + 1;
                  final netMl = record.dailyNetMlByDay[day] ?? 0.0;
                  final target = record.dailyTargetMlByDay[day] ?? fallbackGoalMl;
                  final ratio = target > 0 ? (netMl / target).clamp(0.0, 1.2) : 0.0;
                  final isInspected = _inspectedDay == day;

                  final Color cellColor;
                  if (ratio <= 0.01) {
                    cellColor = Colors.white10;
                  } else if (ratio < 0.5) {
                    cellColor = AppColors.cyanDeep.withValues(alpha: 0.55);
                  } else if (ratio < 0.99) {
                    cellColor = AppColors.cyanPrimary.withValues(alpha: 0.65);
                  } else {
                    cellColor = const Color(0xFF00E676);
                  }

                  return Semantics(
                    button: true,
                    label:
                        'Day $day of ${record.yearMonth}: ${netMl.round()} of ${target.round()} milliliters',
                    child: InkWell(
                      onTap: () {
                        unawaited(AudioHapticsService.playTap());
                        setState(() => _inspectedDay = day);
                      },
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: cellColor,
                          borderRadius: BorderRadius.circular(6),
                          border: isInspected
                              ? Border.all(color: Colors.white, width: 1.8)
                              : null,
                        ),
                        child: Text(
                          '$day',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: ratio >= 0.8 ? Colors.black : Colors.white70,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              if (_inspectedDay != null) ...[
                const SizedBox(height: 10),
                Text(
                  'Day $_inspectedDay (${record.yearMonth}): ${(record.dailyNetMlByDay[_inspectedDay!] ?? 0).round()} / ${(record.dailyTargetMlByDay[_inspectedDay!] ?? fallbackGoalMl).round()} ml net',
                  style: const TextStyle(
                    color: AppColors.cyanPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                'Monthly Beverage Mix & Caffeine (${totalCaffeineMg.round()} mg est.)',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 6),
              if (record.beverageTotalsMl.isEmpty)
                const Text(
                  'No logged beverages in this month yet.',
                  style: TextStyle(color: Colors.white54, fontSize: 11.5),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: record.beverageTotalsMl.entries.map((e) {
                    final bev = BeverageType.findById(e.key);
                    return Chip(
                      avatar: Text(bev.iconEmoji),
                      backgroundColor: bev.primaryColor.withValues(alpha: 0.18),
                      side: BorderSide(
                        color: bev.primaryColor.withValues(alpha: 0.45),
                      ),
                      label: Text(
                        '${bev.name.split(' ').first}: ${e.value.round()}ml',
                        style: const TextStyle(color: Colors.white, fontSize: 11),
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildYearlyMilestonesView(YearlyHydrationOverview? overview) {
    final yr = overview ??
        YearlyHydrationOverview(year: DateTime.now().year, months: const []);
    final double liters = yr.totalYearNetMl / 1000.0;
    final topBev = yr.topBeverageId != null
        ? BeverageType.findById(yr.topBeverageId!).name.split(' ').first
        : 'None yet';

    const monthNames = [
      'J', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D',
    ];
    final maxMonthMl = yr.months.fold<double>(
      1000.0,
      (m, r) => math.max(m, r.totalMonthNetMl),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Yearly Milestones & Streak Graph (${yr.year})',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _MetricPill(label: 'Year Intake', value: '${liters.toStringAsFixed(1)} L'),
            _MetricPill(label: 'Goals Hit', value: '${yr.totalGoalDaysAchieved} days'),
            _MetricPill(label: 'Best Streak', value: '${yr.bestStreakDays} days'),
            _MetricPill(label: 'Top Drink', value: topBev),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF14243B),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(12, (idx) {
                  final MonthlyRollupRecord? mRec =
                      idx < yr.months.length ? yr.months[idx] : null;
                  final double val = mRec?.totalMonthNetMl ?? 0.0;
                  final double h = ((val / maxMonthMl) * 58.0).clamp(6.0, 60.0);
                  final bool selected = _inspectedMonthIndex == idx;

                  return Expanded(
                    child: Semantics(
                      button: true,
                      label:
                          'Month ${idx + 1} of ${yr.year}: ${(val / 1000.0).toStringAsFixed(1)} liters, ${mRec?.daysGoalAchieved ?? 0} goal days',
                      child: InkWell(
                        onTap: () {
                          unawaited(AudioHapticsService.playTap());
                          setState(() => _inspectedMonthIndex = idx);
                        },
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Container(
                              width: 10,
                              height: h,
                              decoration: BoxDecoration(
                                color: selected
                                    ? Colors.white
                                    : (val > 0
                                        ? AppColors.cyanPrimary
                                        : Colors.white12),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(height: 6),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                monthNames[idx],
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: selected
                                      ? AppColors.cyanPrimary
                                      : Colors.white60,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
              if (_inspectedMonthIndex != null &&
                  _inspectedMonthIndex! < yr.months.length) ...[
                const SizedBox(height: 10),
                Text(
                  '${yr.months[_inspectedMonthIndex!].yearMonth}: ${(yr.months[_inspectedMonthIndex!].totalMonthNetMl / 1000.0).toStringAsFixed(1)} L • ${yr.months[_inspectedMonthIndex!].daysGoalAchieved} goal days achieved',
                  style: const TextStyle(
                    color: AppColors.cyanPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  static String _currentYearMonth() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}';
  }
}

class _MetricPill extends StatelessWidget {
  final String label;
  final String value;

  const _MetricPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF14243B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(color: Colors.white60, fontSize: 10)),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _CircadianCurvePainter extends CustomPainter {
  final List<HourlyIntakeBucket> buckets;
  final double maxMl;
  final int? selectedHour;

  _CircadianCurvePainter({
    required this.buckets,
    required this.maxMl,
    this.selectedHour,
  });

  final Paint _linePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.4
    ..strokeCap = StrokeCap.round
    ..color = AppColors.cyanPrimary;

  final Paint _areaPaint = Paint()..style = PaintingStyle.fill;
  final Paint _dotPaint = Paint()..style = PaintingStyle.fill;

  @override
  void paint(Canvas canvas, Size size) {
    if (buckets.isEmpty) return;

    final double safeMax = maxMl <= 0 ? 1.0 : maxMl;
    final double stepX =
        buckets.length > 1 ? size.width / (buckets.length - 1) : size.width;
    final double baseY = size.height - 8.0;
    final double usableH = math.max(12.0, size.height - 18.0);

    final List<Offset> pts = [];
    for (int i = 0; i < buckets.length; i++) {
      final double x = i * stepX;
      final double norm = (buckets[i].volumeMl / safeMax).clamp(0.0, 1.0);
      final double y = baseY - (norm * usableH);
      pts.add(Offset(x, y));
    }

    final Path curve = Path()..moveTo(pts.first.dx, pts.first.dy);
    final Path area = Path()
      ..moveTo(pts.first.dx, baseY)
      ..lineTo(pts.first.dx, pts.first.dy);

    for (int i = 1; i < pts.length; i++) {
      final prev = pts[i - 1];
      final curr = pts[i];
      final midX = (prev.dx + curr.dx) / 2.0;
      final midY = (prev.dy + curr.dy) / 2.0;
      curve.quadraticBezierTo(prev.dx, prev.dy, midX, midY);
      area.quadraticBezierTo(prev.dx, prev.dy, midX, midY);
    }
    curve.lineTo(pts.last.dx, pts.last.dy);
    area
      ..lineTo(pts.last.dx, pts.last.dy)
      ..lineTo(pts.last.dx, baseY)
      ..close();

    _areaPaint.color = AppColors.cyanPrimary.withValues(alpha: 0.16);
    canvas.drawPath(area, _areaPaint);
    canvas.drawPath(curve, _linePaint);

    for (int i = 0; i < pts.length; i++) {
      final bool isSelected = selectedHour == buckets[i].hour;
      if (buckets[i].volumeMl > 0 || isSelected) {
        _dotPaint.color =
            isSelected ? Colors.white : const Color(0xFFFFB703);
        canvas.drawCircle(pts[i], isSelected ? 4.5 : 3.0, _dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CircadianCurvePainter oldDelegate) {
    return oldDelegate.maxMl != maxMl ||
        oldDelegate.selectedHour != selectedHour ||
        oldDelegate.buckets != buckets;
  }
}
