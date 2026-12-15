import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/platform/platform_capabilities.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/data/models/app_models.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/core/services/apps/app_service.dart';
import 'package:onepanel_client/features/apps/apps_page.dart';
import 'package:onepanel_client/features/apps/widgets/installed_app_card.dart';
import 'package:onepanel_client/features/apps/widgets/installed_apps_view.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

import '../../support/a11y/page_a11y_probe.dart';

/// 已安装应用列表的固定快照。
///
/// 覆盖运行中与已停止两种状态、可更新与不可更新两种情况，以及带 Web 入口与
/// 不带 Web 入口两种卡片形态，让行内操作按钮全部参与渲染。
final List<AppInstallInfo> _fixtureApps = [
  AppInstallInfo(
    id: 1,
    appId: 11,
    appKey: 'openresty',
    name: 'openresty',
    appName: 'OpenResty',
    version: '1.27.1',
    status: 'running',
    container: '1panel-openresty',
    httpPort: 80,
    httpsPort: 443,
    webUI: 'http://demo.example.com:8080',
    canUpdate: true,
  ),
  AppInstallInfo(
    id: 2,
    appId: 12,
    appKey: 'mysql',
    name: 'mysql',
    appName: 'MySQL',
    version: '8.4.2',
    status: 'exited',
    container: '1panel-mysql',
    canUpdate: false,
  ),
  AppInstallInfo(
    id: 3,
    appId: 13,
    appKey: 'redis',
    name: 'redis',
    appName: 'Redis',
    version: '7.2.4',
    status: 'running',
    container: '1panel-redis',
    canUpdate: false,
  ),
];

/// 应用商店列表的固定快照，覆盖未安装应用卡片的行内安装入口。
final List<AppItem> _fixtureStoreApps = [
  AppItem(
    id: 21,
    key: 'maxkb',
    name: 'MaxKB',
    description: 'Enterprise agent platform',
    versions: ['1.0.0'],
    installed: false,
    tags: ['AI'],
  ),
];

/// 应用列表之外的调用全部返回空结果的替身。
///
/// 应用页同时挂载应用商店视图，图标、标签与商店列表会触达真实面板；这里给出空
/// 结果，让用例只关注已安装应用列表本身的语义与布局。
class _StubAppService extends AppService {
  @override
  Future<List<TagDTO>> getAppTags() async {
    return const <TagDTO>[];
  }

  @override
  Future<AppSearchResponse> searchApps(
    AppSearchRequest request, {
    bool forceRefresh = false,
  }) async {
    return AppSearchResponse(items: const <AppItem>[], total: 0);
  }

  @override
  Future<AppIconPayload?> getAppIconPayload(
    String appKey, {
    bool allowSvg = false,
  }) async {
    return null;
  }
}

/// 为已安装应用列表提供固定数据的服务替身。
class _FixtureAppService extends _StubAppService {
  _FixtureAppService(this.apps, {this.storeApps = const <AppItem>[]});

  final List<AppInstallInfo> apps;
  final List<AppItem> storeApps;

  @override
  Future<PageResult<AppInstallInfo>> searchInstalledApps(
    AppInstalledSearchRequest request, {
    bool forceRefresh = false,
  }) async {
    return PageResult<AppInstallInfo>(
      items: apps,
      total: apps.length,
      page: request.page,
      pageSize: request.pageSize,
    );
  }

  @override
  Future<List<AppInstallInfo>> getInstalledApps({
    bool forceRefresh = false,
  }) async {
    return apps;
  }

  @override
  Future<AppSearchResponse> searchApps(
    AppSearchRequest request, {
    bool forceRefresh = false,
  }) async {
    return AppSearchResponse(items: storeApps, total: storeApps.length);
  }
}

/// 请求一直未返回的服务替身，用于渲染「加载中」状态。
class _PendingAppService extends _StubAppService {
  final Completer<PageResult<AppInstallInfo>> _pending =
      Completer<PageResult<AppInstallInfo>>();

