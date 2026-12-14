import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/data/models/monitoring_models.dart';
import 'package:onepanel_client/shared/widgets/metric_card.dart';

void main() {
  testWidgets('MetricCard 的指标走势曲线由 RepaintBoundary 隔离重绘', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MetricCard(
            title: 'CPU',
            metrics: const SystemMetrics(
              unit: '%',
              current: 32.5,
              min: 12.0,
              avg: 26.4,
              max: 41.8,
              dataPoints: <MetricDataPoint>[
                MetricDataPoint(timestamp: 't1', value: 12),
                MetricDataPoint(timestamp: 't2', value: 32.5),
                MetricDataPoint(timestamp: 't3', value: 41.8),
              ],
            ),
            currentLabel: '当前',
            minLabel: '最小',
            avgLabel: '平均',
            maxLabel: '最大',
          ),
        ),
      ),
    );

    expect(find.byType(MetricCard), findsOneWidget);
    final chartPaint = find.byWidgetPredicate(
      (widget) =>
          widget is CustomPaint && widget.painter is MetricSparklinePainter,
    );
    expect(chartPaint, findsOneWidget);
    Widget? nearestAncestor;
    tester.element(chartPaint).visitAncestorElements((ancestor) {
      nearestAncestor = ancestor.widget;
      return false;
    });
    expect(nearestAncestor, isA<RepaintBoundary>());
    expect(tester.takeException(), isNull);
  });
}
