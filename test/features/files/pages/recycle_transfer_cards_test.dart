import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/services/files/file_recycle_service.dart';
import 'package:onepanel_client/core/services/transfer/transfer_manager.dart';
import 'package:onepanel_client/core/services/transfer/transfer_task.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/data/models/file_models.dart';
import 'package:onepanel_client/features/files/files_provider.dart';
import 'package:onepanel_client/features/files/files_service.dart';
import 'package:onepanel_client/features/files/providers/recycle_bin_provider.dart';
import 'package:onepanel_client/features/files/providers/transfer_manager_provider.dart';
import 'package:onepanel_client/features/files/recycle_bin_page.dart';
import 'package:onepanel_client/features/files/recycle_bin_status_page.dart';
import 'package:onepanel_client/features/files/transfer_manager_page.dart';
import 'package:onepanel_client/features/files/upload_history_page.dart';
import 'package:onepanel_client/features/files/widgets/selection_bar.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/widgets/app_card.dart';
import 'package:onepanel_client/shared/widgets/app_skeleton.dart';
import 'package:onepanel_client/shared/widgets/operations/module_empty_state_widget.dart';
import 'package:onepanel_client/shared/widgets/operations/module_error_state_widget.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';
import 'package:onepanel_client/shared/widgets/status_label_widget.dart';
import 'package:provider/provider.dart';

Widget _wrap(Widget home, {Locale locale = const Locale('en')}) {
  return MaterialApp(
    theme: AppTheme.getLightTheme(),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: locale,
    home: home,
  );
}

void _usePhoneViewport(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.reset);
}

class _FakeFileRecycleService extends FileRecycleService {
  _FakeFileRecycleService({this.files = const <FileInfo>[], this.error});

  final List<FileInfo> files;
  final Object? error;

  @override
  Future<void> ensureServer() async {}

  @override
  Future<List<FileInfo>> searchRecycleBin({
    required String path,
    int page = 1,
    int pageSize = 100,
  }) async {
    if (error != null) {
      throw error!;
    }
    return files;
  }
}

class _PendingFileRecycleService extends FileRecycleService {
  final Completer<List<FileInfo>> completer = Completer<List<FileInfo>>();

  @override
  Future<void> ensureServer() async {}

  @override
  Future<List<FileInfo>> searchRecycleBin({
    required String path,
    int page = 1,
    int pageSize = 100,
  }) {
    return completer.future;
  }
}

final List<FileInfo> _recycleFiles = <FileInfo>[
  FileInfo(
    name: 'old-report.pdf',
    path: '/data/old-report.pdf',
    type: 'file',
    size: 2048,
    modifiedAt: DateTime(2026, 12, 1, 9, 30),
    rName: 'r-old-report',
    from: '/data',
  ),
  FileInfo(
    name: 'archive',
    path: '/data/archive',
    type: 'dir',
    size: 0,
    isDir: true,
    rName: 'r-archive',
    from: '/data',
  ),
];

class _FakeFilesStatusService extends FilesService {
  _FakeFilesStatusService({this.status, this.error});

  final FileRecycleStatus? status;
  final Object? error;
  int calls = 0;

  @override
  Future<FileRecycleStatus> getRecycleBinStatus() async {
    calls += 1;
    if (error != null) {
      throw error!;
    }
    return status ?? const FileRecycleStatus(fileCount: 0, totalSize: 0);
  }
}

class _PendingStatusService extends FilesService {
  final Completer<FileRecycleStatus> completer =
      Completer<FileRecycleStatus>();

  @override
  Future<FileRecycleStatus> getRecycleBinStatus() {
    return completer.future;
  }
}

class _FakeUploadHistoryService extends FilesService {
  _FakeUploadHistoryService({this.files = const <FileInfo>[], this.error});

  final List<FileInfo> files;
  final Object? error;
  final List<({int page, String? search})> requests =
      <({int page, String? search})>[];

  @override
  Future<List<FileInfo>> searchUploadedFiles({
    int page = 1,
    int pageSize = 20,
    String? search,
  }) async {
    requests.add((page: page, search: search));
    if (error != null) {
      throw error!;
    }
    final matched = search == null || search.isEmpty
        ? files
        : files.where((file) => file.name.contains(search)).toList();
    final start = (page - 1) * pageSize;
    if (start >= matched.length) {
      return const <FileInfo>[];
    }
    final end =
        start + pageSize < matched.length ? start + pageSize : matched.length;
    return matched.sublist(start, end);
  }
}

