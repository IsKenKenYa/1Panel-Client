import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/services/monitoring/monitoring_service.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/data/models/monitor_models.dart';
import 'package:onepanel_client/data/models/monitoring_runtime_models.dart';
import 'package:onepanel_client/features/monitoring/data/datasources/monitor_local_datasource.dart';
import 'package:onepanel_client/features/monitoring/monitoring_page.dart';
import 'package:onepanel_client/features/monitoring/monitoring_provider.dart';
import 'package:onepanel_client/features/monitoring/widgets/monitor_chart.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:provider/provider.dart';

/// 字段切片的重建隔离回归用例。
///
/// 监控页把 `context.select` 写在页面内的私有图表卡片里（`_HistoryCard` 等），测试
/// 无法在这些私有组件外面插入 `Builder`，因此用 Flutter 调试模式提供的
/// `debugOnRebuildDirtyWidget` 回调统计目标图表 Element 的 build 次数：回调命中一次
/// 即代表该图表容器真的重建了一次。计数器只存在于测试进程，`lib/` 下没有任何计数
/// 代码。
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
///
/// `setPageVisible` 等入口是 `MonitoringProvider` 的 extension 方法，子类无法改写，
/// 因此仍然给它注入不触达真实主机的服务与数据源替身；页面只读 [data]，内部加载写入
/// 的私有字段不影响用例控制的快照。
class _ControlledMonitoringProvider extends MonitoringProvider {
  _ControlledMonitoringProvider(this._data)
      : super(
          service: _FixtureMonitoringService(),
          dataSource: _FakeMonitorLocalDataSource(),
        );

  MonitoringData _data;

  @override
  MonitoringData get data => _data;

  void emit(MonitoringData value) {
    _data = value;
    notifyListeners();
  }
}

class _FixtureMonitoringService extends MonitoringService {
  @override
  Future<MonitorDataPackage> getMonitorData({
    CancelToken? cancelToken,
    Duration duration = const Duration(hours: 1),
    String? io,
    String? network,
    DateTime? startTime,
    DateTime? endTime,
  }) async {
    return _fixturePackage();
  }

  @override
  Future<List<MonitorGpuInfo>> getGPUInfo() async {
    return const [];
  }

  @override
  Future<MonitorSetting?> getSetting() async {
    return const MonitorSetting(
      enabled: true,
      retention: 30,
      defaultIO: 'sda',
      defaultNetwork: 'eth0',
    );
  }

  @override
  Future<List<String>> getIOOptions() async {
    return const ['all', 'sda'];
  }

  @override
  Future<List<String>> getNetworkOptions() async {
    return const ['all', 'eth0'];
  }
}

class _FakeMonitorLocalDataSource extends MonitorLocalDataSource {
  @override
  Future<void> init() async {}

  @override
  Future<List<MonitorDataPoint>> getPoints(
    String metric,
    DateTime start,
    DateTime end,
  ) async {
    return const [];
  }

