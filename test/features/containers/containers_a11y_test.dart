import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/platform/platform_capabilities.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/container_extension_models.dart';
import 'package:onepanel_client/data/models/container_models.dart';
import 'package:onepanel_client/data/models/docker_models.dart';
import 'package:onepanel_client/core/services/containers/container_service.dart';
import 'package:onepanel_client/features/containers/containers_page.dart';
import 'package:onepanel_client/features/containers/containers_provider.dart';
import 'package:onepanel_client/features/containers/widgets/container_card.dart';
import 'package:onepanel_client/features/containers/widgets/container_inline_summary_card.dart';
import 'package:onepanel_client/features/containers/widgets/containers_loading_widget.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/shared/shell/widgets/module_subnav.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/a11y/page_a11y_probe.dart';

/// 为容器列表提供固定数据的服务替身。
///
/// 容器列表数据来自 1Panel 接口，widget 用例需要确定的快照才能渲染「有数据」状态，
/// 这里给出与真实返回结构一致的数据，覆盖运行中与已停止两种状态，并挡掉镜像、仓库、
/// 模板、Compose 统计与 Daemon 配置这些会触达真实主机的调用。
class _FixtureContainerService extends ContainerService {
  _FixtureContainerService(this.containers);

  final List<ContainerInfo> containers;

  @override
  Future<List<ContainerInfo>> listContainers() async {
    return containers;
  }

  @override
  Future<List<ContainerImage>> listImages() async {
    return const [];
  }

  @override
  Future<List<ContainerRepo>> listRepos() async {
    return const [];
  }

  @override
  Future<List<ContainerTemplate>> listTemplates() async {
    return const [];
  }

  @override
  Future<ContainerStatus> getContainerStatus() async {
    return const ContainerStatus(
      all: 3,
      composeCount: 0,
      composeTemplateCount: 0,
      containerCount: 3,
      created: 0,
      dead: 0,
      exited: 1,
      imageCount: 0,
      imageSize: 0,
      networkCount: 0,
      paused: 0,
      removing: 0,
      repoCount: 0,
      restarting: 0,
      running: 2,
      volumeCount: 0,
    );
  }

  @override
  Future<PageResult<ComposeProject>> listComposesPage({
    int page = 1,
    int pageSize = 100,
    bool forceRefresh = false,
  }) async {
    return PageResult<ComposeProject>(
      items: const [],
      total: 0,
      page: page,
      pageSize: pageSize,
    );
  }

  @override
  Future<List<ContainerListStats>> listContainerStats() async {
    return const [];
  }

  @override
  Future<String> getDaemonJson() async {
    return '';
  }
}

/// 请求一直未返回的服务替身，用于渲染「加载中」状态。
class _PendingContainerService extends ContainerService {
  final Completer<List<ContainerInfo>> _pending =
      Completer<List<ContainerInfo>>();

  @override
  Future<List<ContainerInfo>> listContainers() {
    return _pending.future;
  }
}

/// 已选中服务器的控制器替身，让页面渲染真实列表而不是「请选择服务器」。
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

const List<ContainerInfo> _fixtureContainers = [
  ContainerInfo(
    id: 'c1',
    name: 'web-proxy',
    image: 'nginx:1.27',
    status: 'Up 2 hours',
    state: 'running',
    cpuUsage: '12.5%',
    memoryUsage: '128 MB',
    portBindings: [PortHelper(containerPort: '80', hostPort: '8080')],
    labels: ['com.docker.compose.project=gateway'],
  ),
  ContainerInfo(
    id: 'c2',
    name: 'batch-worker',
    image: 'busybox:1.36',
    status: 'Exited (0) 3 hours ago',
    state: 'exited',
    ports: ['9000:9000'],
  ),
  ContainerInfo(
    id: 'c3',
    name: 'db-mysql',
    image: 'mysql:8.4',
    status: 'Up 5 hours',
    state: 'running',
    cpuUsage: '3.2%',
    memoryUsage: '512 MB',
  ),
];

