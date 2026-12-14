import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/platform/platform_capabilities.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/data/models/file_models.dart';
import 'package:onepanel_client/features/logs/models/system_log_viewer_args.dart';
import 'package:onepanel_client/features/logs/pages/system_log_viewer_page.dart';
import 'package:onepanel_client/features/logs/providers/system_logs_provider.dart';
import 'package:onepanel_client/features/logs/services/logs_service.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/shared/widgets/log_viewer/log_line_widget.dart';
import 'package:onepanel_client/shared/widgets/log_viewer/log_viewer.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/a11y/page_a11y_probe.dart';

/// 日志文件列表的固定快照。
const List<String> _fixtureFiles = <String>['1Panel.log', 'agent.log'];

/// 日志正文的固定快照，包含可解析的时间戳与三种日志级别。
///
/// 行数超过一屏，日志视口才会出现纵向滚动区域，「滚动到底部」操作也才会在向上
/// 滚动后出现。
final List<String> _fixtureLines = <String>[
  '2026-12-14 08:00:00 INFO panel service started',
  '2026-12-14 08:00:01 WARN disk usage reached 82%',
  for (var second = 2; second < 60; second++)
    '2026-12-14 08:00:${second.toString().padLeft(2, '0')} INFO agent heartbeat ok',
  '2026-12-14 08:00:59 ERROR dial tcp 10.0.0.8:8080: connect: refused',
];

/// 搜索词的固定取值：只命中最后一行，跳转到匹配项后计数为 1/1。
const String _searchQuery = 'ERROR';

/// 日志视口作为滚动容器的可访问名称，取自 `commonLogs` 文案。
const String _logViewportLabel = 'Logs';

/// 为系统日志查看页提供固定数据的服务替身。
class _FixtureLogsService extends LogsService {
  @override
  Future<List<String>> loadSystemLogFiles() async => _fixtureFiles;

  @override
  Future<FileReadByLineResponse> loadSystemLogContent({
    required String fileName,
    bool useCoreLogs = false,
    int page = 1,
    int pageSize = 100,
    bool latest = true,
  }) async {
    return FileReadByLineResponse(
      path: '/var/log/$fileName',
      lines: _fixtureLines,
    );
  }
}

/// 请求一直未返回的服务替身，用于渲染「加载中」状态。
class _PendingFilesLogsService extends LogsService {
  final Completer<List<String>> _pending = Completer<List<String>>();

  @override
  Future<List<String>> loadSystemLogFiles() => _pending.future;
}

/// 已选中服务器的控制器替身，让页面渲染真实日志而不是「请选择服务器」。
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

/// 渲染整页系统日志查看页。
///
/// [loading] 为真时渲染文件列表请求未返回的「加载中」状态；[searchQuery] 非空时
/// 在工具栏搜索框输入该词，渲染搜索计数与上一个、下一个、关闭匹配三个行内按钮。
Future<void> _pumpViewer(
  WidgetTester tester, {
  required bool loading,
  Size logicalSize = const Size(390, 844),
  TargetPlatform platform = TargetPlatform.android,
  String? searchQuery,
}) async {
  PlatformCapabilities.setTargetPlatformForTest(platform);
  addTearDown(() => PlatformCapabilities.setTargetPlatformForTest(null));

  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.reset);

  final LogsService service =
      loading ? _PendingFilesLogsService() : _FixtureLogsService();

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<CurrentServerController>.value(
          value: _ActiveServerController(),
        ),
        ChangeNotifierProvider<SystemLogsProvider>(
          create: (_) => SystemLogsProvider(service: service),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.getLightTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: const SystemLogViewerPage(
          args: SystemLogViewerArgs(initialFileName: '1Panel.log'),
        ),
      ),
    ),
  );
  // 页面在首帧后的回调里发起初始化；日志正文解析在下一帧完成。
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump();
  if (loading) {
    return;
  }
  await _waitForLogLines(tester);
  // 正文解析完成后自动滚动到底部的动画需要时间推进，等动画结束后语义树才稳定。
  await tester.pumpAndSettle();

  if (searchQuery != null) {
    await tester.enterText(find.byType(TextField), searchQuery);
    await tester.pump();
    // 跳到第一个匹配项，匹配计数从 0/1 变成 1/1。
    await tester.tap(find.byTooltip('Next match'));
    await tester.pump();
  }
}

