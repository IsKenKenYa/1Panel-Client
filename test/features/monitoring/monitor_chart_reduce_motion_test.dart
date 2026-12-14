import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/data/models/monitor_models.dart';
import 'package:onepanel_client/features/monitoring/widgets/monitor_chart.dart';

/// reduceMotion 开启时图表提示直达终态：点选采样后 100ms 时提示框已完全显示；
/// 未开启时同一时刻仍处于渐入过程。
void main() {
  Widget chartApp(MonitorDataPoint point, {required bool disableAnimations}) {
    return MaterialApp(
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: disableAnimations,
          ),
          child: Scaffold(
          body: Center(
            child: SizedBox(
              width: 120,
              height: 180,
              child: MonitorChart(
                label: 'CPU',
                data: <MonitorDataPoint>[point],
                unit: '%',
                minY: 42,
                maxY: 42,
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }

  List<FadeTransition> tooltipFades(WidgetTester tester) {
    return tester
        .widgetList<FadeTransition>(
          find.ancestor(
            of: find.text('42.0%'),
            matching: find.byType(FadeTransition),
          ),
        )
        .toList(growable: false);
  }

  final point = MonitorDataPoint(time: DateTime.utc(2026, 11, 21), value: 42);

  testWidgets('reduceMotion 开启时图表提示立即完全显示', (tester) async {
    await tester.pumpWidget(chartApp(point, disableAnimations: true));
    await tester.tap(find.byType(MonitorChart));
    await tester.pump(const Duration(milliseconds: 310));

    expect(find.text('42.0%'), findsOneWidget);
    final fades = tooltipFades(tester);
    expect(fades, isNotEmpty);
    expect(
      fades.every((fade) => fade.opacity.value == 1.0),
      isTrue,
      reason: 'reduceMotion 开启时提示框不经过渐入',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduceMotion 关闭时图表提示从渐入开始', (tester) async {
    await tester.pumpWidget(chartApp(point, disableAnimations: false));
    await tester.tap(find.byType(MonitorChart));
    await tester.pump(const Duration(milliseconds: 310));

    expect(find.text('42.0%'), findsOneWidget);
    final fades = tooltipFades(tester);
    expect(fades, isNotEmpty);
    expect(
      fades.any((fade) => fade.opacity.value < 1.0),
      isTrue,
      reason: '未开启 reduceMotion 时 100ms 处应仍在渐入',
    );

    await tester.pumpAndSettle();
    expect(find.text('42.0%'), findsOneWidget);
    expect(
      tooltipFades(tester).every((fade) => fade.opacity.value == 1.0),
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });
}
