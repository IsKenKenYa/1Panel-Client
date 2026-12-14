import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/data/models/ai_models.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/mcp_models.dart';
import 'package:onepanel_client/features/ai/ai_page.dart';
import 'package:onepanel_client/data/repositories/ai_repository.dart';
import 'package:onepanel_client/core/services/ai/mcp_server_service.dart';
import 'package:onepanel_client/features/ai/providers/ai_provider.dart';
import 'package:onepanel_client/features/ai/providers/mcp_server_provider.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/shared/widgets/app_skeleton.dart';
import 'package:provider/provider.dart';

import '../../support/a11y/page_a11y_probe.dart';

/// 模型分区的固定快照，覆盖卡片标题、大小徽标与修改时间三种可见内容。
final List<OllamaModel> _fixtureModels = [
  OllamaModel(
    id: 1,
    name: 'llama3.2:3b',
    size: '2.0 GB',
    modified: '2026-12-01 10:00',
  ),
  OllamaModel(
    id: 2,
    name: 'qwen2.5-coder:7b',
    size: '4.7 GB',
    modified: '2026-12-02 18:20',
  ),
  OllamaModel(
    id: 3,
    name: 'deepseek-r1:8b',
    size: '5.2 GB',
    modified: '2026-12-03 09:05',
  ),
];

/// MCP 分区的固定快照，覆盖运行中与已停止两种状态以及已绑定的域名。
const List<McpServerDTO> _fixtureMcpServers = [
  McpServerDTO(
    id: 1,
    name: 'filesystem-server',
    status: 'running',
    port: 8000,
    outputTransport: 'streamable_http',
    baseUrl: 'https://mcp.example.com',
    streamableHttpPath: '/filesystem',
  ),
  McpServerDTO(
    id: 2,
    name: 'git-server',
    status: 'stopped',
    port: 8001,
    outputTransport: 'sse',
    baseUrl: 'https://mcp.example.com',
    ssePath: '/git',
  ),
];

const McpBindDomainRes _fixtureMcpBinding = McpBindDomainRes(
  domain: 'mcp.example.com',
  connUrl: 'https://mcp.example.com',
  allowIPs: <String>['10.0.0.8'],
);

/// 为模型分区提供固定数据的仓库替身。
///
/// 模型列表来自 1Panel 接口，widget 用例需要确定的快照才能渲染「有数据」状态，
/// 这里给出与真实返回结构一致的分页结果。
class _FixtureAIRepository extends AIRepository {
  _FixtureAIRepository(this.models);

  final List<OllamaModel> models;

  @override
  Future<PageResult<OllamaModel>> searchOllamaModels({
    required int page,
    required int pageSize,
    String? info,
  }) async {
    return PageResult<OllamaModel>(
      items: models,
      total: models.length,
      page: page,
      pageSize: pageSize,
    );
  }
}

/// 请求一直未返回的仓库替身，用于渲染模型分区的「加载中」状态。
class _PendingAIRepository extends AIRepository {
  final Completer<PageResult<OllamaModel>> _pending =
      Completer<PageResult<OllamaModel>>();

  @override
  Future<PageResult<OllamaModel>> searchOllamaModels({
    required int page,
    required int pageSize,
    String? info,
  }) {
    return _pending.future;
  }
}

/// 为 MCP 分区提供固定数据的服务替身。
class _FixtureMcpServerService extends McpServerService {
  @override
  Future<McpServerSnapshot> loadSnapshot({String? keyword}) async {
    return const McpServerSnapshot(
      servers: _fixtureMcpServers,
      binding: _fixtureMcpBinding,
    );
  }
}

/// 请求一直未返回的服务替身，用于渲染 MCP 分区的「加载中」状态。
class _PendingMcpServerService extends McpServerService {
  final Completer<McpServerSnapshot> _pending =
      Completer<McpServerSnapshot>();

  @override
  Future<McpServerSnapshot> loadSnapshot({String? keyword}) {
    return _pending.future;
  }
}