  @override
  Future<PageResult<AppInstallInfo>> searchInstalledApps(
    AppInstalledSearchRequest request, {
    bool forceRefresh = false,
  }) {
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

/// 渲染整页应用管理页。
///
/// [loading] 为真时渲染请求未返回的「加载中」状态。[logicalSize] 默认取手机宽度配
/// 足够高的视口：语义树会裁掉滚动视口以外的节点，视口太矮时列表后段的应用卡根本
/// 不会进入检查范围，手机宽度又是交互组件排布最紧凑的断点。
Future<void> _pumpApps(
  WidgetTester tester, {
  required bool loading,
  Size logicalSize = const Size(390, 1600),
  TargetPlatform platform = TargetPlatform.macOS,
}) async {
  // 固定宿主平台：布局规则由视口宽度与宿主平台共同决定，固定后行为不随测试机器变化。
  PlatformCapabilities.setTargetPlatformForTest(platform);
  addTearDown(() => PlatformCapabilities.setTargetPlatformForTest(null));

  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.reset);

  final AppService service = loading
      ? _PendingAppService()
      : _FixtureAppService(_fixtureApps, storeApps: _fixtureStoreApps);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<CurrentServerController>.value(
          value: _ActiveServerController(),
        ),
        Provider<AppService>.value(value: service),
      ],
      child: MaterialApp(
        theme: AppTheme.getLightTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: const AppsPage(),
      ),
    ),
  );
  // 列表在首帧后的回调里发起加载，这里推进到数据返回并完成重建。
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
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

/// 「可更新」分段按钮在有待更新应用时把徽标数字并入语义名称，
/// 断言按包含关系匹配，兼容「Updates」与「1 Updates」两种名称。
bool _hasNameContaining(List<String> names, String text) {
  return names.any((name) => name.contains(text));
}

