import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/services/files/file_transfer_service.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/data/models/file_models.dart';
import 'package:onepanel_client/features/files/favorites_page.dart';
import 'package:onepanel_client/features/files/file_history_page.dart';
import 'package:onepanel_client/features/files/file_share_page.dart';
import 'package:onepanel_client/features/files/files_provider.dart';
import 'package:onepanel_client/features/files/files_service.dart';
import 'package:onepanel_client/features/files/mounts_page.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/widgets/app_card.dart';
import 'package:onepanel_client/shared/widgets/app_skeleton.dart';
import 'package:onepanel_client/shared/widgets/operations/module_empty_state_widget.dart';
import 'package:onepanel_client/shared/widgets/operations/module_error_state_widget.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';
import 'package:provider/provider.dart';

/// 收藏页数据替身：提供固定的收藏条目、错误与挂起状态。
class _FavoritesService extends FilesService {
  _FavoritesService({
    this.favorites = const <FileInfo>[],
    this.fail = false,
    this.pending,
  });

  final List<FileInfo> favorites;
  bool fail;
  final Completer<List<FileInfo>>? pending;
  final List<String> unfavoritedPaths = <String>[];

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
  Future<List<FileInfo>> searchFavoriteFiles({
    required String path,
    int page = 1,
    int pageSize = 100,
  }) async {
    if (pending != null) {
      return pending!.future;
    }
    if (fail) {
      throw Exception('favorites-load-failed');
    }
    return List<FileInfo>.of(favorites);
  }

  @override
  Future<void> unfavoriteFile(String path) async {
    unfavoritedPaths.add(path);
  }
}

/// 分享页数据替身：提供固定的分享列表、错误与挂起状态。
class _ShareService extends FileTransferService {
  _ShareService({
    this.shares = const <Map<String, dynamic>>[],
    this.fail = false,
    this.pending,
    this.deletePending,
  });

  final List<Map<String, dynamic>> shares;
  bool fail;
  final Completer<List<Map<String, dynamic>>>? pending;
  final Completer<void>? deletePending;
  int searchCount = 0;

  @override
  Future<List<Map<String, dynamic>>> searchShares() async {
    searchCount++;
    if (pending != null) {
      return pending!.future;
    }
    if (fail) {
      throw Exception('shares-load-failed');
    }
    return shares;
  }

  @override
  Future<void> deleteShare(String path) async {
    if (deletePending != null) {
      await deletePending!.future;
    }
  }
}

/// 历史页数据替身：提供固定的历史条目、错误与挂起状态。
class _HistoryService extends FileTransferService {
  _HistoryService({
    this.history = const <Map<String, dynamic>>[],
    this.fail = false,
    this.pending,
    this.deletePending,
  });

  final List<Map<String, dynamic>> history;
  bool fail;
  final Completer<List<dynamic>>? pending;
  final Completer<void>? deletePending;
  int searchCount = 0;

  @override
  Future<List<dynamic>> searchHistoryByRequest(
    Map<String, dynamic> request,
  ) async {
    searchCount++;
    if (pending != null) {
      return pending!.future;
    }
    if (fail) {
      throw Exception('history-load-failed');
    }
    return history;
  }

  @override
  Future<void> deleteHistoryByRequest(Map<String, dynamic> request) async {
    if (deletePending != null) {
      await deletePending!.future;
    }
  }
}

/// 挂载页数据替身：提供固定的挂载点、错误与挂起状态。
class _MountsService extends FilesService {
  _MountsService({
    this.mounts = const <FileMountInfo>[],
    this.fail = false,
    this.pending,
  });

  final List<FileMountInfo> mounts;
  bool fail;
  final Completer<List<FileMountInfo>>? pending;

  @override
  Future<List<FileMountInfo>> getMountInfo() async {
    if (pending != null) {
      return pending!.future;
    }
    if (fail) {
      throw Exception('mounts-load-failed');
    }
    return mounts;
  }
}

