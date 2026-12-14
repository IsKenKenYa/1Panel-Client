import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/platform/platform_capabilities.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/data/models/file_models.dart';
import 'package:onepanel_client/features/files/files_page.dart';
import 'package:onepanel_client/features/files/files_provider.dart';
import 'package:onepanel_client/features/files/files_service.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:provider/provider.dart';

import '../../support/a11y/page_a11y_probe.dart';

/// 用例浏览的目录。子目录让移动壳渲染返回上级按钮，面包屑同时出现两级。
const String _currentPath = '/home';

/// 为文件列表提供固定数据的服务替身。
///
/// 文件列表来自 1Panel 接口，widget 用例需要确定的快照才能渲染「有数据」状态，
/// 这里给出与真实返回结构一致的目录与文件组合，覆盖目录行、普通文件行与压缩包行。
class _FixtureFilesService extends FilesService {
  @override
  Future<ApiConfig?> getCurrentServer() async {
    return ApiConfig(
      id: 'server-1',
      name: 'demo-panel',
      url: 'https://demo.example.com',
      apiKey: 'fixture-key',
    );
  }

  @override
  Future<List<FileInfo>> getFiles({
    required String path,
    String? search,
    int page = 1,
    int pageSize = 100,
    bool expand = true,
    String? sortBy,
    String? sortOrder,
    bool? showHidden,
  }) async {
    return _fixtureFiles;
  }

  @override
  Future<List<FileInfo>> searchFavoriteFiles({
    required String path,
    int page = 1,
    int pageSize = 100,
  }) async {
    return const <FileInfo>[];
  }
}

/// 请求一直未返回的服务替身，用于渲染「加载中」状态。
class _PendingFilesService extends FilesService {
  final Completer<List<FileInfo>> _pending = Completer<List<FileInfo>>();

  @override
  Future<ApiConfig?> getCurrentServer() async {
    return ApiConfig(
      id: 'server-1',
      name: 'demo-panel',
      url: 'https://demo.example.com',
      apiKey: 'fixture-key',
    );
  }

  @override
  Future<List<FileInfo>> getFiles({
    required String path,
    String? search,
    int page = 1,
    int pageSize = 100,
    bool expand = true,
    String? sortBy,
    String? sortOrder,
    bool? showHidden,
  }) {
    return _pending.future;
  }

  @override
  Future<List<FileInfo>> searchFavoriteFiles({
    required String path,
    int page = 1,
    int pageSize = 100,
  }) async {
    return const <FileInfo>[];
  }
}

/// 已选中服务器的控制器替身，让页面标题与切换入口渲染真实服务器信息。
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

final List<FileInfo> _fixtureFiles = [
  FileInfo(
    name: 'logs',
    path: '$_currentPath/logs',
    type: 'dir',
    size: 0,
    isDir: true,
    permission: 'rwxr-xr-x',
    user: 'root',
    group: 'root',
  ),
  FileInfo(
    name: 'demo.txt',
    path: '$_currentPath/demo.txt',
    type: 'file',
    size: 2048,
    permission: 'rw-r--r--',
    user: 'root',
    group: 'root',
  ),
  FileInfo(
    name: 'archive.zip',
    path: '$_currentPath/archive.zip',
    type: 'file',
    size: 4096,
    permission: 'rw-r--r--',
    user: 'root',
    group: 'root',
  ),
];

/// 渲染整页文件管理页。
///
/// [loading] 为真时渲染请求未返回的「加载中」状态。[logicalSize] 默认取手机宽度配
/// 足够高的视口：语义树会裁掉滚动视口以外的节点，视口太矮时列表后段的文件行根本
/// 不会进入检查范围，手机宽度又是交互组件排布最紧凑的断点。
Future<void> _pumpFiles(
  WidgetTester tester, {
  required bool loading,
  Size logicalSize = const Size(390, 900),
}) async {
  // 固定桌面宿主：390/820/1280 三个断点分别落到手机、平板、桌面三套壳，
  // 行为只由视口宽度决定，不随测试机器的宿主平台变化。
  PlatformCapabilities.setTargetPlatformForTest(TargetPlatform.macOS);
  addTearDown(() => PlatformCapabilities.setTargetPlatformForTest(null));

  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.reset);

  final FilesProvider provider;
  if (loading) {
    provider = FilesProvider(service: _PendingFilesService());
    unawaited(provider.loadFiles(path: _currentPath));
  } else {
    provider = FilesProvider(service: _FixtureFilesService());
    await provider.loadFiles(path: _currentPath);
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
        home: FilesPage(provider: provider, autoInitialize: false),
      ),
    ),
  );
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

