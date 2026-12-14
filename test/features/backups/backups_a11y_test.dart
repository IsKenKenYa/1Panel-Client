import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/platform/platform_capabilities.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/data/models/backup_account_models.dart';
import 'package:onepanel_client/features/backups/models/backup_record_list_item.dart';
import 'package:onepanel_client/features/backups/models/backup_records_args.dart';
import 'package:onepanel_client/features/backups/pages/backup_accounts_page.dart';
import 'package:onepanel_client/features/backups/pages/backup_records_page.dart';
import 'package:onepanel_client/features/backups/providers/backup_accounts_provider.dart';
import 'package:onepanel_client/features/backups/providers/backup_records_provider.dart';
import 'package:onepanel_client/features/backups/services/backup_account_service.dart';
import 'package:onepanel_client/features/backups/services/backup_record_service.dart';
import 'package:onepanel_client/features/backups/widgets/backup_account_card_widget.dart';
import 'package:onepanel_client/features/backups/widgets/backup_record_card_widget.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:provider/provider.dart';

import '../../support/a11y/page_a11y_probe.dart';

/// 备份账户列表的固定快照。
///
/// 覆盖三种卡片形态：可编辑并带「刷新令牌」菜单项的 OneDrive 账户、只读的 LOCAL
/// 账户（没有菜单入口），以及带 bucket 与 endpoint 的 S3 账户。三种形态让卡片上的
/// 全部行内操作与菜单分支都参与渲染。
final List<BackupAccountInfo> _fixtureAccounts = [
  BackupAccountInfo(
    id: 1,
    name: 'backup-s3',
    type: 'S3',
    isPublic: false,
    bucket: 'demo-bucket',
    backupPath: '/1panel/backup',
    varsJson: const <String, dynamic>{'endpoint': 's3.example.com'},
  ),
  BackupAccountInfo(
    id: 2,
    name: 'backup-onedrive',
    type: 'OneDrive',
    isPublic: true,
    backupPath: '/onedrive',
  ),
  BackupAccountInfo(
    id: 3,
    name: 'localhost',
    type: 'LOCAL',
    backupPath: '/opt/1panel/backup',
  ),
];

/// 备份记录列表的固定快照，覆盖成功与失败两种状态、带备注与不带备注两种卡片。
final List<BackupRecordListItem> _fixtureRecords = [
  BackupRecordListItem(
    record: const BackupRecord(
      id: 1,
      name: 'app',
      type: 'app',
      accountType: 'S3',
      accountName: 'backup-s3',
      downloadAccountID: 1,
      fileDir: '/1panel/backup/app',
      fileName: 'app_20261214_030000.tar.gz',
      size: 1048576,
      status: 'Success',
      description: 'nightly backup',
    ),
    size: 1048576,
  ),
  BackupRecordListItem(
    record: const BackupRecord(
      id: 2,
      name: 'app',
      type: 'app',
      accountType: 'S3',
      accountName: 'backup-s3',
      downloadAccountID: 1,
      fileDir: '/1panel/backup/app',
      fileName: 'app_20261213_030000.tar.gz',
      size: 2097152,
      status: 'Failed',
    ),
    size: 2097152,
  ),
];

/// 为备份账户列表提供固定数据的服务替身。
class _FixtureBackupAccountService extends BackupAccountService {
  @override
  Future<List<BackupAccountInfo>> searchAccounts({
    String? keyword,
    String? type,
    bool forceRefresh = false,
  }) async {
    return _fixtureAccounts;
  }
}

/// 请求一直未返回的服务替身，用于渲染「加载中」状态。
class _PendingBackupAccountService extends BackupAccountService {
  final Completer<List<BackupAccountInfo>> _pending =
      Completer<List<BackupAccountInfo>>();

  @override
  Future<List<BackupAccountInfo>> searchAccounts({
    String? keyword,
    String? type,
    bool forceRefresh = false,
  }) {
    return _pending.future;
  }
}

/// 为备份记录列表提供固定数据的服务替身。
class _FixtureBackupRecordService extends BackupRecordService {
  @override
  Future<List<BackupRecordListItem>> loadRecords({
    BackupRecordsArgs? args,
    String type = 'app',
    String name = '',
    String detailName = '',
    bool forceRefresh = false,
  }) async {
    return _fixtureRecords;
  }
}

