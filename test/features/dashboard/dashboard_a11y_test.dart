import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/dashboard_models.dart';
import 'package:onepanel_client/data/models/monitor_models.dart';
import 'package:onepanel_client/features/dashboard/dashboard_page.dart';
import 'package:onepanel_client/features/dashboard/dashboard_provider.dart';
import 'package:onepanel_client/features/dashboard/services/dashboard_service.dart';
import 'package:onepanel_client/features/dashboard/widgets/widgets.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/shared/widgets/metric_card.dart';
import 'package:provider/provider.dart';

import '../../support/a11y/page_a11y_probe.dart';

/// 为仪表盘提供固定数据的服务替身。
///
/// 仪表盘数据来自 1Panel 接口，widget 用例需要确定的快照才能渲染「有数据」状态，
/// 这里给出与真实返回结构一致的数据，并挡掉系统重启这类会触达真实主机的调用。
class _FixtureDashboardService extends DashboardService {
  _FixtureDashboardService(this.data);

  final DashboardData data;

  @override
  Future<DashboardData> loadDashboardData({bool forceRefresh = false}) async {
    return data;
  }

  @override
  Future<DashboardData> loadLiveData(DashboardData previous) async {
    return data;
  }

  @override
  Future<({List<ProcessInfo> cpu, List<ProcessInfo> memory})>
      loadTopProcesses() async {
    return (cpu: data.topCpuProcesses, memory: data.topMemoryProcesses);
  }

  @override
  Future<void> restartSystem() async {}
}

/// 请求一直未返回的服务替身，用于渲染「加载中」状态。
class _PendingDashboardService extends DashboardService {
  final Completer<DashboardData> _pending = Completer<DashboardData>();

  @override
  Future<DashboardData> loadDashboardData({bool forceRefresh = false}) {
    return _pending.future;
  }

  @override
  Future<DashboardData> loadLiveData(DashboardData previous) {
    return _pending.future;
  }

  @override
  Future<({List<ProcessInfo> cpu, List<ProcessInfo> memory})>
      loadTopProcesses() {
    return _pending.future.then(
      (data) => (cpu: data.topCpuProcesses, memory: data.topMemoryProcesses),
    );
  }
}

/// 已选中服务器的控制器替身，让页面渲染真实仪表盘内容而不是「请选择服务器」。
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

DashboardData _fixtureDashboardData() {
  final now = DateTime(2026, 12, 14, 10, 30);
  return DashboardData(
    systemInfo: const SystemInfo(
      hostname: 'edge-01',
      os: 'Ubuntu',
      platform: 'Linux',
      platformVersion: '24.04',
      kernelVersion: '6.8.0',
      cpuCores: 8,
    ),
    cpuPercent: 42.5,
    memoryPercent: 68.2,
    diskPercent: 71.4,
    load: 1.25,
    load5: 1.10,
    load15: 0.95,
    memoryUsage: '5.5 GB / 16.0 GB',
    diskUsage: '142.0 GB / 200.0 GB',
    uptimeSeconds: 3 * 86400 + 5 * 3600,
    netBytesRecv: 1024 * 1024 * 512,
    netBytesSent: 1024 * 1024 * 128,
    uploadSpeedBytesPerSec: 2048,
    downloadSpeedBytesPerSec: 8192,
    uploadSpeedHistory: [
      NetworkSpeedPoint(
        time: now.subtract(const Duration(seconds: 30)),
        bytesPerSecond: 1024,
      ),
      NetworkSpeedPoint(time: now, bytesPerSecond: 2048),
    ],
    downloadSpeedHistory: [
      NetworkSpeedPoint(
        time: now.subtract(const Duration(seconds: 30)),
        bytesPerSecond: 4096,
      ),
      NetworkSpeedPoint(time: now, bytesPerSecond: 8192),
    ],
    disks: [
      _disk('/'),
      _disk('/data'),
      _disk('/var/log'),
      _disk('/var/lib/docker'),
      _disk('/boot'),
    ],
    lastUpdated: now,
    topCpuProcesses: const [
      ProcessInfo(pid: 1, name: 'nginx', cpuPercent: 15.5, memoryPercent: 2.3),
      ProcessInfo(pid: 2, name: 'mysql', cpuPercent: 12.0, memoryPercent: 8.5),
      ProcessInfo(pid: 3, name: 'java', cpuPercent: 9.5, memoryPercent: 45.2),
      ProcessInfo(pid: 4, name: 'redis', cpuPercent: 7.5, memoryPercent: 3.1),
      ProcessInfo(pid: 5, name: 'docker', cpuPercent: 6.0, memoryPercent: 4.4),
      ProcessInfo(pid: 6, name: 'sshd', cpuPercent: 4.0, memoryPercent: 0.9),
    ],
    topMemoryProcesses: const [
      ProcessInfo(pid: 3, name: 'java', cpuPercent: 9.5, memoryPercent: 45.2),
      ProcessInfo(pid: 2, name: 'mysql', cpuPercent: 12.0, memoryPercent: 8.5),
    ],
  );
}

DiskData _disk(String path) {
  const int total = 200 * 1024 * 1024 * 1024;
  final int used = total ~/ 2 + path.length * 1024 * 1024;
  return DiskData(
    path: path,
    type: 'ext4',
    device: '/dev/vda1',
    total: total,
    used: used,
    free: total - used,
    usedPercent: used / total * 100,
  );
}

