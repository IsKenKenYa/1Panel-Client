import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/data/panels/dpanel_adapter.dart';
import 'package:onepanel_client/features/server/server_detail_page.dart';
import 'package:onepanel_client/features/server/server_list_page.dart';
import 'package:onepanel_client/features/server/server_provider.dart';
import 'package:onepanel_client/features/server/widgets/server_card.dart';
import 'package:onepanel_client/features/server/widgets/server_detail_header_card.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/shared/shell/controllers/pinned_modules_controller.dart';
import 'package:provider/provider.dart';

import '../../support/a11y/page_a11y_probe.dart';

/// 服务器目录的固定快照，覆盖当前服务器与普通服务器两种卡片形态。
final List<ApiConfig> _fixtureServers = [
  ApiConfig(
    id: 'server-prod',
    name: 'Production',
    url: 'https://prod.example.com',
    apiKey: 'fixture-key',
    isDefault: true,
  ),
  ApiConfig(
    id: 'server-stage',
    name: 'Staging',
    url: 'https://stage.example.com',
    apiKey: 'fixture-key',
  ),
  ApiConfig(
    id: 'server-lab',
    name: 'Lab',
    url: 'http://10.0.0.8:11451',
    apiKey: 'fixture-key',
  ),
];

/// 已选中服务器的控制器替身，让详情页按「已有服务器」分支渲染。
class _SelectedServerController extends CurrentServerController {
  @override
  bool get hasLoaded => true;

  @override
  bool get hasServer => true;

  @override
  ApiConfig? get currentServer => _fixtureServers.first;

  @override
  String? get currentServerId => _fixtureServers.first.id;
}

/// 在指定宿主平台上执行用例正文，结束时恢复默认平台。
///
/// 断点判定读 `defaultTargetPlatform`，测试环境默认按 Android 处理，只有显式设置
/// 覆盖值才能渲染出平板与桌面布局。
Future<void> _runOnPlatform(
  TargetPlatform platform,
  Future<void> Function() body,
) async {
  debugDefaultTargetPlatformOverride = platform;
  try {
    await body();
  } finally {
    debugDefaultTargetPlatformOverride = null;
  }
}

List<String> _violationsOfKind(List<String> violations, String kind) {
  return violations
      .where((violation) => violation.startsWith(kind))
      .toList(growable: false);
}

/// 可点击节点的可访问名称：优先取 `label`，没有时取 `tooltip`。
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

/// 行内操作菜单的名称以所属服务器区分，形如 `Actions for Production`。
List<String> _rowMenuNames(List<String> names) {
  return names
      .where((name) => name.startsWith('Actions for '))
      .toList(growable: false);
}