/// 行内操作菜单的名称以所属应用区分，形如 `Actions for OpenResty`。
List<String> _rowMenuNames(List<String> names) {
  return names
      .where((name) => name.startsWith('Actions for '))
      .toList(growable: false);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('应用管理页语义标签', () {
    testWidgets('有数据状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpApps(tester, loading: false);

      final names = await _tappableNames(tester);
      // 断言遍历确实覆盖到了页面上的交互组件与列表卡，避免违规列表为空时形成假通过。
      expect(names, contains('Refresh'));
      expect(names, contains('demo-panel'));
      // 顶栏分段按钮与「更多」入口。
      expect(names, contains('Installed'));
      expect(names, contains('App Store'));
      expect(_hasNameContaining(names, 'Updates'), isTrue,
          reason: names.join('\n'));
      expect(names, contains('More'));
      expect(find.byType(InstalledAppCard), findsNWidgets(3));
      // 三张应用卡的操作菜单按应用名称区分，卸载图标按钮靠 tooltip 提供名称。
      final menuNames = _rowMenuNames(names);
      expect(menuNames, hasLength(3));
      expect(menuNames.toSet(), hasLength(3));
      expect(
        menuNames.toSet(),
        equals(<String>{
          'Actions for OpenResty',
          'Actions for MySQL',
          'Actions for Redis',
        }),
      );
      expect(
        find.descendant(
          of: find.byType(InstalledAppCard),
          matching: find.byTooltip('Uninstall'),
        ),
        findsNWidgets(3),
      );
      // 运行中的应用给出停止与重启，已停止的应用给出启动。
      expect(names, contains('Stop'));
      expect(names, contains('Restart'));
      expect(names, contains('Start'));
      // 可更新的应用带更新入口，配置了 Web 入口的应用带 Web 按钮。
      expect(names, contains('Update'));
      expect(names, contains('Web'));
      // 应用卡本身是详情入口，名称合并了卡片上的可见文本。
      expect(_hasNameContaining(names, 'OpenResty'), isTrue,
          reason: names.join('\n'));
      expect(_hasNameContaining(names, 'MySQL'), isTrue,
          reason: names.join('\n'));
      expect(_hasNameContaining(names, 'Redis'), isTrue,
          reason: names.join('\n'));

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });

    testWidgets('加载中状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpApps(tester, loading: true);

      // 首屏加载时列表正文被骨架屏占满，搜索框与应用卡不参与渲染。
      expect(
        find.descendant(
          of: find.byType(InstalledAppsView),
          matching: find.byType(AppSkeletonList),
        ),
        findsOneWidget,
      );
      expect(find.byType(InstalledAppCard), findsNothing);

      final names = await _tappableNames(tester);
      expect(names, contains('Refresh'));
      expect(names, contains('More'));
      expect(names, contains('Installed'));
      expect(names, contains('App Store'));
      expect(_hasNameContaining(names, 'Updates'), isTrue,
          reason: names.join('\n'));
      expect(names, contains('demo-panel'));

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });
  });

  group('应用管理页触控目标', () {
    testWidgets('有数据状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpApps(tester, loading: false);

      final names = await _tappableNames(tester);
      expect(names, contains('Refresh'));
      expect(names, contains('More'));
      expect(names, contains('Uninstall'));
      expect(names, contains('Stop'));
      expect(names, contains('Restart'));
      expect(names, contains('Start'));

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });

    testWidgets('加载中状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpApps(tester, loading: true);

      final names = await _tappableNames(tester);
      expect(names, contains('Refresh'));
      expect(names, contains('More'));
      expect(names, contains('Installed'));

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });
  });

  group('应用管理页三断点布局', () {
    // 移动宿主在 820 落到平板规则，桌面宿主在 1280 落到桌面规则，三个断点各覆盖一套布局。
    const breakpoints = <(String, Size, TargetPlatform)>[
      ('手机 390x844', Size(390, 844), TargetPlatform.android),
      ('平板 820x1180', Size(820, 1180), TargetPlatform.android),
      ('桌面 1280x800', Size(1280, 800), TargetPlatform.macOS),
    ];

    for (final (label, size, platform) in breakpoints) {
      testWidgets('$label 无溢出且应用卡与关键操作可见', (tester) async {
        await _pumpApps(
          tester,
          loading: false,
          logicalSize: size,
          platform: platform,
        );

        expect(tester.takeException(), isNull, reason: '$label 出现布局异常');

        final names = await _tappableNames(tester);

        // 分段按钮与顶栏操作在三个断点下都必须可点。
        expect(find.text('Installed'), findsOneWidget);
        expect(names, contains('Installed'));
        expect(names, contains('App Store'));
        expect(_hasNameContaining(names, 'Updates'), isTrue,
            reason: names.join('\n'));
        expect(names, contains('Refresh'));
        expect(names, contains('More'));

        // 首张应用卡与其全部行内操作在三个断点下都必须命中。
        expect(find.byType(InstalledAppCard), findsWidgets);
        expect(_hasNameContaining(names, 'OpenResty'), isTrue,
            reason: names.join('\n'));
        expect(names, contains('Stop'));
        expect(names, contains('Restart'));
        expect(names, contains('Uninstall'));
        expect(names, contains('Update'));
        expect(names, contains('Web'));

        // 列表可滚动：把末尾的应用卡滚进视口后，卡片与启动操作同样必须命中。
        await tester.drag(
          find.byType(InstalledAppCard).first,
          const Offset(0, -2000),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: '$label 滚动后出现布局异常');

        final scrolledNames = await _tappableNames(tester);
        expect(_hasNameContaining(scrolledNames, 'Redis'), isTrue,
            reason: scrolledNames.join('\n'));
        expect(scrolledNames, contains('Stop'));
        expect(scrolledNames, contains('Uninstall'));
      });
    }
  });

  group('应用商店卡片行内操作', () {
    testWidgets('安装入口有语义名称且触控目标不小于 48x48 逻辑像素', (tester) async {
      await _pumpApps(tester, loading: false);

      await tester.tap(find.text('App Store'));
      await tester.pumpAndSettle();

      // 未安装应用卡片的行内操作是带文字的安装按钮，卡片本身是详情入口。
      expect(find.widgetWithText(FilledButton, 'Install'), findsOneWidget);

      final names = await _tappableNames(tester);
      expect(names, contains('Install'));
      expect(_hasNameContaining(names, 'MaxKB'), isTrue,
          reason: names.join('\n'));

      final violations = await collectTappableA11yViolations(tester);
      final unlabeled = _violationsOfKind(violations, kUnlabeledViolationKind);
      final tooSmall =
          _violationsOfKind(violations, kSmallTapTargetViolationKind);

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });
  });
}
