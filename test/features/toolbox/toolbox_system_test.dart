import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/config/app_router.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/toolbox_models.dart';
import 'package:onepanel_client/features/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/features/shell/widgets/no_server_selected_state.dart';
import 'package:onepanel_client/features/toolbox/pages/toolbox_system_page.dart';
import 'package:onepanel_client/features/toolbox/providers/toolbox_system_provider.dart';
import 'package:onepanel_client/features/toolbox/services/toolbox_system_service.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:provider/provider.dart';

class _FakeSystemService implements ToolboxSystemService {
  _FakeSystemService({this.cleanData = const <CleanData>[]});

  final List<CleanData> cleanData;
  final List<List<String>> cleanedBatches = <List<String>>[];
  int scanCount = 0;

  @override
  Future<ToolboxSystemSnapshot> loadSnapshot() async {
    return ToolboxSystemSnapshot(
      cleanData: cleanData,
      cleanTree: const <CleanTree>[],
      cleanLogs: const PageResult<CleanLog>(
        items: <CleanLog>[],
        total: 0,
        page: 1,
        pageSize: 20,
        totalPages: 0,
      ),
    );
  }

  @override
  Future<PageResult<CleanLog>> loadLogs(PageRequest request) async {
    return const PageResult<CleanLog>(
      items: <CleanLog>[],
      total: 0,
      page: 1,
      pageSize: 20,
      totalPages: 0,
    );
  }

  @override
  Future<void> clean(List<String> paths) async {
    cleanedBatches.add(paths);
  }

  @override
  Future<void> scan() async {
    scanCount++;
  }
}

void main() {
  Future<void> pumpApp(
    WidgetTester tester,
    GlobalKey<NavigatorState> navigatorKey,
  ) {
    return tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => CurrentServerController(),
        child: MaterialApp(
          navigatorKey: navigatorKey,
          onGenerateRoute: AppRouter.generateRoute,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: const SizedBox.shrink(),
        ),
      ),
    );
  }

  testWidgets('系统清理路由在选择服务器前显示服务器选择提示', (tester) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    await pumpApp(tester, navigatorKey);

    navigatorKey.currentState!.pushNamed(AppRoutes.toolboxSystem);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(NoServerSelectedState), findsOneWidget);
    expect(find.byType(ToolboxSystemPage), findsNothing);
  });

  test('清理只提交选中项，扫描单独计数', () async {
    final service = _FakeSystemService(
      cleanData: const <CleanData>[
        CleanData(name: 'cache', path: '/tmp/cache'),
        CleanData(name: 'logs', path: '/var/log/app'),
      ],
    );
    final provider = ToolboxSystemProvider(service: service);
    await provider.load();
    expect(provider.cleanData.length, 2);

    provider.toggle('/tmp/cache');
    expect(provider.hasSelection, isTrue);
    final cleaned = await provider.cleanSelected();
    expect(cleaned, isTrue);
    expect(service.cleanedBatches.single, <String>['/tmp/cache']);
    expect(provider.hasSelection, isFalse);

    final scanned = await provider.scan();
    expect(scanned, isTrue);
    expect(service.scanCount, 1);
  });
}