/// 渲染服务器列表页。
///
/// [populated] 为 false 时不注入服务器目录，页面停留在首屏加载分支。
Future<void> _pumpServerList(
  WidgetTester tester, {
  required bool populated,
  Size logicalSize = const Size(390, 1600),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.reset);

  final provider = ServerProvider();
  if (populated) {
    provider.syncDirectory(_fixtureServers, _fixtureServers.first.id);
  }
  addTearDown(provider.dispose);

  await tester.pumpWidget(
    ChangeNotifierProvider<ServerProvider>.value(
      value: provider,
      // TickerMode 关闭让页面停在后台状态：不触发指标轮询，渲染结果只由注入的数据决定。
      child: TickerMode(
        enabled: false,
        child: MaterialApp(
          theme: AppTheme.getLightTheme(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: const ServerListPage(enableCoach: false),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

/// 渲染服务器详情页。
///
/// [panelType] 取 [DPanelAdapter.panelTypeId] 时，页面在能力清单返回前停留在
/// 模块区的加载分支。
Future<void> _pumpServerDetail(
  WidgetTester tester, {
  required String panelType,
  Size logicalSize = const Size(390, 1600),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.reset);

  final server = ApiConfig(
    id: 'server-detail',
    name: 'Production',
    url: 'https://prod.example.com',
    apiKey: 'fixture-key',
    panelType: panelType,
  );
  final provider = ServerProvider()..syncDirectory([server], server.id);
  addTearDown(provider.dispose);
  final pinned = PinnedModulesController();
  addTearDown(pinned.dispose);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<CurrentServerController>.value(
          value: _SelectedServerController(),
        ),
        ChangeNotifierProvider<PinnedModulesController>.value(value: pinned),
        ChangeNotifierProvider<ServerProvider>.value(value: provider),
      ],
      child: TickerMode(
        enabled: false,
        child: MaterialApp(
          theme: AppTheme.getLightTheme(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: ServerDetailPage(server: server),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('服务器列表页语义标签', () {
    testWidgets('有数据状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpServerList(tester, populated: true);

      final names = await _tappableNames(tester);
      // 断言遍历确实覆盖到了页面上的交互组件与服务器卡片，避免违规列表为空时形成假通过。
      expect(
        names,
        contains(allOf(startsWith('Production'), contains('1Panel'))),
        reason: names.join('\n'),
      );
      expect(names, contains('Add'), reason: names.join('\n'));
      final menuNames = _rowMenuNames(names);
      expect(menuNames, hasLength(_fixtureServers.length));
      expect(menuNames.toSet(), hasLength(_fixtureServers.length));
      expect(
        menuNames.toSet(),
        equals(
          _fixtureServers.map((server) => 'Actions for ${server.name}').toSet(),
        ),
        reason: names.join('\n'),
      );
      expect(find.byType(ServerCard), findsNWidgets(_fixtureServers.length));
      expect(find.text('Production'), findsOneWidget);

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });

    testWidgets('加载中状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpServerList(tester, populated: false);

      // 首屏加载时正文被进度指示器占满，服务器卡片不参与渲染。
      expect(find.byType(ServerCard), findsNothing);
      expect(
        find.byType(CircularProgressIndicator, skipOffstage: false),
        findsOneWidget,
      );

      final names = await _tappableNames(tester);
      expect(names, contains('Add'), reason: names.join('\n'));

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });
  });

  group('服务器详情页语义标签', () {
    testWidgets('有数据状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpServerDetail(tester, panelType: ApiConfig.onePanelType);

      final names = await _tappableNames(tester);
      expect(find.byType(ServerDetailHeaderCard), findsOneWidget);
      expect(names, contains('Production'), reason: names.join('\n'));
      final menuNames = _rowMenuNames(names);
      expect(menuNames, hasLength(1));
      expect(menuNames.toSet(), hasLength(1));
      expect(menuNames, equals(<String>['Actions for Production']));
      expect(names, contains('Refresh'), reason: names.join('\n'));
      // 模块入口卡片也在遍历范围内，条目名称来自 ListTile 语义。
      expect(names, contains('Websites'), reason: names.join('\n'));

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });

    testWidgets('加载中状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpServerDetail(tester, panelType: DPanelAdapter.panelTypeId);

      // 能力清单返回前模块区停留在加载分支。
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      final names = await _tappableNames(tester);
      expect(names, contains('Production'), reason: names.join('\n'));
      final menuNames = _rowMenuNames(names);
      expect(menuNames, hasLength(1));
      expect(menuNames.toSet(), hasLength(1));
      expect(menuNames, equals(<String>['Actions for Production']));

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });
  });

  group('服务器列表页触控目标', () {
    testWidgets('有数据状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpServerList(tester, populated: true);

      final names = await _tappableNames(tester);
      expect(names, contains('Add'), reason: names.join('\n'));
      final menuNames = _rowMenuNames(names);
      expect(menuNames, hasLength(_fixtureServers.length));
      expect(menuNames.toSet(), hasLength(_fixtureServers.length));

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });

    testWidgets('加载中状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpServerList(tester, populated: false);

      final names = await _tappableNames(tester);
      expect(names, contains('Add'), reason: names.join('\n'));

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });
  });

  group('服务器详情页触控目标', () {
    testWidgets('有数据状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpServerDetail(tester, panelType: ApiConfig.onePanelType);

      final names = await _tappableNames(tester);
      expect(names, contains('Production'), reason: names.join('\n'));
      final menuNames = _rowMenuNames(names);
      expect(menuNames, hasLength(1));
      expect(menuNames.toSet(), hasLength(1));
      expect(menuNames, equals(<String>['Actions for Production']));
      expect(names, contains('Refresh'), reason: names.join('\n'));
      // 头卡渲染「当前服务器」徽标，徽标只做展示，不参与命中区判定。
      expect(find.widgetWithText(Chip, 'Current'), findsOneWidget);

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });

    testWidgets('加载中状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpServerDetail(tester, panelType: DPanelAdapter.panelTypeId);

      final names = await _tappableNames(tester);
      expect(names, contains('Production'), reason: names.join('\n'));
      final menuNames = _rowMenuNames(names);
      expect(menuNames, hasLength(1));
      expect(menuNames.toSet(), hasLength(1));
      expect(menuNames, equals(<String>['Actions for Production']));

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });
  });

  group('服务器页三断点布局', () {
    const breakpoints = <(String, Size, TargetPlatform)>[
      ('手机 390x844', Size(390, 844), TargetPlatform.android),
      ('平板 820x1180', Size(820, 1180), TargetPlatform.iOS),
      ('桌面 1280x800', Size(1280, 800), TargetPlatform.macOS),
    ];

    for (final (label, size, platform) in breakpoints) {
      testWidgets('$label 服务器列表页无溢出且关键操作命中', (tester) async {
        await _runOnPlatform(platform, () async {
          await _pumpServerList(tester, populated: true, logicalSize: size);

          expect(tester.takeException(), isNull, reason: '$label 出现布局异常');

          final names = await _tappableNames(tester);
          expect(names, contains('Add'), reason: names.join('\n'));
          final menuNames = _rowMenuNames(names);
          expect(menuNames, isNotEmpty, reason: names.join('\n'));
          expect(menuNames.toSet(), hasLength(menuNames.length));
          expect(find.byType(ServerCard), findsWidgets);
          expect(find.text('Production'), findsOneWidget);
          expect(
            names,
            anyElement(allOf(startsWith('Production'), contains('1Panel'))),
            reason: names.join('\n'),
          );
          expect(
            find.byTooltip('Actions for Production').hitTestable(),
            findsWidgets,
            reason: '$label 卡片更多操作不可点',
          );

          final tooSmall = _violationsOfKind(
            await collectTappableA11yViolations(tester),
            kSmallTapTargetViolationKind,
          );
          expect(
            tooSmall,
            isEmpty,
            reason: '$label 触控目标过小\n${tooSmall.join('\n')}',
          );
        });
      });

      testWidgets('$label 服务器详情页无溢出且关键操作命中', (tester) async {
        await _runOnPlatform(platform, () async {
          await _pumpServerDetail(
            tester,
            panelType: ApiConfig.onePanelType,
            logicalSize: size,
          );

          expect(tester.takeException(), isNull, reason: '$label 出现布局异常');

          final names = await _tappableNames(tester);
          expect(names, contains('Production'), reason: names.join('\n'));
          final menuNames = _rowMenuNames(names);
          expect(menuNames, hasLength(1));
          expect(menuNames.toSet(), hasLength(1));
          expect(menuNames, equals(<String>['Actions for Production']));
          expect(find.byType(ServerDetailHeaderCard), findsOneWidget);
          expect(
            find.text('Refresh').hitTestable(),
            findsWidgets,
            reason: '$label 刷新操作不可点',
          );

          final tooSmall = _violationsOfKind(
            await collectTappableA11yViolations(tester),
            kSmallTapTargetViolationKind,
          );
          expect(
            tooSmall,
            isEmpty,
            reason: '$label 触控目标过小\n${tooSmall.join('\n')}',
          );
        });
      });
    }
  });
}