/// 请求一直未返回的服务替身，用于渲染「加载中」状态。
class _PendingBackupRecordService extends BackupRecordService {
  final Completer<List<BackupRecordListItem>> _pending =
      Completer<List<BackupRecordListItem>>();

  @override
  Future<List<BackupRecordListItem>> loadRecords({
    BackupRecordsArgs? args,
    String type = 'app',
    String name = '',
    String detailName = '',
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

/// 渲染整页备份中心。
///
/// [loading] 为真时渲染请求未返回的「加载中」状态。[logicalSize] 默认取手机宽度配
/// 足够高的视口：语义树会裁掉滚动视口以外的节点，视口太矮时列表后段的账户卡根本
/// 不会进入检查范围。
Future<void> _pumpAccounts(
  WidgetTester tester, {
  required bool loading,
  Size logicalSize = const Size(390, 1600),
  TargetPlatform platform = TargetPlatform.macOS,
}) async {
  PlatformCapabilities.setTargetPlatformForTest(platform);
  addTearDown(() => PlatformCapabilities.setTargetPlatformForTest(null));

  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.reset);

  final BackupAccountService service = loading
      ? _PendingBackupAccountService()
      : _FixtureBackupAccountService();

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<CurrentServerController>.value(
          value: _ActiveServerController(),
        ),
        ChangeNotifierProvider<BackupAccountsProvider>(
          create: (_) => BackupAccountsProvider(service: service),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.getLightTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: const BackupAccountsPage(),
      ),
    ),
  );
  // 列表在首帧后的回调里发起加载；加载占位是持续动画的骨架屏，等待全部动画稳定会
  // 一直等到超时，这里只推进到数据返回并完成重建。
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump();
}

