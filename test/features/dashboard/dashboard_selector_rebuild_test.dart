import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/features/dashboard/dashboard_page.dart';
import 'package:onepanel_client/features/dashboard/dashboard_provider.dart';
import 'package:onepanel_client/features/dashboard/widgets/activity_card.dart';
import 'package:onepanel_client/features/dashboard/widgets/health_overview_grid.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:provider/provider.dart';

/// 字段切片的重建隔离回归用例。
///
/// 仪表盘把 `context.select` 写在页面内的私有分区组件里（`_HealthOverviewSection`
/// 等），测试无法在这些私有组件外面插入 `Builder`，因此用 Flutter 调试模式提供的
/// `debugOnRebuildDirtyWidget` 回调统计目标子组件 Element 的 build 次数：回调命中
/// 一次即代表该子组件真的重建了一次。计数器只存在于测试进程，`lib/` 下没有任何
/// 计数代码。
class _RebuildRecorder {
  _RebuildRecorder() {
    _previousHook = debugOnRebuildDirtyWidget;
    debugOnRebuildDirtyWidget = _record;
  }

  final Map<Element, int> _rebuilds = <Element, int>{};
  RebuildDirtyWidgetCallback? _previousHook;

  /// 从当前帧开始统计 [element] 的重建次数，计数归零。
  void watch(Element element) {
    _rebuilds[element] = 0;
  }

  int rebuildsOf(Element element) {
    final value = _rebuilds[element];
    assert(value != null, '重建计数前必须先 watch 目标 Element');
    return value ?? 0;
  }

  void _record(Element element, bool builtOnce) {
    _previousHook?.call(element, builtOnce);
    final current = _rebuilds[element];
    if (current != null) {
      _rebuilds[element] = current + 1;
    }
  }

  void dispose() {
    debugOnRebuildDirtyWidget = _previousHook;
    _previousHook = null;
  }
}

/// 只暴露测试需要的字段，字段变化由用例显式触发。
class _ControlledDashboardProvider extends DashboardProvider {
  _ControlledDashboardProvider({
    DashboardData data = const DashboardData(),
    List<DashboardActivity> activities = const <DashboardActivity>[],
  })  : _data = data,
        _activities = activities;

  DashboardData _data;
  List<DashboardActivity> _activities;

  @override
  DashboardStatus get status => DashboardStatus.loaded;

  @override
  DashboardData get data => _data;

  @override
  String get errorMessage => '';

  @override
  List<DashboardActivity> get activities => _activities;

  void emitData(DashboardData value) {
    _data = value;
    notifyListeners();
  }

  void emitActivities(List<DashboardActivity> value) {
    _activities = value;
    notifyListeners();
  }

  /// 页面可见性回调会安排轮询与网络请求，用例只观察重建，不接数据流。
  @override
  void setPageVisible(Object page, bool visible) {}

  @override
  Future<void> refresh() async {}
}

class _ActiveServerController extends CurrentServerController {
  static final ApiConfig _server = ApiConfig(
    id: 'server-1',
    name: 'demo-panel',
    url: 'https://demo.example.com',
    apiKey: 'fixture-key',
  );

  @override
  bool get hasServer => true;

  @override
  ApiConfig? get currentServer => _server;

  @override
  String? get currentServerId => _server.id;
}

DashboardData _fixtureData() {
  return DashboardData(
    cpuPercent: 42.5,
    memoryPercent: 68.2,
    diskPercent: 71.4,
    load: 1.25,
    load5: 1.10,
    load15: 0.95,
    memoryUsage: '5.5 GB / 16.0 GB',
    diskUsage: '142.0 GB / 200.0 GB',
    uptime: '3天 5小时',
    uptimeSeconds: 3 * 86400 + 5 * 3600,
    lastUpdated: DateTime(2026, 12, 14, 10, 30),
  );
}

DashboardActivity _activity(String title) {
  return DashboardActivity(
    title: title,
    description: 'fixture',
    time: DateTime(2026, 12, 14, 10, 30),
  );
}

Future<void> _pumpDashboard(
  WidgetTester tester,
  _ControlledDashboardProvider provider,
) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(800, 2400);
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<DashboardProvider>.value(value: provider),
        ChangeNotifierProvider<CurrentServerController>.value(
          value: _ActiveServerController(),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.getLightTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: const DashboardPage(),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('健康总览卡只随 CPU 等指标重建，活动列表变化不重建', (tester) async {
    final provider = _ControlledDashboardProvider(
      data: _fixtureData(),
      activities: [_activity('旧活动')],
    );
    await _pumpDashboard(tester, provider);

    final recorder = _RebuildRecorder();
    addTearDown(recorder.dispose);

    expect(find.byType(HealthOverviewGrid), findsOneWidget);
    final healthGrid = tester.element(find.byType(HealthOverviewGrid));
    recorder.watch(healthGrid);

    // 与健康总览卡无关的字段：活动列表变化。活动卡之外的卡片都不该重建。
    provider.emitActivities([_activity('磁盘扩容')]);
    await tester.pump();

    expect(find.text('磁盘扩容'), findsOneWidget);
    expect(recorder.rebuildsOf(healthGrid), 0);

    // 健康总览卡依赖的字段：CPU 使用率变化。
    recorder.watch(healthGrid);
    provider.emitData(_fixtureData().copyWith(cpuPercent: 88.8));
    await tester.pump();

    expect(
      tester.widget<HealthOverviewGrid>(find.byType(HealthOverviewGrid))
          .data
          .cpuPercent,
      88.8,
    );
    expect(recorder.rebuildsOf(healthGrid), greaterThan(0));

    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  testWidgets('活动卡只随活动列表重建，CPU 等指标变化不重建', (tester) async {
    final provider = _ControlledDashboardProvider(
      data: _fixtureData(),
      activities: [_activity('旧活动')],
    );
    await _pumpDashboard(tester, provider);

    final recorder = _RebuildRecorder();
    addTearDown(recorder.dispose);

    expect(find.byType(ActivityCard), findsOneWidget);
    final activityCard = tester.element(find.byType(ActivityCard));
    recorder.watch(activityCard);

    // 与活动卡无关的字段：CPU 使用率变化。
    provider.emitData(_fixtureData().copyWith(cpuPercent: 88.8));
    await tester.pump();

    expect(recorder.rebuildsOf(activityCard), 0);

    // 活动卡依赖的字段：活动列表变化。
    recorder.watch(activityCard);
    provider.emitActivities([_activity('磁盘扩容')]);
    await tester.pump();

    expect(find.text('磁盘扩容'), findsOneWidget);
    expect(recorder.rebuildsOf(activityCard), greaterThan(0));

    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });
}
