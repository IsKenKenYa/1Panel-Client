import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/config/app_router.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/features/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/features/shell/controllers/pinned_modules_controller.dart';
import 'package:onepanel_client/features/shell/models/client_module.dart';
import 'package:onepanel_client/features/shell/widgets/adaptive_shell_navigation_widget.dart';
import 'package:onepanel_client/features/shell/widgets/mobile_more_modules_drawer.dart';
import 'package:onepanel_client/features/shell/widgets/mobile_pinned_modules_customizer_sheet.dart';
import 'package:onepanel_client/features/shell/widgets/no_server_selected_state.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  ApiConfig makeServer() => ApiConfig(
        id: 'srv-1',
        name: 'Prod-HK',
        url: 'https://hk.example.com:9999',
        apiKey: 'test-key',
      );

  Future<Widget> wrapWithApp({
    required Widget child,
    PinnedModulesController? pinned,
    CurrentServerController? serverController,
    Locale locale = const Locale('zh'),
  }) async {
    SharedPreferences.setMockInitialValues({});
    final pinnedCtrl = pinned ?? PinnedModulesController();
    if (!pinnedCtrl.isLoaded) {
      await pinnedCtrl.load();
    }
    final srvCtrl = serverController ?? CurrentServerController();
    if (serverController == null) {
      await srvCtrl.load();
    }

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<PinnedModulesController>.value(
          value: pinnedCtrl,
        ),
        ChangeNotifierProvider<CurrentServerController>.value(value: srvCtrl),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: child),
      ),
    );
  }

  testWidgets('已连接服务器时抽屉显示主机信息卡片、彩色入口徽标与运维快捷路由', (tester) async {
    String? tappedRoute;
    ClientModule? tappedModule;
    final server = makeServer();

    await tester.pumpWidget(
      await wrapWithApp(
        child: MobileMoreModulesDrawer(
          modules: const [
            ClientModule.apps,
            ClientModule.websites,
            ClientModule.ai,
            ClientModule.vm,
            ClientModule.verification,
          ],
          pinnedModules: const [ClientModule.files, ClientModule.containers],
          selectedModule: ClientModule.apps,
          hasServer: true,
          currentServer: server,
          onModuleTap: (module) => tappedModule = module,
          onRouteTap: (route) => tappedRoute = route,
          onClose: () {},
          onManageServers: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Prod-HK'), findsOneWidget);
    expect(find.text('https://hk.example.com:9999'), findsOneWidget);
    expect(find.byType(SectionEntryList), findsNWidgets(2));
    expect(find.byType(SectionEntryIconBadge), findsWidgets);
    expect(find.text('仪表盘'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('数据库'), 120);
    await tester.tap(find.text('数据库'));
    await tester.pumpAndSettle();
    expect(tappedRoute, AppRoutes.databases);

    await tester.scrollUntilVisible(find.text('应用管理'), -120);
    await tester.tap(find.text('应用管理'));
    await tester.pumpAndSettle();
    expect(tappedModule, ClientModule.apps);
  });

  testWidgets('未选择服务器时仅展示单张选服提示卡而不重复行内副标题', (tester) async {
    await tester.pumpWidget(
      await wrapWithApp(
        child: MobileMoreModulesDrawer(
          modules: const [
            ClientModule.apps,
            ClientModule.websites,
            ClientModule.ai,
          ],
          pinnedModules: const [ClientModule.files, ClientModule.containers],
          selectedModule: ClientModule.servers,
          hasServer: false,
          onModuleTap: (_) {},
          onClose: () {},
          onManageServers: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('请先选择当前服务器，再进入该模块。'), findsOneWidget);
    expect(find.text('切换服务器'), findsOneWidget);
  });

  testWidgets('调整底部标签弹层支持点击选槽与自动互换保存', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final pinned = PinnedModulesController();
    await pinned.load();

    await tester.pumpWidget(
      await wrapWithApp(
        pinned: pinned,
        child: Builder(
          builder: (context) => FilledButton(
            onPressed: () => showMobilePinnedModulesCustomizerSheet(context),
            child: const Text('打开定制'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('打开定制'));
    await tester.pumpAndSettle();

    expect(find.byType(SegmentedButton<int>), findsOneWidget);
    await tester.scrollUntilVisible(find.text('网站管理'), 100);
    await tester.tap(find.text('网站管理'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('保存'), 100);
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(pinned.primaryPin, ClientModule.websites);
    expect(pinned.secondaryPin, ClientModule.containers);
  });

  testWidgets('ShellSidebarNavigation 与 NoServerSelectedState 无溢出正常渲染', (
    tester,
  ) async {
    ClientModule? selected;
    await tester.pumpWidget(
      await wrapWithApp(
        child: Row(
          children: [
            ShellSidebarNavigation(
              modules: const [
                ClientModule.servers,
                ClientModule.files,
                ClientModule.settings,
              ],
              selectedModule: ClientModule.files,
              hasServer: true,
              onSelect: (m) => selected = m,
            ),
            const Expanded(
              child: NoServerSelectedState(moduleName: '应用'),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ModuleEmptyStateWidget), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(ShellSidebarNavigation),
        matching: find.text('服务器'),
      ),
    );
    expect(selected, ClientModule.servers);
    expect(tester.takeException(), isNull);
  });
}
