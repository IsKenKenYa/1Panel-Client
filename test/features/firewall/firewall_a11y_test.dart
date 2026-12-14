import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/platform/platform_capabilities.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/firewall_models.dart';
import 'package:onepanel_client/features/firewall/firewall_page.dart';
import 'package:onepanel_client/core/services/firewall/firewall_service.dart';
import 'package:onepanel_client/features/firewall/pages/firewall_v2_page.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:provider/provider.dart';

import '../../support/a11y/page_a11y_probe.dart';

/// 防火墙数据来自 1Panel 接口，widget 用例需要确定的快照才能渲染「有数据」状态。
/// 这里按页签给出与真实返回结构一致的条目，并通过 [FirewallPage] 的服务入口注入。
class _FixtureFirewallService implements FirewallServiceInterface {
  const _FixtureFirewallService();

  @override
  Future<FirewallBaseInfo> loadBaseInfo({String tab = 'base'}) async {
    return const FirewallBaseInfo(
      name: 'firewalld',
      isExist: true,
      isActive: true,
      isInit: true,
      isBind: true,
      version: '2.1.0',
      pingStatus: 'enable',
    );
  }

  @override
  Future<PageResult<FirewallRule>> searchRules({
    required int page,
    required int pageSize,
    String? type,
    String? info,
    String? strategy,
  }) async {
    final items = switch (type) {
      'address' => _ipRules,
      'port' => _portRules,
      _ => _filterRules,
    };
    return PageResult<FirewallRule>(
      items: items,
      total: items.length,
      page: page,
      pageSize: pageSize,
    );
  }

  @override
  Future<PageResult<FirewallRule>> searchFilterRules({
    required int page,
    required int pageSize,
    required String type,
    String? info,
    String? strategy,
  }) async {
    return PageResult<FirewallRule>(
      items: _filterRules,
      total: _filterRules.length,
      page: page,
      pageSize: pageSize,
    );
  }

  @override
  Future<FirewallFilterChainStatus> loadFilterChainStatus({
    required String name,
  }) async {
    return const FirewallFilterChainStatus(
      isBind: true,
      defaultStrategy: 'accept',
    );
  }

  @override
  Future<void> operateFilterChain({
    required FirewallFilterChainOperation operation,
  }) async {}

  @override
  Future<void> operateFilterRule(FirewallFilterRuleOperation request) async {}

  @override
  Future<void> batchOperateFilterRules(
    FirewallFilterBatchOperation request,
  ) async {}

  @override
  Future<void> operateForwardRules(
    FirewallForwardOperateRequest request,
  ) async {}

  @override
  Future<void> operateFirewall({required FirewallOperation operation}) async {}

  @override
  Future<void> createPortRule(FirewallPortRulePayload payload) async {}

  @override
  Future<void> updatePortRule(FirewallUpdatePortRequest request) async {}

  @override
  Future<void> createIpRule(FirewallIpRulePayload payload) async {}

  @override
  Future<void> updateIpRule(FirewallUpdateIpRequest request) async {}

  @override
  Future<void> updateDescription(FirewallDescriptionUpdate request) async {}

  @override
  Future<void> deleteRules(FirewallBatchRuleRequest request) async {}
}

/// 请求一直未返回的服务替身，用于渲染「加载中」状态。
class _PendingFirewallService implements FirewallServiceInterface {
  final Completer<FirewallBaseInfo> _pendingStatus =
      Completer<FirewallBaseInfo>();
  final Completer<PageResult<FirewallRule>> _pendingRules =
      Completer<PageResult<FirewallRule>>();

  @override
  Future<FirewallBaseInfo> loadBaseInfo({String tab = 'base'}) {
    return _pendingStatus.future;
  }

  @override
  Future<PageResult<FirewallRule>> searchRules({
    required int page,
    required int pageSize,
    String? type,
    String? info,
    String? strategy,
  }) {
    return _pendingRules.future;
  }