/// 渲染整页容器列表。
///
/// [loading] 为真时渲染请求未返回的「加载中」状态。[logicalSize] 默认取手机宽度配
/// 足够高的视口：语义树会裁掉滚动视口以外的节点，视口太矮时列表后段的卡片根本不会
/// 进入检查范围，手机宽度又是交互组件排布最紧凑的断点。
Future<void> _pumpContainers(
  WidgetTester tester, {
  required bool loading,
  Size logicalSize = const Size(390, 1600),
}) async {
  // 卡片布局只由视口宽度决定，固定移动宿主避免宿主平台影响断点判定。
  PlatformCapabilities.setTargetPlatformForTest(TargetPlatform.android);
  addTearDown(() => PlatformCapabilities.setTargetPlatformForTest(null));

  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.reset);

  final ContainersProvider provider;
  if (loading) {
    provider = ContainersProvider(service: _PendingContainerService());
  } else {
    provider = ContainersProvider(
      service: _FixtureContainerService(_fixtureContainers),
    );
    await provider.loadAll();
  }
  addTearDown(provider.dispose);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<CurrentServerController>.value(
          value: _ActiveServerController(),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.getLightTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: ContainersPage(containersProvider: provider),
      ),
    ),
  );
  // 加载占位里的骨架屏持续动画，等待全部动画稳定会一直等到超时；有数据状态还会在
  // 首帧后再次触发加载，这里只推进到首帧布局与入场动画结束。
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump();
}

List<String> _violationsOfKind(List<String> violations, String kind) {
  return violations
      .where((violation) => violation.startsWith(kind))
      .toList(growable: false);
}

/// 可点击节点的可访问名称：优先取 `label`，没有时取 `tooltip`。
///
/// 返回列表保留重复项，用例可以按名称统计同类交互组件的数量。
Future<List<String>> _tappableNames(WidgetTester tester) async {
  final nodes = await collectTappableNodes(tester);
  final names = <String>[];
  for (final node in nodes) {
    final data = node.getSemanticsData();
    final label = data.label.trim();
    names.add(label.isNotEmpty ? label : data.tooltip.trim());
  }
  return names;
}