const List<FileInfo> _favoriteFiles = <FileInfo>[
  FileInfo(
    name: 'logs',
    path: '/home/logs',
    type: 'dir',
    size: 0,
    isDir: true,
  ),
  FileInfo(
    name: 'report.pdf',
    path: '/home/report.pdf',
    type: 'file',
    size: 2048,
    mimeType: 'application/pdf',
  ),
];

const List<Map<String, dynamic>> _shareEntries = <Map<String, dynamic>>[
  <String, dynamic>{'name': 'docs', 'path': '/home/docs'},
  <String, dynamic>{'name': 'report.pdf', 'path': '/home/report.pdf'},
];

const List<Map<String, dynamic>> _historyEntries = <Map<String, dynamic>>[
  <String, dynamic>{
    'id': 1,
    'time': '2026-12-14 10:00:00',
    'size': '2.0 KB',
  },
  <String, dynamic>{
    'id': 2,
    'time': '2026-12-15 11:30:00',
    'size': '4.0 KB',
  },
];

const int _gib = 1024 * 1024 * 1024;

const List<FileMountInfo> _mountEntries = <FileMountInfo>[
  FileMountInfo(
    device: '/dev/sda1',
    mountPoint: '/',
    fsType: 'ext4',
    total: 100 * _gib,
    used: 40 * _gib,
    available: 60 * _gib,
  ),
];

Future<void> _pumpPage(
  WidgetTester tester,
  Widget page, {
  bool settle = true,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.getLightTheme(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: page,
    ),
  );
  await tester.pump();
  if (settle) {
    await tester.pumpAndSettle();
  }
}