/// 等待日志正文解析完成。
///
/// 日志正文由后台 isolate 解析，结果回到主 isolate 需要真实时间片，
/// 因此用 [WidgetTester.runAsync] 推进真实异步，并逐帧检查日志行是否已渲染。
Future<void> _waitForLogLines(WidgetTester tester) async {
  for (var attempt = 0; attempt < 50; attempt++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
    if (find.byType(LogLineWidget).evaluate().isNotEmpty) {
      return;
    }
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

/// 收集当前语义树里最外层滚动容器的可访问名称。
///
/// 可滚动组件生成自己的语义边界节点，`scrollExtentMax` 只有滚动容器才会带上；
/// 日志行自身的横向滚动容器嵌在日志视口里，只看最外层的滚动容器才能定位日志
/// 视口本身。可访问名称由外层语义容器提供，因此沿父链向上取最近的名称。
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(const <String, Object>{});
  });

  group('日志页语义标签', () {
    testWidgets('有数据状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpViewer(tester, loading: false);

      // 断言遍历确实覆盖到了页面的交互组件与日志工具栏，避免违规列表为空时形成假通过。
      final names = await _tappableNames(tester);
      expect(names, contains('Copy'), reason: names.join('\n'));
      expect(names, contains('Refresh'), reason: names.join('\n'));
      expect(names, contains('demo-panel'), reason: names.join('\n'));
      expect(names, contains('Agent'), reason: names.join('\n'));
      expect(names, contains('Core'), reason: names.join('\n'));
      expect(names, contains('Watch'), reason: names.join('\n'));
      // 文件选择控件的可访问名称同时带上字段名与当前文件。
      expect(
        names.where((name) => name.contains('1Panel.log')),
        isNotEmpty,
        reason: names.join('\n'),
      );
      expect(find.byType(LogViewer), findsOneWidget);
      // 日志视口按需构建可见行，因此只断言有行渲染出来。
      expect(find.byType(LogLineWidget), findsWidgets);
      // 日志工具栏的常驻操作。
      expect(names, contains('Refresh Logs'), reason: names.join('\n'));
      expect(names, contains('Settings'), reason: names.join('\n'));

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });

    testWidgets('加载中状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpViewer(tester, loading: true);

      // 文件列表请求未返回时正文是加载指示器，日志工具栏与日志视口不参与渲染。
      expect(find.byType(LogViewer), findsNothing);

      final names = await _tappableNames(tester);
      expect(names, contains('Copy'), reason: names.join('\n'));
      expect(names, contains('Refresh'), reason: names.join('\n'));
      expect(names, contains('demo-panel'), reason: names.join('\n'));

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });

    testWidgets('搜索过滤状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpViewer(tester, loading: false, searchQuery: _searchQuery);

      // 搜索词命中一行，计数与上一个、下一个、关闭匹配三个行内按钮同时出现。
      expect(find.text('1/1'), findsOneWidget);
      final names = await _tappableNames(tester);
      expect(names, contains('Previous match'), reason: names.join('\n'));
      expect(names, contains('Next match'), reason: names.join('\n'));
      expect(names, contains('Close'), reason: names.join('\n'));
      expect(names, contains('Refresh Logs'), reason: names.join('\n'));
      expect(names, contains('Settings'), reason: names.join('\n'));

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });

    testWidgets('日志视口作为滚动容器有可访问名称', (tester) async {
      await _pumpViewer(tester, loading: false);

      final names = await _scrollRegionNames(tester);
      expect(
        names,
        <String>[_logViewportLabel],
        reason: '日志视口的滚动容器缺少可访问名称：${names.join('\n')}',
      );
    });
  });

  group('日志页触控目标', () {
    testWidgets('有数据状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpViewer(tester, loading: false);

      final names = await _tappableNames(tester);
      expect(names, contains('Copy'), reason: names.join('\n'));
      expect(names, contains('Refresh Logs'), reason: names.join('\n'));
      expect(names, contains('Settings'), reason: names.join('\n'));
      expect(
        names.where((name) => name.contains('1Panel.log')),
        isNotEmpty,
        reason: names.join('\n'),
      );

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });

    testWidgets('加载中状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpViewer(tester, loading: true);

      final names = await _tappableNames(tester);
      expect(names, contains('Copy'), reason: names.join('\n'));
      expect(names, contains('demo-panel'), reason: names.join('\n'));

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });

    testWidgets('搜索过滤状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpViewer(tester, loading: false, searchQuery: _searchQuery);

      final names = await _tappableNames(tester);
      expect(names, contains('Previous match'), reason: names.join('\n'));
      expect(names, contains('Next match'), reason: names.join('\n'));
      expect(names, contains('Close'), reason: names.join('\n'));

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });
  });

  group('日志页三断点布局', () {
    // 移动宿主在 390 与 820 分别落到手机与平板规则，桌面宿主在 1280 落到桌面规则。
    const breakpoints = <(String, Size, TargetPlatform)>[
      ('手机 390x844', Size(390, 844), TargetPlatform.android),
      ('平板 820x1180', Size(820, 1180), TargetPlatform.android),
      ('桌面 1280x800', Size(1280, 800), TargetPlatform.macOS),
    ];

    for (final (label, size, platform) in breakpoints) {
      testWidgets('$label 日志页无溢出且关键操作可见', (tester) async {
        await _pumpViewer(
          tester,
          loading: false,
          logicalSize: size,
          platform: platform,
        );

        expect(tester.takeException(), isNull, reason: '$label 出现布局异常');

        // 顶栏操作、日志来源与文件选择在三个断点下都必须可点。
        final names = await _tappableNames(tester);
        expect(names, contains('Copy'), reason: names.join('\n'));
        expect(names, contains('Refresh'), reason: names.join('\n'));
        expect(names, contains('demo-panel'), reason: names.join('\n'));
        expect(names, contains('Agent'), reason: names.join('\n'));
        expect(names, contains('Core'), reason: names.join('\n'));
        expect(find.text('1Panel.log'), findsWidgets);
        expect(find.byType(LogLineWidget), findsWidgets);

        // 日志工具栏的常驻操作在三个断点下都必须命中。
        expect(names, contains('Refresh Logs'), reason: names.join('\n'));
        expect(names, contains('Settings'), reason: names.join('\n'));

        // 向上滚动脱离底部后出现「滚动到底部」操作，同样必须命中。
        await tester.drag(find.byType(ListView), const Offset(0, 200));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: '$label 滚动后出现布局异常');

        final scrolledNames = await _tappableNames(tester);
        expect(scrolledNames, contains('Scroll to Bottom'),
            reason: scrolledNames.join('\n'));

        final tooSmall = _violationsOfKind(
          await collectTappableA11yViolations(tester),
          kSmallTapTargetViolationKind,
        );
        expect(tooSmall, isEmpty,
            reason: '$label 滚动后触控目标过小\n${tooSmall.join('\n')}');
      });
    }
  });
}