/// 行内操作菜单的名称以所属容器区分，形如 `Actions for web-proxy`。
List<String> _rowMenuNames(List<String> names) {
  return names
      .where((name) => name.startsWith('Actions for '))
      .toList(growable: false);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('容器列表语义标签', () {
    testWidgets('有数据状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpContainers(tester, loading: false);

      final names = await _tappableNames(tester);
      // 断言遍历确实覆盖到了页面上的交互组件与列表卡，避免违规列表为空时形成假通过。
      expect(names, contains('Containers'));
      expect(names, contains('Prune'));
      expect(names, contains('Create Container'));
      expect(names, contains('demo-panel'));
      // 三张列表卡各有一个按容器名称区分的「更多」菜单按钮。
      final menuNames = _rowMenuNames(names);
      expect(menuNames, hasLength(3));
      expect(menuNames.toSet(), hasLength(3));
      expect(
        menuNames.toSet(),
        equals(<String>{
          'Actions for web-proxy',
          'Actions for batch-worker',
          'Actions for db-mysql',
        }),
      );
      // 三张列表卡各自带行内操作按钮：运行中的卡片有停止与重启，已停止的卡片有启动。
      expect(names.where((name) => name == 'Stop'), hasLength(2));
      expect(names.where((name) => name == 'Restart'), hasLength(2));
      expect(names.where((name) => name == 'Start'), hasLength(1));
      expect(names.where((name) => name == 'Terminal'), hasLength(3));
      expect(names.where((name) => name == 'Logs'), hasLength(3));
      // 三张列表卡本身也是可点击入口，名称合并了卡片上的可见文本。
      expect(names, anyElement(startsWith('web-proxy')));
      expect(names, anyElement(startsWith('batch-worker')));
      expect(names, anyElement(startsWith('db-mysql')));

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });

    testWidgets('加载中状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpContainers(tester, loading: true);

      expect(find.byType(ContainersLoadingView), findsOneWidget);

      final names = await _tappableNames(tester);
      expect(names, contains('Containers'));
      expect(names, contains('Prune'));
      expect(names, contains('Create Container'));
      expect(names, contains('demo-panel'));

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });
  });

  group('容器列表触控目标', () {
    testWidgets('有数据状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpContainers(tester, loading: false);

      final names = await _tappableNames(tester);
      expect(names, contains('Create Container'));
      expect(names, contains('Prune'));
      // 三张列表卡的操作菜单按容器名称区分，读屏可以逐一定位。
      final menuNames = _rowMenuNames(names);
      expect(menuNames, hasLength(3));
      expect(menuNames.toSet(), hasLength(3));
      expect(
        menuNames.toSet(),
        equals(<String>{
          'Actions for web-proxy',
          'Actions for batch-worker',
          'Actions for db-mysql',
        }),
      );
      expect(names.where((name) => name == 'Logs'), hasLength(3));
      expect(names.where((name) => name == 'Terminal'), hasLength(3));

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });

    testWidgets('加载中状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpContainers(tester, loading: true);

      final names = await _tappableNames(tester);
      expect(names, contains('Prune'));
      expect(names, contains('Create Container'));

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });
  });

  group('容器列表三断点布局', () {
    const breakpoints = <(String, Size)>[
      ('手机 390x844', Size(390, 844)),
      ('平板 820x1180', Size(820, 1180)),
      ('桌面 1280x800', Size(1280, 800)),
    ];

    for (final (label, size) in breakpoints) {
      testWidgets('$label 无溢出且容器卡与关键操作可见', (tester) async {
        await _pumpContainers(tester, loading: false, logicalSize: size);

        expect(tester.takeException(), isNull, reason: '$label 出现布局异常');

        final names = await _tappableNames(tester);

        // 摘要卡与子导航是容器列表页的固定头部，首屏至少渲染一张容器卡。
        expect(find.byType(ContainerInlineSummaryCard), findsOneWidget);
        expect(find.byType(ModuleSubnav), findsOneWidget);
        expect(find.byType(ContainerCard), findsWidgets);

        // 关键操作：新建容器入口、清理入口与每张卡的行内操作按钮。
        expect(names, contains('Create Container'));
        expect(names, contains('Prune'));
        // 首张卡的操作菜单以容器名称命名，同名菜单在同一屏内互不相同。
        final menuNames = _rowMenuNames(names);
        expect(menuNames, contains('Actions for web-proxy'));
        expect(menuNames.toSet(), hasLength(menuNames.length));
        // 首张卡（运行中）必须带着停止、重启、终端与日志四个行内操作。
        expect(names, anyElement(startsWith('web-proxy')));
        expect(names, contains('Stop'));
        expect(names, contains('Restart'));
        expect(names, contains('Terminal'));
        expect(names, contains('Logs'));

        // 列表可滚动：把末尾的卡片滚进视口后，卡片与操作同样必须命中。
        await tester.drag(
          find.byType(ContainerCard).first,
          const Offset(0, -2000),
        );
        await tester.pump();

        expect(tester.takeException(), isNull, reason: '$label 滚动后出现布局异常');
        expect(find.byType(ContainerCard), findsWidgets);

        final scrolledNames = await _tappableNames(tester);
        expect(scrolledNames, anyElement(startsWith('db-mysql')));
        expect(_rowMenuNames(scrolledNames), contains('Actions for db-mysql'));
        expect(scrolledNames, contains('Logs'));
        expect(scrolledNames, contains('Terminal'));
      });
    }
  });
}
