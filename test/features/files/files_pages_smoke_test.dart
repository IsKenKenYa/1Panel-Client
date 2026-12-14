import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/services/transfer/transfer_manager.dart';
import 'package:onepanel_client/features/files/favorites_page.dart';
import 'package:onepanel_client/features/files/file_history_page.dart';
import 'package:onepanel_client/features/files/file_permission_page.dart';
import 'package:onepanel_client/features/files/file_share_page.dart';
import 'package:onepanel_client/features/files/files_provider.dart';
import 'package:onepanel_client/features/files/mounts_page.dart';
import 'package:onepanel_client/features/files/providers/transfer_manager_provider.dart';
import 'package:onepanel_client/features/files/recycle_bin_page.dart';
import 'package:onepanel_client/features/files/recycle_bin_status_page.dart';
import 'package:onepanel_client/features/files/transfer_manager_page.dart';
import 'package:onepanel_client/features/files/upload_history_page.dart';
import 'package:onepanel_client/features/files/wget_manager_page.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:provider/provider.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('en'),
    home: MultiProvider(
      providers: [
        ChangeNotifierProvider<FilesProvider>(create: (_) => FilesProvider()),
        ChangeNotifierProvider<TransferManagerProvider>(
          create: (_) => TransferManagerProvider(),
        ),
        ChangeNotifierProvider<TransferManager>(
          create: (_) => TransferManager(),
        ),
      ],
      child: child,
    ),
  );
}

void main() {
  testWidgets('收藏页呈现页面骨架', (tester) async {
    await tester.pumpWidget(_wrap(const FavoritesPage()));
    await tester.pump();

    expect(find.byType(FavoritesPage), findsOneWidget);
  });

  testWidgets('文件历史页呈现页面骨架', (tester) async {
    await tester.pumpWidget(_wrap(const FileHistoryPage(path: '/tmp')));
    await tester.pump();

    expect(find.byType(FileHistoryPage), findsOneWidget);
  });

  testWidgets('文件权限页呈现页面骨架', (tester) async {
    await tester.pumpWidget(
      _wrap(const FilePermissionPage(paths: <String>['/tmp/a.txt'])),
    );
    await tester.pump();

    expect(find.byType(FilePermissionPage), findsOneWidget);
  });

  testWidgets('文件分享页呈现页面骨架', (tester) async {
    await tester.pumpWidget(_wrap(const FileSharePage()));
    await tester.pump();

    expect(find.byType(FileSharePage), findsOneWidget);
  });

  testWidgets('挂载页呈现页面骨架', (tester) async {
    await tester.pumpWidget(_wrap(const MountsPage()));
    await tester.pump();

    expect(find.byType(MountsPage), findsOneWidget);
  });

  testWidgets('回收站页呈现页面骨架', (tester) async {
    await tester.pumpWidget(_wrap(const RecycleBinPage()));
    await tester.pump();

    expect(find.byType(RecycleBinPage), findsOneWidget);
  });

  testWidgets('回收站状态页呈现页面骨架', (tester) async {
    await tester.pumpWidget(_wrap(const RecycleBinStatusPage()));
    await tester.pump();

    expect(find.byType(RecycleBinStatusPage), findsOneWidget);
  });

  testWidgets('传输管理页呈现页面骨架', (tester) async {
    await tester.pumpWidget(_wrap(const TransferManagerPage()));
    await tester.pump();

    expect(find.byType(TransferManagerPage), findsOneWidget);
  });

  testWidgets('传输管理页在减弱动态下切换动画时长为零', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const MediaQuery(
          data: MediaQueryData(
            size: Size(800, 600),
            disableAnimations: true,
          ),
          child: TransferManagerPage(),
        ),
      ),
    );
    await tester.pump();

    final switcher = tester.widget<AnimatedSwitcher>(
      find.byType(AnimatedSwitcher),
    );
    expect(switcher.duration, Duration.zero);

    await tester.tap(find.text('Uploads'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(AnimatedSwitcher), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('上传历史页呈现页面骨架', (tester) async {
    await tester.pumpWidget(_wrap(const UploadHistoryPage()));
    await tester.pump();

    expect(find.byType(UploadHistoryPage), findsOneWidget);
  });

  testWidgets('Wget 管理页呈现页面骨架', (tester) async {
    await tester.pumpWidget(_wrap(const WgetManagerPage()));
    await tester.pump();

    expect(find.byType(WgetManagerPage), findsOneWidget);
  });
}