void main() {
  group('收藏页列表卡', () {
    testWidgets('加载中显示骨架屏', (tester) async {
      final pending = Completer<List<FileInfo>>();
      await _pumpPage(
        tester,
        FavoritesPage(service: _FavoritesService(pending: pending)),
        settle: false,
      );

      expect(find.byType(AppSkeletonList), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('有数据时条目用 AppCard 渲染并保留星标与行标识菜单', (tester) async {
      await _pumpPage(
        tester,
        FavoritesPage(service: _FavoritesService(favorites: _favoriteFiles)),
      );

      expect(find.byType(AppCard), findsNWidgets(2));
      expect(find.byType(SectionEntryIconBadge), findsNWidgets(2));
      expect(find.byType(Card), findsNWidgets(2), reason: '卡片只由 AppCard 提供');
      expect(find.text('logs'), findsOneWidget);
      expect(find.text('/home/logs'), findsOneWidget);
      expect(find.text('report.pdf'), findsOneWidget);
      expect(find.text('/home/report.pdf'), findsOneWidget);
      expect(find.byIcon(Icons.star), findsNWidgets(2));
      expect(find.byTooltip('Actions for logs'), findsOneWidget);
      expect(find.byTooltip('Actions for report.pdf'), findsOneWidget);

      final colorScheme = Theme.of(
        tester.element(find.byType(FavoritesPage)),
      ).colorScheme;
      final badges = tester
          .widgetList<SectionEntryIconBadge>(
            find.byType(SectionEntryIconBadge),
          )
          .toList(growable: false);
      expect(
        badges.map((badge) => badge.icon),
        <IconData>[Icons.folder_outlined, Icons.picture_as_pdf_outlined],
      );
      expect(
        badges.map((badge) => badge.color),
        <Color>[colorScheme.primary, colorScheme.error],
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('取消收藏菜单无需裸 ListTile 且保留移除回调', (tester) async {
      final service = _FavoritesService(favorites: _favoriteFiles);
      await _pumpPage(tester, FavoritesPage(service: service));

      await tester.tap(find.byTooltip('Actions for report.pdf'));
      await tester.pumpAndSettle();

      expect(find.text('Navigate to folder'), findsOneWidget);
      expect(find.text('Remove from Favorites'), findsOneWidget);
      expect(find.byType(ListTile), findsNothing);

      await tester.tap(find.text('Remove from Favorites'));
      await tester.pumpAndSettle();

      expect(service.unfavoritedPaths, <String>['/home/report.pdf']);
      expect(find.byType(AppCard), findsOneWidget);
      expect(find.text('report.pdf'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('空列表使用标准空态组件', (tester) async {
      await _pumpPage(tester, FavoritesPage(service: _FavoritesService()));

      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(find.text('No favorites'), findsOneWidget);
      expect(
        find.text('Long press a file or folder to add to favorites'),
        findsOneWidget,
      );
      expect(find.byType(AppCard), findsNothing);
    });

    testWidgets('加载失败使用标准错误态组件并可重试', (tester) async {
      final service = _FavoritesService(
        favorites: _favoriteFiles,
        fail: true,
      );
      await _pumpPage(tester, FavoritesPage(service: service));

      expect(find.byType(ModuleErrorStateWidget), findsOneWidget);
      expect(find.text('Failed to load'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);

      service.fail = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.byType(ModuleErrorStateWidget), findsNothing);
      expect(find.byType(AppCard), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });
  });

  group('文件分享页列表卡', () {
    testWidgets('加载中显示骨架屏', (tester) async {
      final pending = Completer<List<Map<String, dynamic>>>();
      await _pumpPage(
        tester,
        FileSharePage(service: _ShareService(pending: pending)),
        settle: false,
      );

      expect(find.byType(AppSkeletonList), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
    });

    testWidgets('有数据时条目用 AppCard 渲染并保留删除操作', (tester) async {
      await _pumpPage(
        tester,
        FileSharePage(service: _ShareService(shares: _shareEntries)),
      );

      expect(find.byType(AppCard), findsNWidgets(2));
      expect(find.byType(Card), findsNWidgets(2), reason: '卡片只由 AppCard 提供');
      expect(find.text('docs'), findsOneWidget);
      expect(find.text('/home/docs'), findsOneWidget);
      expect(find.text('report.pdf'), findsOneWidget);
      expect(find.text('/home/report.pdf'), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline), findsNWidgets(2));
      expect(find.byTooltip('Delete'), findsNWidgets(2));

      final badge = tester.widget<SectionEntryIconBadge>(
        find.byType(SectionEntryIconBadge).first,
      );
      expect(badge.icon, Icons.share_outlined);
      expect(badge.color, AppDesignTokens.accentBlue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('删除请求挂起期间页面销毁，完成后不刷新也不抛异常', (tester) async {
      final deletePending = Completer<void>();
      final service = _ShareService(
        shares: _shareEntries,
        deletePending: deletePending,
      );
      await _pumpPage(tester, FileSharePage(service: service));
      expect(service.searchCount, 1);

      await tester.tap(find.byTooltip('Delete').first);
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      deletePending.complete();
      await tester.pump();

      expect(service.searchCount, 1, reason: '页面销毁后不再调用列表刷新');
      expect(tester.takeException(), isNull);
    });

    testWidgets('空列表使用标准空态组件', (tester) async {
      await _pumpPage(tester, FileSharePage(service: _ShareService()));

      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(find.text('No shares'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
    });

    testWidgets('加载失败使用标准错误态组件', (tester) async {
      await _pumpPage(
        tester,
        FileSharePage(service: _ShareService(fail: true)),
      );

      expect(find.byType(ModuleErrorStateWidget), findsOneWidget);
      expect(find.text('Failed to load'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
    });
  });

  group('文件历史页列表卡', () {
    testWidgets('加载中显示骨架屏', (tester) async {
      final pending = Completer<List<dynamic>>();
      await _pumpPage(
        tester,
        FileHistoryPage(
          path: '/tmp/demo.txt',
          service: _HistoryService(pending: pending),
        ),
        settle: false,
      );

      expect(find.byType(AppSkeletonList), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
    });

    testWidgets('有数据时条目用 AppCard 渲染并保留恢复与删除操作', (tester) async {
      await _pumpPage(
        tester,
        FileHistoryPage(
          path: '/tmp/demo.txt',
          service: _HistoryService(history: _historyEntries),
        ),
      );

      expect(find.byType(AppCard), findsNWidgets(2));
      expect(find.byType(Card), findsNWidgets(2), reason: '卡片只由 AppCard 提供');
      expect(find.text('2026-12-14 10:00:00'), findsOneWidget);
      expect(find.text('2.0 KB'), findsOneWidget);
      expect(find.text('2026-12-15 11:30:00'), findsOneWidget);
      expect(find.text('4.0 KB'), findsOneWidget);
      expect(find.byTooltip('Restore'), findsNWidgets(2));
      expect(find.byTooltip('Delete'), findsNWidgets(2));
      expect(find.byIcon(Icons.restore), findsNWidgets(2));
      expect(find.byIcon(Icons.delete_outline), findsNWidgets(2));

      final badge = tester.widget<SectionEntryIconBadge>(
        find.byType(SectionEntryIconBadge).first,
      );
      expect(badge.icon, Icons.history);
      expect(badge.color, AppDesignTokens.accentIndigo);
      expect(tester.takeException(), isNull);
    });

    testWidgets('删除请求挂起期间页面销毁，完成后不刷新也不抛异常', (tester) async {
      final deletePending = Completer<void>();
      final service = _HistoryService(
        history: _historyEntries,
        deletePending: deletePending,
      );
      await _pumpPage(
        tester,
        FileHistoryPage(path: '/tmp/demo.txt', service: service),
      );
      expect(service.searchCount, 1);

      await tester.tap(find.byTooltip('Delete').first);
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      deletePending.complete();
      await tester.pump();

      expect(service.searchCount, 1, reason: '页面销毁后不再调用列表刷新');
      expect(tester.takeException(), isNull);
    });

    testWidgets('空列表使用标准空态组件', (tester) async {
      await _pumpPage(
        tester,
        FileHistoryPage(path: '/tmp/demo.txt', service: _HistoryService()),
      );

      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(find.text('No history'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
    });

    testWidgets('加载失败使用标准错误态组件', (tester) async {
      await _pumpPage(
        tester,
        FileHistoryPage(
          path: '/tmp/demo.txt',
          service: _HistoryService(fail: true),
        ),
      );

      expect(find.byType(ModuleErrorStateWidget), findsOneWidget);
      expect(find.text('Failed to load'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
    });
  });

  group('挂载页列表卡', () {
    Widget mountsPage(_MountsService service) {
      return ChangeNotifierProvider<FilesProvider>(
        create: (_) => FilesProvider(service: service),
        child: const MountsPage(),
      );
    }

    testWidgets('加载中显示骨架屏', (tester) async {
      final pending = Completer<List<FileMountInfo>>();
      await _pumpPage(
        tester,
        mountsPage(_MountsService(pending: pending)),
        settle: false,
      );

      expect(find.byType(AppSkeletonList), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
    });

    testWidgets('有数据时条目用 AppCard 渲染并保留容量信息与打开操作', (tester) async {
      await _pumpPage(
        tester,
        mountsPage(_MountsService(mounts: _mountEntries)),
      );

      expect(find.byType(AppCard), findsOneWidget);
      expect(find.byType(Card), findsOneWidget, reason: '卡片只由 AppCard 提供');
      expect(find.text('/'), findsOneWidget);
      expect(find.text('/dev/sda1 (ext4)'), findsOneWidget);
      expect(find.text('40.00 GB / 100.00 GB'), findsOneWidget);
      final progress = tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator),
      );
      expect(progress.value, 0.4);
      expect(find.byIcon(Icons.arrow_forward), findsOneWidget);
      expect(find.byTooltip('Open'), findsOneWidget);

      final badge = tester.widget<SectionEntryIconBadge>(
        find.byType(SectionEntryIconBadge),
      );
      expect(badge.icon, Icons.storage_outlined);
      expect(badge.color, AppDesignTokens.accentTeal);
      expect(tester.takeException(), isNull);
    });

    testWidgets('空列表使用标准空态组件', (tester) async {
      await _pumpPage(tester, mountsPage(_MountsService()));

      expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
      expect(find.text('No data'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
    });

    testWidgets('加载失败使用标准错误态组件', (tester) async {
      await _pumpPage(tester, mountsPage(_MountsService(fail: true)));

      expect(find.byType(ModuleErrorStateWidget), findsOneWidget);
      expect(find.text('Failed to load'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.byType(AppCard), findsNothing);
    });
  });
}