/// 行内操作菜单的名称以所属文件区分，形如 `Actions for demo.txt`。
List<String> _rowMenuNames(List<String> names) {
  return names
      .where((name) => name.startsWith('Actions for '))
      .toList(growable: false);
}

void main() {
  group('文件管理页语义标签', () {
    testWidgets('有数据状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpFiles(tester, loading: false);

      final names = await _tappableNames(tester);
      // 断言遍历确实覆盖到了页面上的交互组件，避免违规列表为空时形成假通过。
      expect(names, contains('Refresh'));
      expect(names, contains('New'));
      expect(names, contains('Root'));
      expect(names, contains('home'));
      expect(names, contains('Back'));
      expect(names, contains('demo-panel'));
      // 顶栏保留「更多」入口，三个文件行的菜单按文件名区分。
      expect(names.where((name) => name == 'More'), hasLength(1));
      final menuNames = _rowMenuNames(names);
      expect(menuNames, hasLength(3));
      expect(menuNames.toSet(), hasLength(3));
      expect(
        menuNames.toSet(),
        equals(<String>{
          'Actions for logs',
          'Actions for demo.txt',
          'Actions for archive.zip',
        }),
      );
      // 文件行本身是可点击入口，名称来自行内文本。
      expect(names, anyElement(startsWith('logs')));
      expect(names, anyElement(startsWith('demo.txt')));
      expect(names, anyElement(startsWith('archive.zip')));

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });

    testWidgets('加载中状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpFiles(tester, loading: true);

      // 首屏加载时正文被加载指示器占满，页面头部的面包屑与返回上级按钮不参与渲染。
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('demo.txt'), findsNothing);

      final names = await _tappableNames(tester);
      expect(names, contains('Refresh'));
      expect(names, contains('New'));
      expect(names, contains('demo-panel'));

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });
  });

  group('文件管理页触控目标', () {
    testWidgets('有数据状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpFiles(tester, loading: false);

      final names = await _tappableNames(tester);
      expect(names, contains('Refresh'));
      expect(names, contains('New'));
      expect(names, contains('Root'));

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });

    testWidgets('加载中状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpFiles(tester, loading: true);

      final names = await _tappableNames(tester);
      expect(names, contains('Refresh'));
      expect(names, contains('New'));
      expect(names, contains('More'));

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });
  });

  group('文件管理页三断点布局', () {
    const breakpoints = <(String, Size)>[
      ('手机 390x844', Size(390, 844)),
      ('平板 820x1180', Size(820, 1180)),
      ('桌面 1280x800', Size(1280, 800)),
    ];

    for (final (label, size) in breakpoints) {
      testWidgets('$label 无溢出且文件行与关键操作可见', (tester) async {
        await _pumpFiles(tester, loading: false, logicalSize: size);

        expect(tester.takeException(), isNull, reason: '$label 出现布局异常');

        final names = await _tappableNames(tester);

        // 面包屑根入口、刷新与新建在三个断点下都必须可点。
        expect(find.text('Root'), findsOneWidget);
        expect(names, contains('Root'));
        expect(names, contains('home'));
        expect(names, contains('Refresh'));
        expect(names, contains('New'));
        // 手机断点把搜索收进「更多」面板，平板与桌面断点在顶栏单独给出搜索图标。
        if (size.width >= 600) {
          expect(names, contains('Search'));
        }
        // 手机与平板断点由 AppBar 提供返回上级入口，桌面断点改走面包屑。
        if (size.width < 1024) {
          expect(names, contains('Back'));
        }

        // 三行文件在三个断点下都必须参与渲染，并各自保留行内操作菜单。
        expect(find.text('logs'), findsOneWidget);
        expect(find.text('demo.txt'), findsOneWidget);
        expect(find.text('archive.zip'), findsOneWidget);
        expect(names, anyElement(startsWith('demo.txt')));
        expect(names, anyElement(startsWith('archive.zip')));
        expect(names, anyElement(startsWith('logs')));
        // 三个文件行的菜单按文件名区分，同一屏内互不相同。
        expect(names.where((name) => name == 'More'), hasLength(1));
        final menuNames = _rowMenuNames(names);
        expect(menuNames, hasLength(3));
        expect(menuNames.toSet(), hasLength(3));
      });
    }
  });
}
