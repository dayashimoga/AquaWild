import 'package:aquawild/src/data/repositories/local_hydration_repository.dart';
import 'package:aquawild/src/domain/models/beverage_type.dart';
import 'package:aquawild/src/domain/models/hydration_entry.dart';
import 'package:aquawild/src/presentation/controllers/hydration_controller.dart';
import 'package:aquawild/src/presentation/widgets/analytics/predictive_analytics_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Subphase 6.1.2: Multi-Horizon Interactive Analytics Charts', () {
    testWidgets(
      'PredictiveAnalyticsSheet switches Daily, Weekly, Monthly heatmap, and Yearly views with tap tooltips & 200% scale safety',
      (tester) async {
        tester.view.physicalSize = const Size(320, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final repo = LocalHydrationRepository();
        final now = DateTime.now();
        await repo.saveEntry(
          HydrationEntry.create(
            id: 'a-1',
            beverage: BeverageType.pureWater,
            volumeMl: 500.0,
            timestamp: DateTime(now.year, now.month, now.day, 10, 0),
          ),
        );
        await repo.saveEntry(
          HydrationEntry.create(
            id: 'a-2',
            beverage: BeverageType.espresso,
            volumeMl: 60.0,
            timestamp: DateTime(now.year, now.month, now.day, 14, 0),
          ),
        );

        final container = ProviderContainer(
          overrides: [hydrationRepositoryProvider.overrideWithValue(repo)],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              home: Builder(
                builder: (context) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: const TextScaler.linear(2.0),
                  ),
                  child: const Scaffold(
                    body: PredictiveAnalyticsSheet(),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Weekly consistency rings default view
        expect(find.text('7-Day Rolling Intake History'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Switch to Daily Circadian Curve & inspect 10h
        await tester.tap(find.text('Daily'));
        await tester.pumpAndSettle();
        expect(find.text('Daily Circadian Curve (24h Rhythm)'), findsOneWidget);
        await tester.drag(find.byType(ListView).first, const Offset(0, -120));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('10h'));
        await tester.tap(find.text('10h'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Hour 10:00:'), findsOneWidget);

        // Switch to Monthly Heatmap & inspect day cell (pinned tabs always accessible!)
        await tester.tap(find.text('Monthly'));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView).first, const Offset(0, 150));
        await tester.pumpAndSettle();
        expect(find.textContaining('Monthly Heatmap'), findsOneWidget);
        expect(find.textContaining('Monthly Beverage Mix & Caffeine'), findsOneWidget);
        await tester.tap(find.text('${now.day}'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Day ${now.day}'), findsOneWidget);

        // Switch to Yearly Milestones & Streak Graph
        await tester.tap(find.text('Yearly'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Yearly Milestones & Streak Graph'), findsOneWidget);
        expect(find.text('Best Streak'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
