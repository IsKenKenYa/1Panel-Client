import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/data/models/monitor_models.dart';
import 'package:onepanel_client/data/models/monitoring_runtime_models.dart';
import 'package:onepanel_client/features/monitoring/data/datasources/monitor_local_datasource.dart';
import 'package:onepanel_client/features/monitoring/monitoring_page.dart';
import 'package:onepanel_client/features/monitoring/monitoring_provider.dart';
import 'package:onepanel_client/core/services/monitoring/monitoring_service.dart';
import 'package:onepanel_client/features/monitoring/widgets/monitor_chart.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/shared/widgets/metric_card.dart';
import 'package:provider/provider.dart';

import '../../support/a11y/page_a11y_probe.dart';

/// 为监控页提供固定数据的服务替身。
///
/// 监控数据来自 1Panel 接口，widget 用例需要确定的快照才能渲染「有数据」状态，
/// 这里给出与真实返回结构一致的时间序列，并挡掉 GPU 这类会触达真实主机的调用。
class _FixtureMonitoringService extends MonitoringService {
  _FixtureMonitoringService(this.package);

  final MonitorDataPackage package;

  @override
  Future<MonitorDataPackage> getMonitorData({
    CancelToken? cancelToken,
    Duration duration = const Duration(hours: 1),
    String? io,
    String? network,
    DateTime? startTime,
    DateTime? endTime,
  }) async {
    return package;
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

/// 请求一直未返回的服务替身，用于渲染「加载中」状态。
class _PendingMonitoringService extends MonitoringService {
  final Completer<MonitorDataPackage> _pending =
      Completer<MonitorDataPackage>();

  @override
  Future<MonitorDataPackage> getMonitorData({
    CancelToken? cancelToken,
    Duration duration = const Duration(hours: 1),
    String? io,
    String? network,
    DateTime? startTime,
    DateTime? endTime,
  }) {
    return _pending.future;
  }

  @override
  Future<List<MonitorGpuInfo>> getGPUInfo() {
    return _pending.future.then((data) => const <MonitorGpuInfo>[]);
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

/// 不读写本地缓存的数据源替身，避免 widget 用例依赖 Hive 初始化。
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

/// 已选中服务器的控制器替身，让页面渲染真实监控内容而不是「请选择服务器」。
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

MonitorDataPackage _fixturePackage() {
  final now = DateTime.now();
  List<MonitorDataPoint> series(List<double> values) {
    return [
      for (var i = 0; i < values.length; i++)
        MonitorDataPoint(
          time: now.subtract(Duration(minutes: values.length - i)),
          value: values[i],
        ),
    ];
  }

  return MonitorDataPackage(
    current: const MonitorMetricsSnapshot(
      cpuPercent: 42.5,
      memoryPercent: 68.2,
      diskPercent: 71.4,
      load1: 1.25,
    ),
    timeSeries: {
      'cpu': MonitorTimeSeries.fromPoints(
        'cpu',
        series([12.0, 24.5, 31.2, 42.5]),
      ),
      'memory': MonitorTimeSeries.fromPoints(
        'memory',
        series([60.0, 62.5, 65.0, 68.2]),
      ),
      'load': MonitorTimeSeries.fromPoints(
        'load',
        series([0.4, 0.8, 1.0, 1.25]),
      ),
      'io': MonitorTimeSeries.fromPoints(
        'disk',
        series([120.0, 140.5, 160.0, 180.2]),
      ),
      'network': MonitorTimeSeries.fromPoints(
        'networkIn',
        series([2048.0, 4096.0, 3072.0, 8192.0]),
      ),
    },
  );
}

/// 渲染整页监控页。
///
/// [withData] 为 false 时渲染请求未返回的「加载中」状态。[logicalSize] 默认取手机
/// 宽度配足够高的视口：语义树会裁掉滚动视口以外的节点，视口太矮时折叠区外的交互
/// 组件根本不会进入检查范围，手机宽度又是交互组件排布最紧凑的断点。
Future<void> _pumpMonitoring(
  WidgetTester tester, {
  required bool withData,
  Size logicalSize = const Size(390, 3200),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.reset);

  final MonitoringProvider provider = withData
      ? MonitoringProvider(
          service: _FixtureMonitoringService(_fixturePackage()),
          dataSource: _FakeMonitorLocalDataSource(),
        )
      : MonitoringProvider(
          service: _PendingMonitoringService(),
          dataSource: _FakeMonitorLocalDataSource(),
        );
  addTearDown(provider.dispose);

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
  // 首帧后的可见性回调才触发拉取，之后依次是连接状态检查、监控设置与折线数据几段
  // 异步，逐帧推进让 future 依次完成。
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

List<String> _violationsOfKind(List<String> violations, String kind) {
  return violations
      .where((violation) => violation.startsWith(kind))
      .toList(growable: false);
}

/// 可点击节点的可访问名称：优先取 `label`，没有时取 `tooltip`。
Future<Set<String>> _tappableNames(WidgetTester tester) async {
  final nodes = await collectTappableNodes(tester);
  return nodes.map((node) {
    final data = node.getSemanticsData();
    final label = data.label.trim();
    return label.isNotEmpty ? label : data.tooltip.trim();
  }).toSet();
}

/// 折线图节点的可访问名称。
///
/// 图表是纯 `CustomPaint`，自身没有文字语义；判定时取既非按钮又参与点击的节点，
/// 这些节点在监控页上就是五张折线图。
Future<List<String>> _chartSemanticsLabels(WidgetTester tester) async {
  final nodes = await collectTappableNodes(tester);
  return [
    for (final node in nodes)
      if (!node.getSemanticsData().flagsCollection.isButton)
        node.getSemanticsData().label.trim(),
  ];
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

  group('监控页语义标签', () {
    testWidgets('有数据状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpMonitoring(tester, withData: true);

      // 断言遍历确实覆盖到了页面上的交互组件与五张折线图，避免违规列表为空时假通过。
      final names = await _tappableNames(tester);
      expect(names, contains('Refresh'));
      expect(names, contains('Chart display'));
      expect(names, contains('Monitor Settings'));
      expect(names, contains('demo-panel'));
      // 磁盘与网络两张卡片各有设备选择器，名称里带上当前选中的设备。
      expect(names, anyElement(contains('sda')));
      expect(names, anyElement(contains('eth0')));
      expect(
        await _chartSemanticsLabels(tester),
        unorderedEquals(<String>[
          'CPU',
          'Memory',
          'Load',
          'Disk IO',
          'Network',
        ]),
      );

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });

    testWidgets('加载中状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpMonitoring(tester, withData: false);

      expect(find.byType(MonitorChart), findsNothing);

      final names = await _tappableNames(tester);
      expect(names, contains('Refresh'));
      expect(names, contains('Chart display'));
      expect(names, contains('Monitor Settings'));
      expect(names, contains('demo-panel'));

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });
  });

  group('监控页触控目标', () {
    testWidgets('有数据状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpMonitoring(tester, withData: true);

      final names = await _tappableNames(tester);
      expect(names, contains('Refresh'));
      expect(names, contains('Chart display'));
      expect(names, contains('demo-panel'));
      expect(
        await _chartSemanticsLabels(tester),
        unorderedEquals(<String>[
          'CPU',
          'Memory',
          'Load',
          'Disk IO',
          'Network',
        ]),
      );

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });

    testWidgets('加载中状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpMonitoring(tester, withData: false);

      final names = await _tappableNames(tester);
      expect(names, contains('Refresh'));
      expect(names, contains('Monitor Settings'));
      expect(names, contains('demo-panel'));

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });
  });

  group('监控页三断点布局', () {
    const breakpoints = <(String, Size)>[
      ('手机 390x844', Size(390, 844)),
      ('平板 820x1180', Size(820, 1180)),
      ('桌面 1280x800', Size(1280, 800)),
    ];

    for (final (label, size) in breakpoints) {
      testWidgets('$label 无溢出且图表与关键指标区可见', (tester) async {
        await _pumpMonitoring(tester, withData: true, logicalSize: size);

        expect(tester.takeException(), isNull, reason: '$label 出现布局异常');

        // 关键指标区：CPU / 内存 / 磁盘 / 负载四块指标。
        expect(find.byType(MetricOverviewGrid), findsOneWidget);
        expect(find.text('CPU usage'), findsWidgets);
        expect(find.text('Memory usage'), findsWidgets);
        expect(find.text('Disk usage'), findsWidgets);

        // 折线图在三个断点下都必须参与渲染。
        expect(find.byType(MonitorChart), findsWidgets);
      });
    }
  });
}
