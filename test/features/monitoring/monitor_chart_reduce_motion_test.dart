import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/data/models/monitor_models.dart';
import 'package:onepanel_client/features/monitoring/widgets/monitor_chart.dart';

/// reduceMotion 开启时图表提示直达终态：图表同时注册了双击手势，点选回调
/// 要等 300ms 双击超时后才触发；测试推进 310ms 到达提示框第一帧，开启减弱
/// 动态时相关淡入透明度全部为 1.0，未开启时仍有透明度小于 1.0 的帧。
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
