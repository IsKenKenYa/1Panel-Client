import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/platform/platform_capabilities.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/host_tree_models.dart';
import 'package:onepanel_client/data/models/setting_models.dart';
import 'package:onepanel_client/data/models/ssh_session_models.dart';
import 'package:onepanel_client/data/models/ssh_settings_models.dart';
import 'package:onepanel_client/features/terminal/models/terminal_runtime_models.dart';
import 'package:onepanel_client/features/terminal/providers/terminal_workbench_provider.dart';
import 'package:onepanel_client/features/terminal/services/terminal_transport.dart';
import 'package:onepanel_client/features/terminal/services/terminal_workbench_service.dart';
import 'package:onepanel_client/features/terminal/terminal_page.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:xterm/ui.dart';

import '../../support/a11y/page_a11y_probe.dart';

/// 已连接会话的通道状态。
const String _connectedStatus = 'connected';

/// 连接中会话的通道状态。
const String _connectingStatus = 'connecting';

/// 终端内容区作为可访问区域的名称，取自 `serverModuleTerminal` 文案。
///
/// xterm 的终端正文由 `RenderTerminal` 直接绘制到画布上，不产出逐行文本语义，
/// 读屏服务无法从画布读到命令输出。终端内容区因此以区域名称对外播报，读屏用户
/// 至少能定位到「终端」这一内容区域；其余可点击控件仍逐个提供名称。
const String _terminalRegionLabel = 'Terminal';

/// 会话工具栏的图标按钮 tooltip，取自详情页 AppBar。
const List<String> _sessionToolbarTooltips = <String>[
  'Paste',
  'Copy',
  'Quick Command',
  'Refresh',
];

/// 工作台工具栏与侧栏的图标按钮 tooltip。
const List<String> _workbenchToolbarTooltips = <String>[
  'Refresh',
  'Terminal Settings',
  'Close',
];

/// 会话底部的键盘与命令入口名称。
const List<String> _sessionBottomActions = <String>['Keyboard', 'Command'];

/// 按固定状态回放连接事件的终端通道替身。
///
/// [status] 为 `connecting` 时只发连接中事件，会话保持连接中状态；为 `connected`
/// 时发已连接事件并回放一段终端输出。
class _FixtureTerminalTransport implements TerminalTransport {
  _FixtureTerminalTransport(this.status);

  final String status;
  final StreamController<TerminalTransportEvent> _events =
      StreamController<TerminalTransportEvent>.broadcast();

  @override
  Stream<TerminalTransportEvent> get events => _events.stream;

  @override
  Future<void> connect() async {
    _events.add(TerminalStatusEvent(status));
    if (status == _connectedStatus) {
      _events.add(const TerminalOutputEvent('fixture terminal output\r\n'));
    }
  }

  @override
  Future<void> heartbeat() async {}

  @override
  Future<void> resize({required int columns, required int rows}) async {}

  @override
  Future<void> sendInput(String data) async {}

  @override
  Future<void> dispose() async {
    await _events.close();
  }
}

/// 为终端工作台提供固定数据的服务替身。
class _FixtureTerminalWorkbenchService extends TerminalWorkbenchService {
  _FixtureTerminalWorkbenchService({required this.status});

  final String status;
  final StreamController<List<SshSessionInfo>> _sessionsController =
      StreamController<List<SshSessionInfo>>.broadcast();

  @override
  Future<TerminalInfo?> loadTerminalSettings() async =>
      const TerminalInfo(fontSize: '14', lineHeight: '1.2');

  @override
  Future<SshLocalConnectionInfo> loadLocalConnection() async =>
      const SshLocalConnectionInfo(
        addr: '127.0.0.1',
        port: 22,
        user: 'root',
        localSSHConnShow: 'Disable',
      );

  @override
  Future<List<HostTreeNode>> loadHostTree() async => const <HostTreeNode>[
        HostTreeNode(
          id: 1,
          label: 'Default',
          children: <HostTreeChild>[
            HostTreeChild(id: 2, label: 'demo-host'),
          ],
        ),
      ];

  @override
  Future<List<CommandTree>> loadQuickCommands() async => const <CommandTree>[
        CommandTree(
          label: 'Default',
          children: <CommandTree>[
            CommandTree(label: 'List', value: 'ls -la'),
          ],
        ),
      ];

  @override
  Stream<List<SshSessionInfo>> watchActiveSshSessions() =>
      _sessionsController.stream;