/// 渲染整页仪表盘。
///
/// [data] 为 null 时渲染请求未返回的「加载中」状态。[logicalSize] 默认取手机宽度配
/// 足够高的视口：语义树会裁掉滚动视口以外的节点，视口太矮时折叠区外的交互组件
/// 根本不会进入检查范围，手机宽度又是交互组件排布最紧凑的断点。
Future<void> _pumpDashboard(
  WidgetTester tester, {
  required DashboardData? data,
  Size logicalSize = const Size(390, 3200),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.reset);

  final DashboardProvider provider;
  if (data == null) {
    provider = DashboardProvider(service: _PendingDashboardService());
    unawaited(provider.loadData());
  } else {
    provider = DashboardProvider(service: _FixtureDashboardService(data));
    await provider.loadData();
    // 记录一条真实活动，让 ActivityCard 渲染有数据分支。
    await provider.restartSystem();
  }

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
  if (data == null) {
    // 加载占位里的进度环持续动画，等待全部动画稳定会一直等到超时。
    await tester.pump();
  } else {
    // 页面可见后会启动 5 秒自动刷新定时器，pumpAndSettle 同样会一直等到超时，
    // 这里只推进到首帧布局与入场动画结束。
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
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

void main() {
  group('检查工具自检', () {
    testWidgets('无标签且过小的可点击节点会被判定为违规', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: InkWell(
                onTap: () {},
                child: const SizedBox.square(dimension: 24),
              ),
            ),
          ),
        ),
      );

      final violations = await collectTappableA11yViolations(tester);

      expect(_violationsOfKind(violations, kUnlabeledViolationKind), isNotEmpty);
      expect(
        _violationsOfKind(violations, kSmallTapTargetViolationKind),
        isNotEmpty,
      );
    });

    testWidgets('带标签且命中区足够的可点击节点不会判定为违规', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: Semantics(
                label: 'Logical action',
                button: true,
                onTap: () {},
                child: const SizedBox.square(dimension: 48),
              ),
            ),
          ),
        ),
      );

      expect(await collectTappableA11yViolations(tester), isEmpty);
    });

    testWidgets('布局溢出会被 takeException 捕获', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 100,
              child: Row(
                children: [
                  SizedBox(width: 200, height: 20),
                  SizedBox(width: 200, height: 20),
                ],
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNotNull);
    });

    testWidgets('指定的 tooltip 不作为可访问名称', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: Semantics(
                tooltip: 'Pointer only hint',
                button: true,
                onTap: () {},
                child: const SizedBox.square(dimension: 48),
              ),
            ),
          ),
        ),
      );

      expect(await collectTappableA11yViolations(tester), isEmpty);

      final violations = await collectTappableA11yViolations(
        tester,
        allowUnlabeledTooltips: {'Pointer only hint'},
      );
      expect(
        _violationsOfKind(violations, kUnlabeledViolationKind),
        isNotEmpty,
      );
    });
  });

  group('仪表盘语义标签', () {
    testWidgets('有数据状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpDashboard(tester, data: _fixtureDashboardData());

      final names = await _tappableNames(tester);
      // 断言遍历确实覆盖到了页面上的交互组件，避免违规列表为空时形成假通过。
      expect(names, contains('Refresh'));
      expect(names, contains('Restart server'));
      expect(names, contains('demo-panel'));
      expect(names.where((name) => name.startsWith('Show all')), hasLength(1));
      expect(names.where((name) => name.startsWith('CPU')), hasLength(1));

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });

    testWidgets('加载中状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpDashboard(tester, data: null);

      final names = await _tappableNames(tester);
      expect(names, contains('Refresh'));
      expect(names, contains('Refresh interval'));
      expect(names, contains('demo-panel'));

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });
  });

  group('仪表盘触控目标', () {
    testWidgets('有数据状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpDashboard(tester, data: _fixtureDashboardData());

      final names = await _tappableNames(tester);
      expect(names, contains('Refresh'));
      expect(names, contains('Restart server'));
      expect(names.where((name) => name.startsWith('CPU')), hasLength(1));

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });

    testWidgets('加载中状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpDashboard(tester, data: null);

      final names = await _tappableNames(tester);
      expect(names, contains('Refresh'));
      expect(names, contains('Refresh interval'));

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });
  });

  group('仪表盘三断点布局', () {
    const breakpoints = <(String, Size)>[
      ('手机 390x844', Size(390, 844)),
      ('平板 820x1180', Size(820, 1180)),
      ('桌面 1280x800', Size(1280, 800)),
    ];

    for (final (label, size) in breakpoints) {
      testWidgets('$label 无溢出且关键指标区可见', (tester) async {
        await _pumpDashboard(
          tester,
          data: _fixtureDashboardData(),
          logicalSize: size,
        );

        expect(tester.takeException(), isNull, reason: '$label 出现布局异常');

        // 关键指标区：CPU / 内存 / 磁盘 / 负载四块指标。
        expect(find.byType(MetricOverviewGrid), findsOneWidget);
        expect(find.text('CPU usage'), findsWidgets);
        expect(find.text('Memory usage'), findsWidgets);
        expect(find.text('Disk usage'), findsWidgets);
        expect(find.text('Load'), findsWidgets);

        // 其余卡片在三个断点下都必须参与渲染。
        expect(find.byType(ResourceCard), findsOneWidget);
        expect(find.byType(NetworkSpeedCard), findsOneWidget);
        expect(find.byType(DiskPartitionsCard), findsOneWidget);
        expect(find.byType(ServerInfoCard), findsOneWidget);
        expect(find.byType(TopProcessesCard), findsOneWidget);
        expect(find.byType(QuickActionsCard), findsOneWidget);
        expect(find.byType(ActivityCard), findsOneWidget);
      });
    }
  });
}