class _PendingUploadHistoryService extends FilesService {
  final Completer<List<FileInfo>> completer = Completer<List<FileInfo>>();

  @override
  Future<List<FileInfo>> searchUploadedFiles({
    int page = 1,
    int pageSize = 20,
    String? search,
  }) {
    return completer.future;
  }
}

FileInfo _uploadedFile(String name) {
  return FileInfo(
    name: name,
    path: '/backups/$name',
    type: 'file',
    size: 1610612736,
  );
}

Widget _wrapUploadHistory(FilesProvider provider) {
  return _wrap(
    ChangeNotifierProvider<FilesProvider>.value(
      value: provider,
      child: const UploadHistoryPage(),
    ),
  );
}

DownloadTask _downloadTask({
  required DownloadTaskStatus status,
  int progress = 42,
  String filename = 'ubuntu.iso',
}) {
  return DownloadTask(
    taskId: 'download-1',
    status: status,
    progress: progress,
    url: 'https://example.com/files/$filename',
    filename: filename,
    savedDir: '/storage/emulated/0/Download',
    timeCreated: 1,
    allowCellular: true,
  );
}

Future<void> _pumpDownloadTile(
  WidgetTester tester,
  DownloadTaskTile tile,
) async {
  final provider = TransferManagerProvider(
    loadTasksOverride: () async => const <DownloadTask>[],
  );
  addTearDown(provider.dispose);
  await tester.pumpWidget(
    _wrap(
      ChangeNotifierProvider<TransferManagerProvider>.value(
        value: provider,
        child: Scaffold(body: ListView(children: <Widget>[tile])),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _pumpUploadTile(WidgetTester tester, UploadTaskTile tile) async {
  await tester.pumpWidget(
    _wrap(
      ChangeNotifierProvider<TransferManager>.value(
        value: TransferManager(),
        child: Scaffold(body: ListView(children: <Widget>[tile])),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('回收站列表卡', () {
    testWidgets('首屏加载展示骨架屏', (tester) async {
      final service = _PendingFileRecycleService();
      final provider = RecycleBinProvider(service: service);
      addTearDown(provider.dispose);
      final initFuture = provider.initialize();

      await tester.pumpWidget(_wrap(RecycleBinPage(provider: provider)));
      await tester.pump();

      expect(find.byType(AppSkeletonList), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      service.completer.complete(const <FileInfo>[]);
      await initFuture;
      await tester.pumpAndSettle();

      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('空列表使用标准空态组件', (tester) async {
      final provider = RecycleBinProvider(
        service: _FakeFileRecycleService(),
      );
      addTearDown(provider.dispose);
      await provider.initialize();

      await tester.pumpWidget(_wrap(RecycleBinPage(provider: provider)));
      await tester.pump();

      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(find.text('Recycle bin is empty'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('搜索无结果保留未找到文件文案', (tester) async {
      final provider = RecycleBinProvider(
        service: _FakeFileRecycleService(files: _recycleFiles),
      );
      addTearDown(provider.dispose);
      await provider.initialize();

      await tester.pumpWidget(_wrap(RecycleBinPage(provider: provider)));
      await tester.pump();
      expect(find.byType(AppCard), findsNWidgets(2));

      await tester.enterText(find.byType(TextField), 'missing');
      await tester.pump();

      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(find.text('No files found'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('加载失败使用标准错误态组件', (tester) async {
      final provider = RecycleBinProvider(
        service: _FakeFileRecycleService(
          error: Exception('recycle-bin-load-failed'),
        ),
      );
      addTearDown(provider.dispose);
      await provider.initialize();

      await tester.pumpWidget(_wrap(RecycleBinPage(provider: provider)));
      await tester.pump();

      expect(find.byType(ModuleErrorStateWidget), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('条目用 AppCard 渲染并带行标识菜单与选中态', (tester) async {
      _usePhoneViewport(tester);
      final provider = RecycleBinProvider(
        service: _FakeFileRecycleService(files: _recycleFiles),
      );
      addTearDown(provider.dispose);
      await provider.initialize();

      await tester.pumpWidget(_wrap(RecycleBinPage(provider: provider)));
      await tester.pump();

      expect(find.byType(AppCard), findsNWidgets(2));
      expect(find.byType(Card), findsNWidgets(2), reason: '卡片只由 AppCard 提供');
      expect(find.byType(SectionEntryIconBadge), findsNWidgets(2));
      expect(find.text('old-report.pdf'), findsOneWidget);
      expect(
        find.textContaining('Original path: /data/old-report.pdf'),
        findsOneWidget,
      );
      expect(find.textContaining('2026-12-01 09:30'), findsOneWidget);
      expect(find.byTooltip('Actions for old-report.pdf'), findsOneWidget);
      expect(find.byTooltip('Actions for archive'), findsOneWidget);

      await tester.tap(find.byTooltip('Actions for old-report.pdf'));
      await tester.pumpAndSettle();
      expect(find.text('Restore'), findsOneWidget);
      expect(find.text('Delete Permanently'), findsOneWidget);
      await tester.tapAt(const Offset(380, 820));
      await tester.pumpAndSettle();

      await tester.longPress(find.text('old-report.pdf'));
      await tester.pump();
      expect(provider.selectedIds, contains('r-old-report'));
      expect(find.byType(SelectionBar), findsOneWidget);
      final colorScheme = Theme.of(
        tester.element(find.text('old-report.pdf')),
      ).colorScheme;
      final selectedCard = tester.widget<AppCard>(
        find.ancestor(
          of: find.text('old-report.pdf'),
          matching: find.byType(AppCard),
        ),
      );
      expect(selectedCard.backgroundColor, colorScheme.primaryContainer);

      await tester.tap(find.text('old-report.pdf'));
      await tester.pump();
      expect(provider.selectedIds, isEmpty);
      expect(find.byType(SelectionBar), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('回收站状态卡', () {
    testWidgets('加载中展示骨架屏', (tester) async {
      final service = _PendingStatusService();
      await tester.pumpWidget(_wrap(RecycleBinStatusPage(service: service)));
      await tester.pump();

      expect(find.byType(AppSkeletonList), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);

      service.completer.complete(
        const FileRecycleStatus(status: 'Enable', fileCount: 1, totalSize: 0),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AppCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('启用状态用 AppCard 与本地化文案', (tester) async {
      final service = _FakeFilesStatusService(
        status: const FileRecycleStatus(
          status: 'Enable',
          fileCount: 2,
          totalSize: 2048,
        ),
      );
      await tester.pumpWidget(
        _wrap(
          RecycleBinStatusPage(service: service),
          locale: const Locale('zh'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AppCard), findsOneWidget);
      expect(find.byType(Card), findsOneWidget, reason: '卡片只由 AppCard 提供');
      final badge = tester.widget<SectionEntryIconBadge>(
        find.byType(SectionEntryIconBadge),
      );
      expect(badge.icon, Icons.delete_outline);
      expect(badge.color, AppDesignTokens.success);
      expect(find.text('回收站'), findsOneWidget);
      expect(find.text('状态: 启用 · 大小: 2.0 KB'), findsOneWidget);
      final label = tester.widget<StatusLabelWidget>(
        find.byType(StatusLabelWidget),
      );
      expect(label.label, '启用');
      expect(label.color, AppDesignTokens.success);
      expect(tester.takeException(), isNull);
    });

    testWidgets('禁用状态展示本地化停用标签', (tester) async {
      final service = _FakeFilesStatusService(
        status: const FileRecycleStatus(
          status: 'Disable',
          fileCount: 0,
          totalSize: 1048576,
        ),
      );
      await tester.pumpWidget(
        _wrap(
          RecycleBinStatusPage(service: service),
          locale: const Locale('zh'),
        ),
      );
      await tester.pumpAndSettle();

      final badge = tester.widget<SectionEntryIconBadge>(
        find.byType(SectionEntryIconBadge),
      );
      expect(badge.icon, Icons.delete_forever_outlined);
      expect(badge.color, isNull);
      expect(find.text('状态: 禁用 · 大小: 1.0 MB'), findsOneWidget);
      final label = tester.widget<StatusLabelWidget>(
        find.byType(StatusLabelWidget),
      );
      expect(label.label, '禁用');
      expect(tester.takeException(), isNull);
    });

    testWidgets('加载失败使用标准错误态组件并可重试', (tester) async {
      final service = _FakeFilesStatusService(
        error: Exception('recycle-status-failed'),
      );
      await tester.pumpWidget(_wrap(RecycleBinStatusPage(service: service)));
      await tester.pumpAndSettle();

      expect(find.byType(ModuleErrorStateWidget), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(service.calls, 2);
      expect(find.byType(ModuleErrorStateWidget), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('上传历史卡', () {
    testWidgets('首屏加载展示骨架屏', (tester) async {
      final service = _PendingUploadHistoryService();
      final provider = FilesProvider(service: service);
      addTearDown(provider.dispose);

      await tester.pumpWidget(_wrapUploadHistory(provider));
      await tester.pump();

      expect(find.byType(AppSkeletonList), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);

      service.completer.complete(<FileInfo>[_uploadedFile('first.bin')]);
      await tester.pumpAndSettle();

      expect(find.byType(AppCard), findsOneWidget);
      expect(find.text('first.bin'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('条目用 AppCard 渲染文件名、路径与大小', (tester) async {
      final service = _FakeUploadHistoryService(
        files: <FileInfo>[_uploadedFile('backup.tar.gz')],
      );
      final provider = FilesProvider(service: service);
      addTearDown(provider.dispose);

      await tester.pumpWidget(_wrapUploadHistory(provider));
      await tester.pumpAndSettle();

      expect(find.byType(AppCard), findsOneWidget);
      expect(find.byType(Card), findsOneWidget, reason: '卡片只由 AppCard 提供');
      expect(find.byType(SectionEntryIconBadge), findsOneWidget);
      expect(find.text('backup.tar.gz'), findsOneWidget);
      expect(find.text('/backups/backup.tar.gz'), findsOneWidget);
      expect(find.text('1.50 GB'), findsOneWidget);
      expect(service.requests, hasLength(1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('空列表使用标准空态组件', (tester) async {
      final service = _FakeUploadHistoryService();
      final provider = FilesProvider(service: service);
      addTearDown(provider.dispose);

      await tester.pumpWidget(_wrapUploadHistory(provider));
      await tester.pumpAndSettle();

      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(find.text('No data'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('加载失败使用标准错误态组件', (tester) async {
      final service = _FakeUploadHistoryService(
        error: Exception('upload-history-failed'),
      );
      final provider = FilesProvider(service: service);
      addTearDown(provider.dispose);

      await tester.pumpWidget(_wrapUploadHistory(provider));
      await tester.pumpAndSettle();

      expect(find.byType(ModuleErrorStateWidget), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('保留搜索触发并刷新结果', (tester) async {
      final service = _FakeUploadHistoryService(
        files: <FileInfo>[
          _uploadedFile('first.bin'),
          _uploadedFile('report.pdf'),
        ],
      );
      final provider = FilesProvider(service: service);
      addTearDown(provider.dispose);

      await tester.pumpWidget(_wrapUploadHistory(provider));
      await tester.pumpAndSettle();
      expect(find.byType(AppCard), findsNWidgets(2));

      await tester.enterText(find.byType(TextField), 'report');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(service.requests.last, (page: 1, search: 'report'));
      expect(find.byType(AppCard), findsOneWidget);
      expect(find.text('report.pdf'), findsOneWidget);
      expect(find.text('first.bin'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('滚动到底部加载下一页', (tester) async {
      final files = List<FileInfo>.generate(
        21,
        (index) => _uploadedFile(
          'file-${index.toString().padLeft(2, '0')}.bin',
        ),
      );
      final service = _FakeUploadHistoryService(files: files);
      final provider = FilesProvider(service: service);
      addTearDown(provider.dispose);

      await tester.pumpWidget(_wrapUploadHistory(provider));
      await tester.pumpAndSettle();
      expect(service.requests, hasLength(1));
      expect(service.requests.first, (page: 1, search: null));

      await tester.drag(find.byType(ListView), const Offset(0, -4000));
      await tester.pumpAndSettle();

      expect(service.requests, hasLength(2));
      expect(service.requests.last, (page: 2, search: null));
      expect(find.text('file-20.bin'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('传输任务卡', () {
    testWidgets('下载任务卡用 AppCard 展示状态徽标、进度与操作', (tester) async {
      _usePhoneViewport(tester);
      await _pumpDownloadTile(
        tester,
        DownloadTaskTile(
          task: _downloadTask(status: DownloadTaskStatus.running),
          onRefresh: () {},
        ),
      );

      expect(find.byType(AppCard), findsOneWidget);
      expect(find.byType(Card), findsOneWidget, reason: '卡片只由 AppCard 提供');
      final badge = tester.widget<SectionEntryIconBadge>(
        find.byType(SectionEntryIconBadge),
      );
      expect(badge.icon, Icons.download);
      expect(
        badge.color,
        Theme.of(tester.element(find.byType(AppCard))).colorScheme.primary,
      );
      expect(find.text('ubuntu.iso'), findsOneWidget);
      expect(find.text('Download'), findsOneWidget);
      expect(find.text('Running'), findsNWidgets(2));
      expect(find.text('42%'), findsOneWidget);
      final label = tester.widget<StatusLabelWidget>(
        find.byType(StatusLabelWidget),
      );
      expect(label.label, 'Running');
      expect(find.text('Pause'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('下载完成任务卡保留打开文件与更多菜单', (tester) async {
      _usePhoneViewport(tester);
      await _pumpDownloadTile(
        tester,
        DownloadTaskTile(
          task: _downloadTask(
            status: DownloadTaskStatus.complete,
            progress: 100,
          ),
          onRefresh: () {},
        ),
      );

      expect(find.text('Completed'), findsNWidgets(2));
      expect(find.text('Open File'), findsOneWidget);
      expect(find.text('More'), findsOneWidget);

      await tester.tap(find.text('More'));
      await tester.pumpAndSettle();

      expect(find.text('Open File'), findsNWidgets(2));
      expect(find.text('Open Downloads'), findsOneWidget);
      expect(find.text('Copy Path'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Open Downloads'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('上传任务卡用 AppCard 展示大小、状态与操作', (tester) async {
      _usePhoneViewport(tester);
      await _pumpUploadTile(
        tester,
        UploadTaskTile(
          task: TransferTask(
            id: 'upload-running',
            path: '/local/archive.zip',
            fileName: 'archive.zip',
            totalSize: 1610612736,
            transferredSize: 536870912,
            type: TransferType.upload,
            status: TransferStatus.running,
            createdAt: DateTime(2026, 12, 15, 9),
          ),
        ),
      );

      expect(find.byType(AppCard), findsOneWidget);
      expect(find.byType(Card), findsOneWidget, reason: '卡片只由 AppCard 提供');
      final badge = tester.widget<SectionEntryIconBadge>(
        find.byType(SectionEntryIconBadge),
      );
      expect(badge.icon, Icons.upload_file);
      expect(find.text('archive.zip'), findsOneWidget);
      expect(find.text('1.5 GB'), findsOneWidget);
      expect(find.text('Running'), findsNWidgets(2));
      expect(find.text('33.3%'), findsOneWidget);
      final label = tester.widget<StatusLabelWidget>(
        find.byType(StatusLabelWidget),
      );
      expect(label.label, 'Running');
      expect(find.text('Pause'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('上传失败任务卡保留错误文案与继续操作', (tester) async {
      _usePhoneViewport(tester);
      await _pumpUploadTile(
        tester,
        UploadTaskTile(
          task: TransferTask(
            id: 'upload-failed',
            path: '/local/broken.iso',
            fileName: 'broken.iso',
            totalSize: 1048576,
            type: TransferType.upload,
            status: TransferStatus.failed,
            error: 'disk full',
            createdAt: DateTime(2026, 12, 15, 9),
          ),
        ),
      );

      expect(find.byType(AppCard), findsOneWidget);
      expect(find.text('Failed'), findsNWidgets(2));
      expect(find.text('disk full'), findsOneWidget);
      expect(find.text('Resume'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