  @override
  Future<PageResult<FirewallRule>> searchFilterRules({
    required int page,
    required int pageSize,
    required String type,
    String? info,
    String? strategy,
  }) {
    return _pendingRules.future;
  }

  @override
  Future<FirewallFilterChainStatus> loadFilterChainStatus({
    required String name,
  }) {
    return Completer<FirewallFilterChainStatus>().future;
  }

  @override
  Future<void> operateFilterChain({
    required FirewallFilterChainOperation operation,
  }) async {}

  @override
  Future<void> operateFilterRule(FirewallFilterRuleOperation request) async {}

  @override
  Future<void> batchOperateFilterRules(
    FirewallFilterBatchOperation request,
  ) async {}

  @override
  Future<void> operateForwardRules(
    FirewallForwardOperateRequest request,
  ) async {}

  @override
  Future<void> operateFirewall({required FirewallOperation operation}) async {}

  @override
  Future<void> createPortRule(FirewallPortRulePayload payload) async {}

  @override
  Future<void> updatePortRule(FirewallUpdatePortRequest request) async {}

  @override
  Future<void> createIpRule(FirewallIpRulePayload payload) async {}

  @override
  Future<void> updateIpRule(FirewallUpdateIpRequest request) async {}

  @override
  Future<void> updateDescription(FirewallDescriptionUpdate request) async {}

  @override
  Future<void> deleteRules(FirewallBatchRuleRequest request) async {}
}

/// 已选中服务器的控制器替身，让页面渲染真实页签而不是「请选择服务器」。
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

const List<FirewallRule> _filterRules = <FirewallRule>[
  FirewallRule(
    id: 1,
    chain: '1PANEL_INPUT',
    family: 'ipv4',
    srcIP: '10.0.0.8',
    destPort: '22',
    protocol: 'tcp',
    strategy: 'accept',
    description: 'Allow SSH',
  ),
  FirewallRule(
    id: 2,
    chain: '1PANEL_INPUT',
    srcIP: '10.0.0.9',
    destPort: '443',
    protocol: 'tcp',
    strategy: 'drop',
    description: 'Drop HTTPS',
  ),
  FirewallRule(
    id: 3,
    chain: '1PANEL_INPUT',
    srcIP: '10.0.0.10',
    destPort: '80',
    protocol: 'tcp',
    strategy: 'accept',
    description: 'Allow HTTP',
  ),
  FirewallRule(
    id: 4,
    chain: '1PANEL_INPUT',
    srcIP: '10.0.0.11',
    destPort: '6379',
    protocol: 'tcp',
    strategy: 'drop',
    description: 'Drop Redis',
  ),
  FirewallRule(
    id: 5,
    chain: '1PANEL_INPUT',
    srcIP: '10.0.0.12',
    destPort: '25',
    protocol: 'tcp',
    strategy: 'drop',
    description: 'Drop SMTP',
  ),
  FirewallRule(
    id: 6,
    chain: '1PANEL_INPUT',
    srcIP: '10.0.0.13',
    destPort: '53',
    protocol: 'udp',
    strategy: 'accept',
    description: 'Allow DNS',
  ),
  FirewallRule(
    id: 7,
    chain: '1PANEL_INPUT',
    srcIP: '10.0.0.14',
    destPort: '23',
    protocol: 'tcp',
    strategy: 'drop',
    description: 'Drop Telnet',
  ),
  FirewallRule(
    id: 8,
    chain: '1PANEL_INPUT',
    srcIP: '10.0.0.15',
    destPort: '123',
    protocol: 'udp',
    strategy: 'accept',
    description: 'Allow NTP',
  ),
];

const List<FirewallRule> _ipRules = <FirewallRule>[
  FirewallRule(
    id: 11,
    address: '203.0.113.7',
    strategy: 'accept',
    description: 'Blocked scanner',
  ),
  FirewallRule(
    id: 12,
    address: '198.51.100.4',
    strategy: 'drop',
    description: 'Denied client',
  ),
];