  @override
  Future<void> savePoints(String metric, List<MonitorDataPoint> points) async {}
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

MonitorTimeSeries _series(String name, List<double> values) {
  final now = DateTime(2026, 12, 14, 10, 30);
  return MonitorTimeSeries.fromPoints(name, [
    for (var i = 0; i < values.length; i++)
      MonitorDataPoint(
        time: now.subtract(Duration(minutes: values.length - i)),
        value: values[i],
      ),
  ]);
}

MonitorDataPackage _fixturePackage() {
  return MonitorDataPackage(
    current: const MonitorMetricsSnapshot(
      cpuPercent: 42.5,
      memoryPercent: 68.2,
      diskPercent: 71.4,
      load1: 1.25,
    ),
    timeSeries: {
      'cpu': _series('cpu', [12.0, 24.5, 31.2, 42.5]),
      'memory': _series('memory', [60.0, 62.5, 65.0, 68.2]),
      'load': _series('load', [0.4, 0.8, 1.0, 1.25]),
      'io': _series('disk', [120.0, 140.5, 160.0, 180.2]),
      'network': _series('networkIn', [2048.0, 4096.0, 3072.0, 8192.0]),
    },
  );
}

MonitoringData _fixtureData() {
  return MonitoringData(
    currentMetrics: const MonitorMetricsSnapshot(
      cpuPercent: 42.5,
      memoryPercent: 68.2,
      diskPercent: 71.4,
      load1: 1.25,
    ),
    cpuTimeSeries: _series('cpu', [12.0, 24.5, 31.2, 42.5]),
    memoryTimeSeries: _series('memory', [60.0, 62.5, 65.0, 68.2]),
    loadTimeSeries: _series('load', [0.4, 0.8, 1.0, 1.25]),
    ioTimeSeries: _series('disk', [120.0, 140.5, 160.0, 180.2]),
    networkTimeSeries: _series('networkIn', [2048.0, 4096.0, 3072.0, 8192.0]),
    gpuInfo: const [],
    settings: const MonitorSetting(
      enabled: true,
      retention: 30,
      defaultIO: 'sda',
      defaultNetwork: 'eth0',
    ),
    ioOptions: const ['all', 'sda'],
    networkOptions: const ['all', 'eth0'],
    selectedIO: 'sda',
    selectedNetwork: 'eth0',
    lastUpdated: DateTime(2026, 12, 14, 10, 30),
  );
}

/// 按折线图的可访问名称定位图表容器。
Finder _chartWithLabel(String label) {
  return find.byWidgetPredicate(
    (widget) => widget is MonitorChart && widget.label == label,
  );
}

Future<void> _pumpMonitoring(
  WidgetTester tester,
  _ControlledMonitoringProvider provider,
) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 3200);
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<MonitoringProvider>.value(value: provider),
        ChangeNotifierProvider<CurrentServerController>.value(
          value: _ActiveServerController(),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.getLightTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: const MonitoringPage(),
      ),
    ),
  );
  // 首帧后的可见性回调会串起连接状态检查与内部加载，逐帧推进让这些 future 依次完成。
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel channel =
      MethodChannel('dev.fluttercommunity.plus/connectivity');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
      if (methodCall.method == 'check') {
        return ['wifi'];
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  testWidgets('CPU 图表只随 CPU 序列重建，网络序列变化不重建', (tester) async {
    var current = _fixtureData();
    final provider = _ControlledMonitoringProvider(current);
    await _pumpMonitoring(tester, provider);

    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    final cpuFinder = _chartWithLabel(l10n.serverCpuLabel);
    final networkFinder = _chartWithLabel(l10n.monitorNetworkLabel);
    expect(cpuFinder, findsOneWidget);
    expect(networkFinder, findsOneWidget);

    final recorder = _RebuildRecorder();
    addTearDown(recorder.dispose);

    final cpuChart = tester.element(cpuFinder);
    final networkChart = tester.element(networkFinder);

    // 与 CPU 图表无关的字段：网络序列变化。
    recorder.watch(cpuChart);
    recorder.watch(networkChart);
    final nextNetwork = _series('networkIn', [1024.0, 2048.0, 512.0, 256.0]);
    current = current.copyWith(networkTimeSeries: nextNetwork);
    provider.emit(current);
    await tester.pump();

    expect(
      tester.widget<MonitorChart>(networkFinder).data,
      same(nextNetwork.data),
    );
    expect(recorder.rebuildsOf(networkChart), greaterThan(0));
    expect(recorder.rebuildsOf(cpuChart), 0);

    // CPU 图表依赖的字段：CPU 序列变化。
    recorder.watch(cpuChart);
    recorder.watch(networkChart);
    final nextCpu = _series('cpu', [80.0, 90.0, 95.5, 99.0]);
    current = current.copyWith(cpuTimeSeries: nextCpu);
    provider.emit(current);
    await tester.pump();

    expect(tester.widget<MonitorChart>(cpuFinder).data, same(nextCpu.data));
    expect(recorder.rebuildsOf(cpuChart), greaterThan(0));
    expect(recorder.rebuildsOf(networkChart), 0);

    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  testWidgets('网络图表只随网络序列重建，CPU 序列变化不重建', (tester) async {
    var current = _fixtureData();
    final provider = _ControlledMonitoringProvider(current);
    await _pumpMonitoring(tester, provider);

    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    final cpuFinder = _chartWithLabel(l10n.serverCpuLabel);
    final networkFinder = _chartWithLabel(l10n.monitorNetworkLabel);
    expect(cpuFinder, findsOneWidget);
    expect(networkFinder, findsOneWidget);

    final recorder = _RebuildRecorder();
    addTearDown(recorder.dispose);

    final cpuChart = tester.element(cpuFinder);
    final networkChart = tester.element(networkFinder);

    // 与网络图表无关的字段：CPU 序列变化。
    recorder.watch(cpuChart);
    recorder.watch(networkChart);
    final nextCpu = _series('cpu', [80.0, 90.0, 95.5, 99.0]);
    current = current.copyWith(cpuTimeSeries: nextCpu);
    provider.emit(current);
    await tester.pump();

    expect(tester.widget<MonitorChart>(cpuFinder).data, same(nextCpu.data));
    expect(recorder.rebuildsOf(cpuChart), greaterThan(0));
    expect(recorder.rebuildsOf(networkChart), 0);

    // 网络图表依赖的字段：网络序列变化。
    recorder.watch(cpuChart);
    recorder.watch(networkChart);
    final nextNetwork = _series('networkIn', [1024.0, 2048.0, 512.0, 256.0]);
    current = current.copyWith(networkTimeSeries: nextNetwork);
    provider.emit(current);
    await tester.pump();

    expect(
      tester.widget<MonitorChart>(networkFinder).data,
      same(nextNetwork.data),
    );
    expect(recorder.rebuildsOf(networkChart), greaterThan(0));
    expect(recorder.rebuildsOf(cpuChart), 0);

    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });
}