/// 渲染整页备份记录。
Future<void> _pumpRecords(
  WidgetTester tester, {
  required bool loading,
  Size logicalSize = const Size(390, 1600),
  TargetPlatform platform = TargetPlatform.macOS,
}) async {
  PlatformCapabilities.setTargetPlatformForTest(platform);
  addTearDown(() => PlatformCapabilities.setTargetPlatformForTest(null));

  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.reset);

  final BackupRecordService service = loading
      ? _PendingBackupRecordService()
      : _FixtureBackupRecordService();

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<CurrentServerController>.value(
          value: _ActiveServerController(),
        ),
        ChangeNotifierProvider<BackupRecordsProvider>(
          create: (_) => BackupRecordsProvider(service: service),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.getLightTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: const BackupRecordsPage(),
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

/// 行内操作菜单的名称以所属账户区分，形如 `Actions for backup-s3`。
List<String> _rowMenuNames(List<String> names) {
  return names
      .where((name) => name.startsWith('Actions for '))
      .toList(growable: false);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('备份账户页语义标签', () {
    testWidgets('有数据状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpAccounts(tester, loading: false);

      final names = await _tappableNames(tester);
      // 断言遍历确实覆盖到了页面上的交互组件与账户卡，避免违规列表为空时形成假通过。
      expect(names, contains('Refresh'), reason: names.join('\n'));
      expect(names, contains('demo-panel'), reason: names.join('\n'));
      expect(names, contains('Create'), reason: names.join('\n'));
      expect(names, contains('Backup Records'), reason: names.join('\n'));
      expect(names, contains('Backup Recover'), reason: names.join('\n'));
      expect(find.byType(BackupAccountCardWidget), findsNWidgets(3));
      // 只有可编辑的账户带行内操作菜单入口，只读的 LOCAL 账户没有。
      expect(
        find.descendant(
          of: find.byType(BackupAccountCardWidget),
          matching: find.byTooltip('Actions for backup-s3'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(BackupAccountCardWidget),
          matching: find.byTooltip('Actions for backup-onedrive'),
        ),
        findsOneWidget,
      );
      final menuNames = _rowMenuNames(names);
      expect(menuNames, hasLength(2), reason: names.join('\n'));
      expect(
        menuNames.toSet(),
        equals(<String>{
          'Actions for backup-s3',
          'Actions for backup-onedrive',
        }),
      );
      // 每张账户卡都给出连通性测试与文件浏览两个行内操作。
      expect(names, contains('Test connection'), reason: names.join('\n'));
      expect(names, contains('Browse files'), reason: names.join('\n'));

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });

    testWidgets('加载中状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpAccounts(tester, loading: true);

      // 首屏加载时列表正文被骨架屏占满，账户卡不参与渲染。
      expect(find.byType(BackupAccountCardWidget), findsNothing);

      final names = await _tappableNames(tester);
      expect(names, contains('Create'), reason: names.join('\n'));
      expect(names, contains('Backup Records'), reason: names.join('\n'));
      expect(names, contains('Backup Recover'), reason: names.join('\n'));
      expect(names, contains('demo-panel'), reason: names.join('\n'));

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });
  });

  group('备份记录页语义标签', () {
    testWidgets('有数据状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpRecords(tester, loading: false);

      final names = await _tappableNames(tester);
      expect(names, contains('Backup now'), reason: names.join('\n'));
      expect(names, contains('Filter'), reason: names.join('\n'));
      expect(names, contains('Refresh'), reason: names.join('\n'));
      expect(names, contains('demo-panel'), reason: names.join('\n'));
      expect(find.byType(BackupRecordCardWidget), findsNWidgets(2));
      // 每条记录都给出下载、恢复、编辑备注与删除四个行内操作。
      expect(names, contains('Download'), reason: names.join('\n'));
      expect(names, contains('Recover'), reason: names.join('\n'));
      expect(names, contains('Edit note'), reason: names.join('\n'));
      expect(names, contains('Delete'), reason: names.join('\n'));

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });

    testWidgets('加载中状态没有可点击节点缺少语义标签', (tester) async {
      await _pumpRecords(tester, loading: true);

      expect(find.byType(BackupRecordCardWidget), findsNothing);

      final names = await _tappableNames(tester);
      expect(names, contains('Backup now'), reason: names.join('\n'));
      expect(names, contains('Filter'), reason: names.join('\n'));
      expect(names, contains('demo-panel'), reason: names.join('\n'));

      final unlabeled = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kUnlabeledViolationKind,
      );

      expect(unlabeled, isEmpty, reason: unlabeled.join('\n'));
    });
  });

  group('备份账户页触控目标', () {
    testWidgets('有数据状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpAccounts(tester, loading: false);

      final names = await _tappableNames(tester);
      expect(names, contains('Create'), reason: names.join('\n'));
      expect(names, contains('Refresh'), reason: names.join('\n'));
      expect(names, contains('Test connection'), reason: names.join('\n'));
      expect(names, contains('Browse files'), reason: names.join('\n'));
      final menuNames = _rowMenuNames(names);
      expect(menuNames, hasLength(2), reason: names.join('\n'));
      expect(menuNames.toSet(), hasLength(2));

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });

    testWidgets('加载中状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpAccounts(tester, loading: true);

      final names = await _tappableNames(tester);
      expect(names, contains('Create'), reason: names.join('\n'));
      expect(names, contains('Backup Records'), reason: names.join('\n'));

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });
  });

  group('备份记录页触控目标', () {
    testWidgets('有数据状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpRecords(tester, loading: false);

      final names = await _tappableNames(tester);
      expect(names, contains('Backup now'), reason: names.join('\n'));
      expect(names, contains('Filter'), reason: names.join('\n'));
      expect(names, contains('Download'), reason: names.join('\n'));
      expect(names, contains('Recover'), reason: names.join('\n'));
      expect(names, contains('Edit note'), reason: names.join('\n'));
      expect(names, contains('Delete'), reason: names.join('\n'));

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });

    testWidgets('加载中状态可点击节点不小于 48x48 逻辑像素', (tester) async {
      await _pumpRecords(tester, loading: true);

      final names = await _tappableNames(tester);
      expect(names, contains('Backup now'), reason: names.join('\n'));
      expect(names, contains('Filter'), reason: names.join('\n'));

      final tooSmall = _violationsOfKind(
        await collectTappableA11yViolations(tester),
        kSmallTapTargetViolationKind,
      );

      expect(tooSmall, isEmpty, reason: tooSmall.join('\n'));
    });
  });

  group('备份页三断点布局', () {
    // 移动宿主在 820 落到平板规则，桌面宿主在 1280 落到桌面规则，三个断点各覆盖一套布局。
    const breakpoints = <(String, Size, TargetPlatform)>[
      ('手机 390x844', Size(390, 844), TargetPlatform.android),
      ('平板 820x1180', Size(820, 1180), TargetPlatform.android),
      ('桌面 1280x800', Size(1280, 800), TargetPlatform.macOS),
    ];

    for (final (label, size, platform) in breakpoints) {
      testWidgets('$label 备份账户页无溢出且关键操作可见', (tester) async {
        await _pumpAccounts(
          tester,
          loading: false,
          logicalSize: size,
          platform: platform,
        );

        expect(tester.takeException(), isNull, reason: '$label 出现布局异常');

        // 账户页顶栏的操作与搜索区在三个断点下都必须可点。
        final names = await _tappableNames(tester);
        expect(names, contains('Create'), reason: names.join('\n'));
        expect(names, contains('Refresh'), reason: names.join('\n'));
        expect(names, contains('demo-panel'), reason: names.join('\n'));
        expect(names, contains('Backup Records'), reason: names.join('\n'));
        expect(names, contains('Backup Recover'), reason: names.join('\n'));

        // 首张账户卡与其全部行内操作在三个断点下都必须命中。
        expect(find.byType(BackupAccountCardWidget), findsWidgets);
        expect(find.text('backup-s3'), findsOneWidget);
        expect(names, contains('Actions for backup-s3'),
            reason: names.join('\n'));
        final menuNames = _rowMenuNames(names);
        expect(menuNames, isNotEmpty, reason: names.join('\n'));
        expect(menuNames.toSet(), hasLength(menuNames.length));
        expect(names, contains('Test connection'), reason: names.join('\n'));
        expect(names, contains('Browse files'), reason: names.join('\n'));

        // 列表可滚动：把末尾的只读账户卡滚进视口后，卡片与行内操作同样必须命中。
        await tester.drag(
          find.byType(BackupAccountCardWidget).first,
          const Offset(0, -600),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: '$label 滚动后出现布局异常');

        expect(find.text('localhost'), findsOneWidget);
        final scrolledNames = await _tappableNames(tester);
        expect(scrolledNames, contains('Test connection'),
            reason: scrolledNames.join('\n'));
        expect(scrolledNames, contains('Browse files'),
            reason: scrolledNames.join('\n'));

        final tooSmall = _violationsOfKind(
          await collectTappableA11yViolations(tester),
          kSmallTapTargetViolationKind,
        );
        expect(tooSmall, isEmpty,
            reason: '$label 滚动后触控目标过小\n${tooSmall.join('\n')}');
      });

      testWidgets('$label 备份记录页无溢出且关键操作可见', (tester) async {
        await _pumpRecords(
          tester,
          loading: false,
          logicalSize: size,
          platform: platform,
        );

        expect(tester.takeException(), isNull, reason: '$label 出现布局异常');

        // 记录页顶栏的三个操作在三个断点下都必须可点。
        final names = await _tappableNames(tester);
        expect(names, contains('Backup now'), reason: names.join('\n'));
        expect(names, contains('Filter'), reason: names.join('\n'));
        expect(names, contains('Refresh'), reason: names.join('\n'));
        expect(names, contains('demo-panel'), reason: names.join('\n'));

        // 首条记录卡与其全部行内操作在三个断点下都必须命中。
        expect(find.byType(BackupRecordCardWidget), findsWidgets);
        expect(find.text('app_20261214_030000.tar.gz'), findsOneWidget);
        expect(names, contains('Download'), reason: names.join('\n'));
        expect(names, contains('Recover'), reason: names.join('\n'));
        expect(names, contains('Edit note'), reason: names.join('\n'));
        expect(names, contains('Delete'), reason: names.join('\n'));

        // 列表可滚动：把末尾的记录卡滚进视口后，行内操作同样必须命中。
        await tester.drag(
          find.byType(BackupRecordCardWidget).first,
          const Offset(0, -400),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: '$label 滚动后出现布局异常');

        expect(find.text('app_20261213_030000.tar.gz'), findsOneWidget);
        final scrolledNames = await _tappableNames(tester);
        expect(scrolledNames, contains('Download'),
            reason: scrolledNames.join('\n'));
        expect(scrolledNames, contains('Recover'),
            reason: scrolledNames.join('\n'));
        expect(scrolledNames, contains('Edit note'),
            reason: scrolledNames.join('\n'));
        expect(scrolledNames, contains('Delete'),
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