const List<FirewallRule> _portRules = <FirewallRule>[
  FirewallRule(
    id: 21,
    address: 'anywhere',
    port: '8080',
    protocol: 'tcp',
    strategy: 'accept',
    description: 'Web console',
  ),
  FirewallRule(
    id: 22,
    address: 'anywhere',
    port: '6379',
    protocol: 'tcp',
    strategy: 'drop',
    description: 'Redis blocked',
  ),
];

/// 渲染整页防火墙。
///
/// [tabLabel] 非空时切换到该页签再返回；[logicalSize] 默认取手机宽度配足够高的视口：
/// 语义树会裁掉滚动视口以外的节点，视口太矮时列表后段的卡片根本不会进入检查范围，
/// 手机宽度又是交互组件排布最紧凑的断点。
Future<void> _pumpFirewall(
  WidgetTester tester, {
  required FirewallServiceInterface service,
  String? tabLabel,
  Size logicalSize = const Size(390, 2400),
}) async {
  // 页面布局只由视口宽度决定，固定移动宿主避免宿主平台影响断点判定。
  PlatformCapabilities.setTargetPlatformForTest(TargetPlatform.android);
  addTearDown(() => PlatformCapabilities.setTargetPlatformForTest(null));

  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.reset);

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
        home: FirewallPage(service: service),
      ),
    ),
  );
  // 加载态的进度圈持续动画，等待全部动画稳定会一直等到超时；这里只推进到首帧布局
  // 与页签切换动画结束。
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump();

  if (tabLabel != null) {
    await tester.tap(
      find.descendant(of: find.byType(TabBar), matching: find.text(tabLabel)),
    );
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

/// 断言当前渲染结果里没有可点击节点缺少语义标签。
Future<void> _expectNoUnlabeledTappable(WidgetTester tester) async {
  final unlabeled = _violationsOfKind(
    await collectTappableA11yViolations(tester),
    kUnlabeledViolationKind,
  );

  expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
}

/// 断言当前渲染结果里没有可点击节点小于 48x48 逻辑像素。
Future<void> _expectNoSmallTapTarget(WidgetTester tester) async {
  final tooSmall = _violationsOfKind(
    await collectTappableA11yViolations(tester),
    kSmallTapTargetViolationKind,
  );

  expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('防火墙页签语义标签', () {
    testWidgets('状态页签有数据状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpFirewall(tester, service: const _FixtureFirewallService());

      final names = await _tappableNames(tester);
      // 断言遍历确实覆盖到了页面上的交互组件，避免违规列表为空时形成假通过。
      expect(names, contains('demo-panel'));
      expect(names, contains('Firewall Management'));
      expect(names, anyElement(startsWith('Status')));
      expect(names, anyElement(startsWith('Rules')));
      expect(names, anyElement(startsWith('IPs')));
      expect(names, anyElement(startsWith('Ports')));
      // 启动、停止与重启三个服务操作按钮。
      expect(names, contains('Start'));
      expect(names, contains('Stop'));
      expect(names, contains('Restart'));
      expect(find.text('firewalld'), findsOneWidget);
      expect(find.text('2.1.0'), findsOneWidget);

      await _expectNoUnlabeledTappable(tester);
    });

    testWidgets('规则页签有数据状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpFirewall(
        tester,
        service: const _FixtureFirewallService(),
        tabLabel: 'Rules',
      );

      final names = await _tappableNames(tester);
      expect(names, contains('demo-panel'));
      expect(names, contains('Firewall Management'));
      expect(names, anyElement(startsWith('Rules')));
      // 工具栏：搜索、新建、选择模式与筛选链绑定。
      expect(names, contains('Search'));
      expect(names, contains('Create'));
      expect(names, contains('Select'));
      expect(names, contains('Unbind'));
      expect(names, anyElement(contains('1PANEL_INPUT')));
      // 八条规则各自的行内操作菜单，名称带规则标识，读屏能分辨是哪条规则。
      final ruleMenuNames =
          names.where((name) => name.startsWith('Rule actions for ')).toList();
      expect(ruleMenuNames, hasLength(8));
      expect(ruleMenuNames.toSet(), hasLength(8));
      // 规则行本身在非选择模式下不可点击，按可见文本确认规则都渲染了。
      expect(find.text('Allow SSH'), findsOneWidget);
      expect(find.text('Drop HTTPS'), findsOneWidget);
      expect(find.text('Allow DNS'), findsOneWidget);

      await _expectNoUnlabeledTappable(tester);
    });

    testWidgets('IP 页签有数据状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpFirewall(
        tester,
        service: const _FixtureFirewallService(),
        tabLabel: 'IPs',
      );

      final names = await _tappableNames(tester);
      expect(names, anyElement(startsWith('IPs')));
      expect(names, contains('Search'));
      expect(names, contains('Create'));
      expect(names, contains('Select'));
      expect(names.where((name) => name.startsWith('Rule actions for ')), hasLength(2));
      expect(names, contains('Rule actions for 203.0.113.7'));
      expect(find.text('203.0.113.7'), findsOneWidget);
      expect(find.text('198.51.100.4'), findsOneWidget);

      await _expectNoUnlabeledTappable(tester);
    });

    testWidgets('端口页签有数据状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpFirewall(
        tester,
        service: const _FixtureFirewallService(),
        tabLabel: 'Ports',
      );

      final names = await _tappableNames(tester);
      expect(names, anyElement(startsWith('Ports')));
      expect(names, contains('Search'));
      expect(names, contains('Create'));
      expect(names.where((name) => name.startsWith('Rule actions for ')), hasLength(2));
      expect(names, contains('Rule actions for Web console'));
      expect(find.text('Web console'), findsOneWidget);
      expect(find.text('Redis blocked'), findsOneWidget);

      await _expectNoUnlabeledTappable(tester);
    });

    testWidgets('规则页签加载中状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpFirewall(
        tester,
        service: _PendingFirewallService(),
        tabLabel: 'Rules',
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Allow SSH'), findsNothing);

      final names = await _tappableNames(tester);
      expect(names, contains('demo-panel'));
      expect(names, contains('Firewall Management'));
      expect(names, anyElement(startsWith('Status')));
      expect(names, anyElement(startsWith('Rules')));

      await _expectNoUnlabeledTappable(tester);
    });

    testWidgets('状态页签加载中状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpFirewall(tester, service: _PendingFirewallService());

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('firewalld'), findsNothing);

      final names = await _tappableNames(tester);
      expect(names, contains('demo-panel'));
      expect(names, contains('Firewall Management'));

      await _expectNoUnlabeledTappable(tester);
    });
  });

  group('防火墙触控目标', () {
    testWidgets('规则页签有数据状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpFirewall(
        tester,
        service: const _FixtureFirewallService(),
        tabLabel: 'Rules',
      );

      final names = await _tappableNames(tester);
      expect(names, contains('Search'));
      expect(names, contains('Create'));
      expect(names, contains('Select'));
      expect(names, contains('Unbind'));
      expect(names.where((name) => name.startsWith('Rule actions for ')), hasLength(8));

      await _expectNoSmallTapTarget(tester);
    });

    testWidgets('规则页签加载中状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpFirewall(
        tester,
        service: _PendingFirewallService(),
        tabLabel: 'Rules',
      );

      final names = await _tappableNames(tester);
      expect(names, contains('demo-panel'));
      expect(names, contains('Firewall Management'));

      await _expectNoSmallTapTarget(tester);
    });

    testWidgets('端口页签有数据状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpFirewall(
        tester,
        service: const _FixtureFirewallService(),
        tabLabel: 'Ports',
      );

      final names = await _tappableNames(tester);
      expect(names, contains('Search'));
      expect(names, contains('Create'));
      expect(names.where((name) => name.startsWith('Rule actions for ')), hasLength(2));

      await _expectNoSmallTapTarget(tester);
    });

    testWidgets('状态页签有数据状态服务操作按钮命中区达标', (tester) async {
      await _pumpFirewall(tester, service: const _FixtureFirewallService());

      final names = await _tappableNames(tester);
      // 防火墙服务启停与重启是页面上唯一的服务级操作按钮。
      expect(names, contains('Start'));
      expect(names, contains('Stop'));
      expect(names, contains('Restart'));
      for (final label in const <String>['Start', 'Stop', 'Restart']) {
        final size = tester.getSize(
          find.ancestor(
            of: find.text(label),
            matching: find.byWidgetPredicate(
              (widget) => widget is ButtonStyleButton,
            ),
          ),
        );
        expect(
          size.width >= kMinimumTappableLogicalSize &&
              size.height >= kMinimumTappableLogicalSize,
          isTrue,
          reason: '「$label」按钮实测 ${size.width}x${size.height}',
        );
      }

      await _expectNoSmallTapTarget(tester);
    });

    testWidgets('规则页签行内操作菜单提供启停与删除且条目命中区达标', (tester) async {
      await _pumpFirewall(
        tester,
        service: const _FixtureFirewallService(),
        tabLabel: 'Rules',
      );

      await tester.tap(find.byType(PopupMenuButton<String>).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final names = await _tappableNames(tester);
      expect(names, contains('Toggle Strategy'));
      expect(names, contains('Delete'));

      final itemNodes = (await collectTappableNodes(tester)).where((node) {
        final name = node.getSemanticsData().label.trim();
        return name == 'Toggle Strategy' || name == 'Delete';
      }).toList(growable: false);
      expect(itemNodes, hasLength(2));
      for (final node in itemNodes) {
        final rect = node.rect;
        expect(
          rect.width >= kMinimumTappableLogicalSize &&
              rect.height >= kMinimumTappableLogicalSize,
          isTrue,
          reason: '「${node.getSemanticsData().label}」条目实测 '
              '${rect.width}x${rect.height}',
        );
      }

      await _expectNoSmallTapTarget(tester);
    });

    testWidgets('每条规则的行内操作菜单都有名称且命中区达标', (tester) async {
      await _pumpFirewall(
        tester,
        service: const _FixtureFirewallService(),
        tabLabel: 'Ports',
      );

      // 防火墙规则行没有 Switch 控件，启停通过行内菜单的 Toggle Strategy 完成；
      // 菜单按钮本身是纯图标按钮，语义名称来自 PopupMenuButton 的默认 tooltip。
      final menus = find.byType(PopupMenuButton<String>);
      expect(menus, findsNWidgets(2));
      // 逐条确认行内操作菜单的命中区达到 48x48 逻辑像素。
      for (var index = 0; index < 2; index++) {
        final menu = menus.at(index);
        final size = tester.getSize(
          find.descendant(of: menu, matching: find.byType(IconButton)),
        );
        expect(
          size.width >= kMinimumTappableLogicalSize,
          isTrue,
          reason: '第 ${index + 1} 个规则菜单宽 ${size.width}',
        );
        expect(
          size.height >= kMinimumTappableLogicalSize,
          isTrue,
          reason: '第 ${index + 1} 个规则菜单高 ${size.height}',
        );
      }

      final names = await _tappableNames(tester);
      expect(
        names.where((name) => name.trim().isNotEmpty).length,
        names.length,
        reason: '存在名称为空的可点击节点：${names.join(' | ')}',
      );

      // 逐条打开菜单，核对启停、编辑、删除三个行内操作的语义名称与命中区。
      for (var index = 0; index < 2; index++) {
        await tester.tap(find.byType(PopupMenuButton<String>).at(index));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        final itemNames = await _tappableNames(tester);
        expect(itemNames, contains('Edit'));
        expect(itemNames, contains('Toggle Strategy'));
        expect(itemNames, contains('Delete'));

        final itemNodes = await collectTappableNodes(tester);
        final menuItemNodes = itemNodes.where((node) {
          final name = node.getSemanticsData().label.trim();
          return name == 'Edit' ||
              name == 'Toggle Strategy' ||
              name == 'Delete';
        }).toList(growable: false);
        expect(menuItemNodes, hasLength(3));
        for (final node in menuItemNodes) {
          final rect = node.rect;
          expect(
            rect.width >= kMinimumTappableLogicalSize,
            isTrue,
            reason: '「${node.getSemanticsData().label}」条目宽 ${rect.width}',
          );
          expect(
            rect.height >= kMinimumTappableLogicalSize,
            isTrue,
            reason: '「${node.getSemanticsData().label}」条目高 ${rect.height}',
          );
        }

        // 关闭菜单，回到列表继续核对下一条规则。
        await tester.tapAt(const Offset(4, 4));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }
    });
  });

  group('防火墙三断点布局', () {
    const breakpoints = <(String, Size)>[
      ('手机 390x844', Size(390, 844)),
      ('平板 820x1180', Size(820, 1180)),
      ('桌面 1280x800', Size(1280, 800)),
    ];

    for (final (label, size) in breakpoints) {
      testWidgets('$label 无溢出且规则行与关键操作可见', (tester) async {
        await _pumpFirewall(
          tester,
          service: const _FixtureFirewallService(),
          tabLabel: 'Rules',
          logicalSize: size,
        );

        expect(tester.takeException(), isNull, reason: '$label 出现布局异常');

        final names = await _tappableNames(tester);

        // 页签、搜索、新建与筛选链绑定在三个断点下都必须可点。
        expect(find.byType(TabBar), findsOneWidget);
        expect(names, anyElement(startsWith('Rules')));
        expect(names, contains('Search'));
        expect(names, contains('Create'));
        expect(names, contains('Unbind'));

        // 首条规则在三个断点下都必须参与渲染，并保留行内操作菜单。
        expect(find.text('Allow SSH'), findsOneWidget);
        expect(names, contains('Rule actions for Allow SSH'));

        // 列表可滚动：把末尾的规则滚进视口后，规则行与操作同样必须命中。
        final beforeScroll = tester.getTopLeft(find.text('Drop Redis')).dy;
        await tester.drag(find.text('Allow SSH'), const Offset(0, -600));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: '$label 滚动后出现布局异常');
        expect(
          tester.getTopLeft(find.text('Drop Redis')).dy,
          lessThan(beforeScroll),
          reason: '$label 列表未响应滚动',
        );
        expect(find.text('Allow DNS'), findsOneWidget);
        final scrolledNames = await _tappableNames(tester);
        expect(scrolledNames, anyElement(startsWith('Rule actions for ')));
        expect(find.text('Allow NTP'), findsOneWidget);
      });
    }
  });

  group('防火墙管理入口语义标签与触控目标', () {
    testWidgets('转发与 Docker 入口都有语义名称且命中区达标', (tester) async {
      PlatformCapabilities.setTargetPlatformForTest(TargetPlatform.android);
      addTearDown(() => PlatformCapabilities.setTargetPlatformForTest(null));

      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ChangeNotifierProvider<CurrentServerController>.value(
          value: _ActiveServerController(),
          child: MaterialApp(
            theme: AppTheme.getLightTheme(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: const FirewallV2Page(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Port Forwarding'), findsOneWidget);
      expect(find.text('Docker Port Protection'), findsOneWidget);

      final names = await _tappableNames(tester);
      expect(names, anyElement(contains('Port Forwarding')));
      expect(names, anyElement(contains('Docker Port Protection')));
      expect(names, anyElement(contains('System Firewall Rules')));
      expect(names, anyElement(contains('Firewall Settings')));

      await _expectNoUnlabeledTappable(tester);
      await _expectNoSmallTapTarget(tester);
    });
  });
}