  @override
  Future<void> connectActiveSshSessions(SshSessionQuery query) async {
    _sessionsController.add(const <SshSessionInfo>[
      SshSessionInfo(
        username: 'root',
        pid: 1,
        terminal: 'pts/0',
        host: '127.0.0.1',
        loginTime: '2026-04-01 10:00',
      ),
    ]);
  }

  @override
  Future<void> disconnectActiveSshSession(int pid) async {}

  @override
  Future<void> closeActiveSshSessions() async {}

  @override
  Future<TerminalTransport> createTransport({
    required TerminalLaunchIntent intent,
    required int columns,
    required int rows,
  }) async {
    return _FixtureTerminalTransport(status);
  }
}

/// 渲染终端工作台。
///
/// [status] 决定会话连上后处于连接中还是已连接状态；[logicalSize] 与 [platform]
/// 决定走手机、平板还是桌面布局。
Future<TerminalWorkbenchProvider> _pumpWorkbench(
  WidgetTester tester, {
  required String status,
  Size logicalSize = const Size(390, 844),
  TargetPlatform platform = TargetPlatform.android,
}) async {
  PlatformCapabilities.setTargetPlatformForTest(platform);
  addTearDown(() => PlatformCapabilities.setTargetPlatformForTest(null));

  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.reset);

  final provider = TerminalWorkbenchProvider(
    service: _FixtureTerminalWorkbenchService(status: status),
  );

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.getLightTheme(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: TerminalPage(
        provider: provider,
        launchIntentOverride: const TerminalLaunchIntent.workbench(),
      ),
    ),
  );
  // 页面在首帧后的可见性回调里发起初始化。
  await tester.pump();
  await tester.pumpAndSettle();
  return provider;
}

/// 从工作台点开本地终端会话。
///
/// 手机与平板布局会跳转到会话详情页；桌面宽布局在同一页面右侧渲染终端内容区。
Future<void> _openLocalSession(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, 'Local'));
  await tester.pumpAndSettle();
}