/// 已选中服务器的控制器替身，让页面渲染真实分页内容。
class _ActiveServerController extends CurrentServerController {
  static final ApiConfig _server = ApiConfig(
    id: 'server-ai',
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

/// 行内操作菜单的名称以所属行区分，形如 `Actions for llama3.2:3b`。
List<String> _rowMenuNames(List<String> names) {
  return names
      .where((name) => name.startsWith('Actions for '))
      .toList(growable: false);
}

/// 在分区导航里切到指定分页。
///
/// 手机宽度下六个分页超出可滚动标签栏的可视范围，先把目标分页滚进视口再点击；
/// 分页切换动画时会临时重排页面，这里推进到动画结束并等待新分页的首屏加载。
Future<void> _openTab(WidgetTester tester, String label) async {
  final tab = find.descendant(
    of: find.byType(TabBar),
    matching: find.text(label),
  );
  await tester.ensureVisible(tab);
  await tester.pump();
  await tester.tap(tab);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump();
  await tester.pump();
}

/// 渲染 AI 模块主入口页。
///
/// [aiLoading] 或 [mcpLoading] 为真时对应分区的请求一直未返回，页面停留在
/// 「加载中」分支；[tabLabel] 不为空时在首屏之后切到该分页。[logicalSize] 默认取
/// 手机宽度配足够高的视口：语义树会裁掉滚动视口以外的节点，视口太矮时列表后段的
/// 卡片根本不会进入检查范围。
Future<void> _pumpAiPage(
  WidgetTester tester, {
  bool aiLoading = false,
  bool mcpLoading = false,
  String? tabLabel,
  Size logicalSize = const Size(390, 1600),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.reset);

  final aiProvider = AIProvider(
    repository: aiLoading
        ? _PendingAIRepository()
        : _FixtureAIRepository(_fixtureModels),
  );
  addTearDown(aiProvider.dispose);
  final mcpProvider = McpServerProvider(
    service: mcpLoading
        ? _PendingMcpServerService()
        : _FixtureMcpServerService(),
  );
  addTearDown(mcpProvider.dispose);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<CurrentServerController>.value(
          value: _ActiveServerController(),
        ),
        ChangeNotifierProvider<AIProvider>.value(value: aiProvider),
        ChangeNotifierProvider<McpServerProvider>.value(value: mcpProvider),
      ],
      child: MaterialApp(
        theme: AppTheme.getLightTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: const AIPage(),
      ),
    ),
  );
  // 首屏骨架屏持续动画，等待全部动画稳定会一直等到超时；这里只推进到首帧布局、
  // 首屏加载的分页结果与标签栏入场动画结束。
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump();
  await tester.pump();

  if (tabLabel != null) {
    await _openTab(tester, tabLabel);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('模型分区语义标签', () {
    testWidgets('有数据状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpAiPage(tester);

      final names = await _tappableNames(tester);
      // 断言遍历确实覆盖到了分页导航、页面操作与每张模型卡的菜单入口。
      expect(find.text('llama3.2:3b'), findsOneWidget);
      expect(find.text('qwen2.5-coder:7b'), findsOneWidget);
      expect(find.text('deepseek-r1:8b'), findsOneWidget);
      expect(names, anyElement(startsWith('Models')), reason: names.join('\n'));
      expect(names, contains('demo-panel'), reason: names.join('\n'));
      expect(names, contains('Create Model'), reason: names.join('\n'));
      expect(names, contains('Sync Models'), reason: names.join('\n'));
      final menuNames = _rowMenuNames(names);
      expect(menuNames, hasLength(_fixtureModels.length));
      expect(menuNames.toSet(), hasLength(_fixtureModels.length));
      expect(
        menuNames.toSet(),
        equals(
          _fixtureModels.map((model) => 'Actions for ${model.name}').toSet(),
        ),
        reason: names.join('\n'),
      );
      for (final model in _fixtureModels) {
        expect(
          find.byTooltip('Actions for ${model.name}').hitTestable(),
          findsOneWidget,
          reason: '${model.name} 模型卡的更多操作入口不可点',
        );
      }
      expect(
        find.byTooltip('Sync Models').hitTestable(),
        findsOneWidget,
        reason: '模型同步图标按钮不可点',
      );

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });

    testWidgets('加载中状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpAiPage(tester, aiLoading: true);

      expect(find.byType(AppSkeletonList), findsOneWidget);
      final names = await _tappableNames(tester);
      expect(names, anyElement(startsWith('Models')), reason: names.join('\n'));
      expect(names, contains('demo-panel'), reason: names.join('\n'));
      // 加载中新建与同步按 isLoading 禁用，分页导航与服务器切换仍是可点击节点。

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });
  });

  group('模型分区触控目标', () {
    testWidgets('有数据状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpAiPage(tester);

      final names = await _tappableNames(tester);
      expect(names, contains('Create Model'), reason: names.join('\n'));
      expect(names, contains('Sync Models'), reason: names.join('\n'));
      final menuNames = _rowMenuNames(names);
      expect(menuNames, hasLength(_fixtureModels.length));
      expect(menuNames.toSet(), hasLength(_fixtureModels.length));

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });

    testWidgets('加载中状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpAiPage(tester, aiLoading: true);

      final names = await _tappableNames(tester);
      expect(names, contains('demo-panel'), reason: names.join('\n'));

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });
  });

  group('MCP 分区语义标签', () {
    testWidgets('有数据状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpAiPage(tester, tabLabel: 'MCP');

      final names = await _tappableNames(tester);
      // 断言遍历覆盖到了分页导航、分区头部操作、域名绑定卡与每张服务卡的菜单入口。
      expect(find.text('filesystem-server'), findsOneWidget);
      expect(find.text('git-server'), findsOneWidget);
      expect(find.textContaining('mcp.example.com'), findsWidgets);
      expect(names, anyElement(startsWith('MCP')), reason: names.join('\n'));
      expect(names, contains('demo-panel'), reason: names.join('\n'));
      expect(names, contains('Create server'), reason: names.join('\n'));
      expect(names, contains('Bind domain'), reason: names.join('\n'));
      expect(names, contains('Refresh'), reason: names.join('\n'));
      expect(names, contains('Edit'), reason: names.join('\n'));
      final menuNames = _rowMenuNames(names);
      expect(menuNames, hasLength(_fixtureMcpServers.length));
      expect(menuNames.toSet(), hasLength(_fixtureMcpServers.length));
      expect(
        menuNames.toSet(),
        equals(
          _fixtureMcpServers
              .map((server) => 'Actions for ${server.name}')
              .toSet(),
        ),
        reason: names.join('\n'),
      );
      for (final server in _fixtureMcpServers) {
        expect(
          find.byTooltip('Actions for ${server.name}').hitTestable(),
          findsOneWidget,
          reason: '${server.name} 服务卡的更多操作入口不可点',
        );
      }
      expect(
        find.byTooltip('Refresh').hitTestable(),
        findsOneWidget,
        reason: 'MCP 刷新图标按钮不可点',
      );
      expect(
        find.widgetWithText(OutlinedButton, 'Edit').hitTestable(),
        findsOneWidget,
        reason: '域名绑定卡的编辑操作不可点',
      );

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });

    testWidgets('加载中状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpAiPage(tester, mcpLoading: true, tabLabel: 'MCP');

      expect(find.byType(AppSkeletonList), findsOneWidget);
      final names = await _tappableNames(tester);
      expect(names, anyElement(startsWith('MCP')), reason: names.join('\n'));
      expect(names, contains('demo-panel'), reason: names.join('\n'));
      expect(names, contains('Create server'), reason: names.join('\n'));
      expect(names, contains('Bind domain'), reason: names.join('\n'));

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });
  });

  group('MCP 分区触控目标', () {
    testWidgets('有数据状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpAiPage(tester, tabLabel: 'MCP');

      final names = await _tappableNames(tester);
      expect(names, contains('Create server'), reason: names.join('\n'));
      expect(names, contains('Bind domain'), reason: names.join('\n'));
      expect(names, contains('Edit'), reason: names.join('\n'));
      final menuNames = _rowMenuNames(names);
      expect(menuNames, hasLength(_fixtureMcpServers.length));
      expect(menuNames.toSet(), hasLength(_fixtureMcpServers.length));

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });

    testWidgets('加载中状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpAiPage(tester, mcpLoading: true, tabLabel: 'MCP');

      final names = await _tappableNames(tester);
      expect(names, contains('Create server'), reason: names.join('\n'));
      expect(names, contains('Bind domain'), reason: names.join('\n'));

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });
  });

  group('分区搜索清除按钮', () {
    testWidgets('模型分区清除按钮有 tooltip 且命中区达标', (tester) async {
      await _pumpAiPage(tester);

      // 清除按钮只在搜索框有内容时渲染，输入后逐个核对 tooltip 与命中区。
      await tester.enterText(find.byType(TextField), 'llama');
      await tester.pump();

      expect(find.byTooltip('Clear'), findsOneWidget);
      expect(find.byTooltip('Clear').hitTestable(), findsOneWidget);

      final names = await _tappableNames(tester);
      expect(names, contains('Clear'), reason: names.join('\n'));

      final violations = await collectTappableA11yViolations(tester);
      final unlabeled = _violationsOfKind(violations, kUnlabeledViolationKind);
      final tooSmall = _violationsOfKind(
        violations,
        kSmallTapTargetViolationKind,
      );
      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });

    testWidgets('MCP 分区清除按钮有 tooltip 且命中区达标', (tester) async {
      await _pumpAiPage(tester, tabLabel: 'MCP');

      await tester.enterText(find.byType(TextField), 'file');
      await tester.pump();

      expect(find.byTooltip('Clear'), findsOneWidget);
      expect(find.byTooltip('Clear').hitTestable(), findsOneWidget);

      final names = await _tappableNames(tester);
      expect(names, contains('Clear'), reason: names.join('\n'));

      final violations = await collectTappableA11yViolations(tester);
      final unlabeled = _violationsOfKind(violations, kUnlabeledViolationKind);
      final tooSmall = _violationsOfKind(
        violations,
        kSmallTapTargetViolationKind,
      );
      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });
  });

  group('AI 页三断点布局', () {
    const breakpoints = <(String, Size, TargetPlatform)>[
      ('手机 390x844', Size(390, 844), TargetPlatform.android),
      ('平板 820x1180', Size(820, 1180), TargetPlatform.iOS),
      ('桌面 1280x800', Size(1280, 800), TargetPlatform.macOS),
    ];

    for (final (label, size, platform) in breakpoints) {
      testWidgets('$label 模型分区无溢出且关键操作命中', (tester) async {
        await _runOnPlatform(platform, () async {
          await _pumpAiPage(tester, logicalSize: size);

          expect(tester.takeException(), isNull, reason: '$label 出现布局异常');

          final names = await _tappableNames(tester);
          expect(names, anyElement(startsWith('Models')), reason: names.join('\n'));
          expect(names, contains('Create Model'), reason: names.join('\n'));
          expect(names, contains('Sync Models'), reason: names.join('\n'));
          expect(find.text('llama3.2:3b'), findsOneWidget);
          final menuNames = _rowMenuNames(names);
          expect(menuNames, hasLength(_fixtureModels.length));
          expect(menuNames.toSet(), hasLength(_fixtureModels.length));
          for (final model in _fixtureModels) {
            expect(
              find.byTooltip('Actions for ${model.name}').hitTestable(),
              findsOneWidget,
              reason: '$label ${model.name} 模型卡更多操作不可点',
            );
          }
          expect(
            find.text('Create Model').hitTestable(),
            findsWidgets,
            reason: '$label 新建模型操作不可点',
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

      testWidgets('$label MCP 分区无溢出且关键操作命中', (tester) async {
        await _runOnPlatform(platform, () async {
          await _pumpAiPage(tester, logicalSize: size, tabLabel: 'MCP');

          expect(tester.takeException(), isNull, reason: '$label 出现布局异常');

          final names = await _tappableNames(tester);
          expect(names, anyElement(startsWith('MCP')), reason: names.join('\n'));
          expect(names, contains('Create server'), reason: names.join('\n'));
          expect(names, contains('Bind domain'), reason: names.join('\n'));
          expect(find.text('filesystem-server'), findsOneWidget);
          final menuNames = _rowMenuNames(names);
          expect(menuNames, hasLength(_fixtureMcpServers.length));
          expect(menuNames.toSet(), hasLength(_fixtureMcpServers.length));
          for (final server in _fixtureMcpServers) {
            expect(
              find.byTooltip('Actions for ${server.name}').hitTestable(),
              findsOneWidget,
              reason: '$label ${server.name} 服务卡更多操作不可点',
            );
          }
          expect(
            find.text('Create server').hitTestable(),
            findsWidgets,
            reason: '$label 新建 MCP 服务操作不可点',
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
