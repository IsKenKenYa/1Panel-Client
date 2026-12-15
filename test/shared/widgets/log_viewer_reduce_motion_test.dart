import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/widgets/log_viewer/log_viewer.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// reduceMotion 开启时新日志到达直接跳到底部；未开启时先走滚动动画，
/// 等动画结束再到达底部。
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  String logs(int count) => List<String>.generate(
        count,
        (index) =>
            '2026-12-15 10:${(index ~/ 60).toString().padLeft(2, '0')}:'
            '${(index % 60).toString().padLeft(2, '0')} INFO line $index',
      ).join('\n');

  Future<ScrollableState> pumpViewer(
    WidgetTester tester, {
    required bool disableAnimations,
  }) async {
    final controller = LogViewerController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.getLightTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(800, 600),
            disableAnimations: disableAnimations,
          ),
          child: Scaffold(
            body: LogViewer(controller: controller, onRefresh: () {}),
          ),
        ),
      ),
    );
    await tester.pump();
    // 日志解析经 compute() 放到后台 isolate，测试需要真实异步环境完成解析。
    await tester.runAsync(() async {
      await controller.setLogs(logs(120));
    });
    await tester.pump();
    await tester.pump();
    return tester
        .stateList<ScrollableState>(find.byType(Scrollable))
        .firstWhere((state) => state.axisDirection == AxisDirection.down);
  }

  testWidgets('reduceMotion 开启时新日志到达直接跳到底部', (tester) async {
    final scrollable = await pumpViewer(tester, disableAnimations: true);

    expect(scrollable.position.maxScrollExtent, greaterThan(0));
    expect(
      scrollable.position.pixels,
      closeTo(scrollable.position.maxScrollExtent, 0.5),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduceMotion 关闭时新日志到达先走滚动动画', (tester) async {
    final scrollable = await pumpViewer(tester, disableAnimations: false);

    expect(scrollable.position.maxScrollExtent, greaterThan(0));
    expect(
      scrollable.position.pixels,
      lessThan(scrollable.position.maxScrollExtent),
    );
    await tester.pumpAndSettle();
    expect(
      scrollable.position.pixels,
      closeTo(scrollable.position.maxScrollExtent, 0.5),
    );
    expect(tester.takeException(), isNull);
  });
}