/// 收起页面并释放 provider，确保心跳与轮询定时器在用例结束前取消。
Future<void> _disposeTerminal(
  WidgetTester tester,
  TerminalWorkbenchProvider provider,
) async {
  await tester.pumpWidget(const SizedBox.shrink());
  provider.dispose();
  await tester.pump();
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

/// 收集当前语义树里最外层滚动容器的可访问名称。
///
/// 可滚动组件生成自己的语义边界节点，`scrollExtentMax` 只有滚动容器才会带上；
/// 终端内容区的滚动容器内还嵌着终端自身的滚动视图，只看最外层才能定位内容区
/// 本身。可访问名称由外层语义容器提供，因此沿父链向上取最近的名称。
Future<List<String>> _scrollRegionNames(WidgetTester tester) async {
  final handle = tester.ensureSemantics();
  try {
    await tester.pump();
    final names = <String>[];
    for (final view in tester.binding.renderViews) {
      final root = view.owner?.semanticsOwner?.rootSemanticsNode;
      if (root == null) {
        continue;
      }
      void walk(SemanticsNode node) {
        node.visitChildren((SemanticsNode child) {
          walk(child);
          return true;
        });
        if (node.isMergedIntoParent || node.isInvisible) {
          return;
        }
        final data = node.getSemanticsData();
        if (data.flagsCollection.isHidden) {
          return;
        }
        if (data.scrollExtentMax == null) {
          return;
        }
        for (var ancestor = node.parent;
            ancestor != null;
            ancestor = ancestor.parent) {
          if (ancestor.getSemanticsData().scrollExtentMax != null) {
            return;
          }
        }
        SemanticsNode? current = node;
        String name = '';
        while (current != null) {
          final label = current.getSemanticsData().label.trim();
          if (label.isNotEmpty) {
            name = label;
            break;
          }
          current = current.parent;
        }
        names.add(name);
      }

      walk(root);
    }
    return names;
  } finally {
    handle.dispose();
  }
}

/// 核对图标按钮的 tooltip 与命中区。
///
/// [expectedCount] 允许同名的多个按钮同时出现在语义树里（例如会话行与 SSH 会话
/// 行的关闭按钮同名）。命中区取 `IconButton` 自身的渲染尺寸。
void _expectIconButton(
  WidgetTester tester,
  String tooltip, {
  int expectedCount = 1,
}) {
  final finder = find.byTooltip(tooltip);
  expect(
    finder,
    findsNWidgets(expectedCount),
    reason: '期望找到 $expectedCount 个 tooltip 为 $tooltip 的图标按钮',
  );
  for (var index = 0; index < expectedCount; index++) {
    final Finder buttonFinder = find.ancestor(
      of: finder.at(index),
      matching: find.byType(IconButton),
    );
    final IconButton button = tester.widget<IconButton>(buttonFinder);
    expect(button.tooltip, tooltip, reason: '$tooltip 按钮的 tooltip 与查找值不一致');
    final Size size = tester.getSize(buttonFinder);
    expect(
      size.width,
      greaterThanOrEqualTo(kMinimumTappableLogicalSize),
      reason: '$tooltip 按钮的命中区宽度不足：$size',
    );
    expect(
      size.height,
      greaterThanOrEqualTo(kMinimumTappableLogicalSize),
      reason: '$tooltip 按钮的命中区高度不足：$size',
    );
  }
}

void main() {
  group('终端页语义标签', () {
    testWidgets('连接中状态没有可点击节点缺少语义标签', (tester) async {
      final provider = await _pumpWorkbench(tester, status: _connectingStatus);
      await _openLocalSession(tester);

      // 会话确实处于连接中状态，工具栏与底部操作都在详情页上。
      expect(
        provider.activeSession?.connectionState,
        TerminalSessionConnectionState.connecting,
      );
      expect(find.text('Connecting...'), findsWidgets);

      final names = await _tappableNames(tester);
      expect(names, contains('Back'), reason: names.join('\n'));
      for (final tooltip in _sessionToolbarTooltips) {
        expect(names, contains(tooltip), reason: names.join('\n'));
      }
      for (final action in _sessionBottomActions) {
        expect(names, contains(action), reason: names.join('\n'));
      }

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));

      await _disposeTerminal(tester, provider);
    });

    testWidgets('已连接状态没有可点击节点缺少语义标签', (tester) async {
      final provider = await _pumpWorkbench(tester, status: _connectedStatus);
      await _openLocalSession(tester);

      expect(
        provider.activeSession?.connectionState,
        TerminalSessionConnectionState.connected,
      );
      expect(find.text('Connected'), findsWidgets);

      final names = await _tappableNames(tester);
      expect(names, contains('Back'), reason: names.join('\n'));
      for (final tooltip in _sessionToolbarTooltips) {
        expect(names, contains(tooltip), reason: names.join('\n'));
      }
      for (final action in _sessionBottomActions) {
        expect(names, contains(action), reason: names.join('\n'));
      }

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));

      await _disposeTerminal(tester, provider);
    });

    testWidgets('终端内容区作为滚动区域有可访问名称', (tester) async {
      final provider = await _pumpWorkbench(tester, status: _connectedStatus);
      await _openLocalSession(tester);

      expect(find.byType(TerminalView), findsOneWidget);

      final names = await _scrollRegionNames(tester);
      expect(
        names,
        contains(_terminalRegionLabel),
        reason: '终端内容区的滚动容器缺少可访问名称：${names.join('\n')}',
      );
      // 终端正文是自绘画布，不产出文本语义；内容区名称是唯一的可访问入口。
      expect(
        names.where((name) => name == _terminalRegionLabel).length,
        1,
        reason: '终端内容区应只有一个带名称的滚动区域：${names.join('\n')}',
      );

      await _disposeTerminal(tester, provider);
    });
  });

  group('终端页触控目标', () {
    testWidgets('连接中状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      final provider = await _pumpWorkbench(tester, status: _connectingStatus);
      await _openLocalSession(tester);

      final names = await _tappableNames(tester);
      for (final tooltip in _sessionToolbarTooltips) {
        expect(names, contains(tooltip), reason: names.join('\n'));
      }
      for (final action in _sessionBottomActions) {
        expect(names, contains(action), reason: names.join('\n'));
      }

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));

      await _disposeTerminal(tester, provider);
    });

    testWidgets('已连接状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      final provider = await _pumpWorkbench(tester, status: _connectedStatus);
      await _openLocalSession(tester);

      final names = await _tappableNames(tester);
      for (final tooltip in _sessionToolbarTooltips) {
        expect(names, contains(tooltip), reason: names.join('\n'));
      }
      for (final action in _sessionBottomActions) {
        expect(names, contains(action), reason: names.join('\n'));
      }

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));

      await _disposeTerminal(tester, provider);
    });
  });

  group('终端工具栏图标按钮', () {
    testWidgets('工作台工具栏图标按钮有 tooltip 与 48x48 命中区', (tester) async {
      final provider = await _pumpWorkbench(
        tester,
        status: _connectedStatus,
        logicalSize: const Size(1280, 800),
        platform: TargetPlatform.macOS,
      );
      await _openLocalSession(tester);

      // 工作台顶栏的刷新与终端设置；会话行关闭与 SSH 会话断开的 tooltip
      // 同为 `commonClose`，两个按钮都要满足命中区要求。
      _expectIconButton(tester, 'Refresh');
      _expectIconButton(tester, 'Terminal Settings');
      _expectIconButton(tester, 'Close', expectedCount: 2);

      final names = await _tappableNames(tester);
      for (final tooltip in _workbenchToolbarTooltips) {
        expect(names, contains(tooltip), reason: names.join('\n'));
      }
      expect(names, contains('Local'), reason: names.join('\n'));
      expect(names, contains('Servers'), reason: names.join('\n'));

      await _disposeTerminal(tester, provider);
    });

    testWidgets('会话工具栏图标按钮有 tooltip 与 48x48 命中区', (tester) async {
      final provider = await _pumpWorkbench(tester, status: _connectedStatus);
      await _openLocalSession(tester);

      // 返回、粘贴、复制、快捷命令、重连。
      _expectIconButton(tester, 'Back');
      for (final tooltip in _sessionToolbarTooltips) {
        _expectIconButton(tester, tooltip);
      }

      await _disposeTerminal(tester, provider);
    });
  });

  group('终端页三断点布局', () {
    // 移动宿主在 390 与 820 都落到会话列表布局，点开会话后进入详情页；
    // 桌面宿主在 1280 落到侧栏加终端内容区的宽布局。
    const breakpoints = <(String, Size, TargetPlatform, bool)>[
      ('手机 390x844', Size(390, 844), TargetPlatform.android, false),
      ('平板 820x1180', Size(820, 1180), TargetPlatform.android, false),
      ('桌面 1280x800', Size(1280, 800), TargetPlatform.macOS, true),
    ];

    for (final (label, size, platform, wide) in breakpoints) {
      testWidgets('$label 终端页无溢出且关键操作可见', (tester) async {
        final provider = await _pumpWorkbench(
          tester,
          status: _connectedStatus,
          logicalSize: size,
          platform: platform,
        );

        expect(tester.takeException(), isNull, reason: '$label 出现布局异常');

        // 工作台侧栏的本地终端与会话入口在三个断点下都必须可点。
        final workbenchNames = await _tappableNames(tester);
        expect(workbenchNames, contains('Local'),
            reason: workbenchNames.join('\n'));
        expect(workbenchNames, contains('Servers'),
            reason: workbenchNames.join('\n'));
        expect(workbenchNames, contains('Refresh'),
            reason: workbenchNames.join('\n'));
        expect(workbenchNames, contains('Terminal Settings'),
            reason: workbenchNames.join('\n'));

        await _openLocalSession(tester);

        expect(tester.takeException(), isNull, reason: '$label 打开会话后出现布局异常');
        expect(find.byType(TerminalView), findsOneWidget);

        // 终端内容区在三个断点下都要作为可访问区域命名。
        final regionNames = await _scrollRegionNames(tester);
        expect(
          regionNames,
          contains(_terminalRegionLabel),
          reason: '$label 终端内容区缺少可访问名称：${regionNames.join('\n')}',
        );

        final names = await _tappableNames(tester);
        if (wide) {
          // 宽布局保留工作台工具栏与会话行的关闭按钮，终端内容区在右侧同时渲染。
          expect(names, contains('Refresh'), reason: names.join('\n'));
          expect(names, contains('Terminal Settings'),
              reason: names.join('\n'));
          expect(names, contains('Local'), reason: names.join('\n'));
          expect(names, contains('Close'), reason: names.join('\n'));
        } else {
          // 会话详情页工具栏与底部操作。
          expect(names, contains('Back'), reason: names.join('\n'));
          for (final tooltip in _sessionToolbarTooltips) {
            expect(names, contains(tooltip), reason: names.join('\n'));
          }
          for (final action in _sessionBottomActions) {
            expect(names, contains(action), reason: names.join('\n'));
          }
        }

        final tooSmall = _violationsOfKind(
          await collectTappableA11yViolations(tester),
          kSmallTapTargetViolationKind,
        );
        expect(tooSmall, isEmpty,
            reason: '$label 触控目标过小\n${tooSmall.join('\n')}');

        final unlabeled = _violationsOfKind(
          await collectTappableA11yViolations(tester),
          kUnlabeledViolationKind,
        );
        expect(unlabeled, isEmpty,
            reason: '$label 缺少语义标签\n${unlabeled.join('\n')}');

        await _disposeTerminal(tester, provider);
      });
    }
  });
}
