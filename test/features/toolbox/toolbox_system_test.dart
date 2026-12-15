import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/config/app_router.dart';
import 'package:onepanel_client/data/models/toolbox_models.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/shared/shell/widgets/no_server_selected_state.dart';
import 'package:onepanel_client/features/toolbox/pages/toolbox_system_page.dart';
import 'package:onepanel_client/features/toolbox/providers/toolbox_system_provider.dart';
import 'package:onepanel_client/core/services/toolbox/toolbox_system_service.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:provider/provider.dart';

class _FakeSystemService implements ToolboxSystemService {
  _FakeSystemService({this.cleanData = const CleanData()});

  CleanData cleanData;
  final List<List<Clean>> cleanedBatches = <List<Clean>>[];
  int scanCount = 0;

  @override
  Future<ToolboxSystemSnapshot> loadSnapshot() async {
    return ToolboxSystemSnapshot(cleanData: cleanData);
  }

  @override
  Future<void> clean(List<Clean> items) async {
    cleanedBatches.add(items);
    cleanData = const CleanData();
  }

  @override
  Future<CleanData> scan() async {
    scanCount++;
    return cleanData;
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

  test('扫描结果按可清理节点勾选，清理提交 treeType、name 与 size', () async {
    final cleanData = CleanData(
      systemClean: <CleanTree>[
        const CleanTree(
          id: 'cache',
          label: 'System cache',
          type: 'cache',
          name: 'system_cache',
          size: 1024,
          isCheck: true,
          canDelete: true,
        ),
        const CleanTree(
          id: 'logs',
          label: 'System logs',
          type: 'logs',
          name: 'system_logs',
          size: 2048,
          canDelete: true,
        ),
        const CleanTree(
          id: 'root',
          label: 'Root entry',
          type: 'root',
          name: 'root',
          size: 4096,
          canDelete: false,
        ),
      ],
    );
    final service = _FakeSystemService(cleanData: cleanData);
    final provider = ToolboxSystemProvider(service: service);

    await provider.load();
    expect(provider.cleanableItems, hasLength(2));
    expect(provider.hasSelection, isTrue, reason: 'isCheck 节点默认勾选');
    expect(
      provider.selected,
      <String>{'cache|system_cache'},
    );
    expect(provider.cleanableItems.first.label, 'System cache');

    provider.toggle(provider.cleanableItems[1]);
    expect(
      provider.selected,
      <String>{'cache|system_cache', 'logs|system_logs'},
    );
    final cleaned = await provider.cleanSelected();
    expect(cleaned, isTrue);
    expect(service.cleanedBatches.single.map((item) => item.toJson()).toList(),
        <Map<String, dynamic>>[
      <String, dynamic>{
        'treeType': 'cache',
        'name': 'system_cache',
        'size': 1024,
      },
      <String, dynamic>{
        'treeType': 'logs',
        'name': 'system_logs',
        'size': 2048,
      },
    ]);
    expect(provider.hasSelection, isFalse);

    final scanned = await provider.scan();
    expect(scanned, isTrue);
    expect(service.scanCount, 1);
  });
}
