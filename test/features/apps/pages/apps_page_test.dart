import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/data/models/app_models.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/features/apps/app_service.dart';
import 'package:onepanel_client/features/apps/apps_page.dart';
import 'package:onepanel_client/features/apps/widgets/app_store_view.dart';
import 'package:onepanel_client/features/apps/widgets/installed_apps_view.dart';
import 'package:onepanel_client/features/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/features/shell/controllers/module_subnav_controller.dart';
import 'package:onepanel_client/features/shell/widgets/module_subnav.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAppService extends Mock implements AppService {}

class _FakeCurrentServerController extends CurrentServerController {
  final ApiConfig _config = ApiConfig(
    id: 'server-1',
    name: 'Demo',
    url: 'https://demo.example.com',
    apiKey: 'key',
  );

  @override
  bool get isLoading => false;

  @override
  bool get hasServer => true;

  @override
  List<ApiConfig> get servers => <ApiConfig>[_config];

  @override
  ApiConfig? get currentServer => _config;

  @override
  String? get currentServerId => _config.id;

  @override
  Future<void> refresh() async {}
}

void main() {
  setUpAll(() {
    registerFallbackValue(AppSearchRequest(page: 1, pageSize: 20));
    registerFallbackValue(AppInstalledSearchRequest(page: 1, pageSize: 20));
  });

  testWidgets('2-item ModuleSubnav never hides items at phone width',
      (tester) async {
    SharedPreferences.setMockInitialValues(const <String, Object>{});
    final controller = ModuleSubnavController(
      storageKey: 'apps_module_subnav',
      defaultOrder: const ['installed', 'store'],
      maxVisibleItems: 2,
    );
    await controller.load();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: Builder(
          builder: (context) => Scaffold(
            body: SizedBox(
              width: 360,
              child: ModuleSubnav(
                controller: controller,
                items: [
                  ModuleSubnavItem(
                    id: 'installed',
                    label: AppLocalizations.of(context).appStoreInstalled,
                    icon: Icons.download_done_outlined,
                  ),
                  ModuleSubnavItem(
                    id: 'store',
                    label: AppLocalizations.of(context).appStoreTitle,
                    icon: Icons.storefront_outlined,
                  ),
                ],
                selectedId: 'installed',
                onSelected: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(TabBar), findsNothing);
    expect(find.byType(ChoiceChip), findsNWidgets(2));
    expect(find.text('Installed'), findsOneWidget);
    expect(find.text('App Store'), findsOneWidget);
    expect(find.byTooltip('More'), findsNothing);
  });

  testWidgets(
      'AppsPage exposes Installed, App Store, and Updates directly at phone width',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final appService = _MockAppService();
    when(() => appService.searchInstalledApps(any())).thenAnswer(
      (_) async => PageResult<AppInstallInfo>(
        items: [
          AppInstallInfo(
            id: 1,
            appId: 10,
            appKey: 'openresty',
            name: 'openresty',
            appName: 'OpenResty',
            version: '1.27.1',
            status: 'running',
            httpPort: 80,
            canUpdate: true,
          ),
        ],
        total: 1,
      ),
    );
    when(() => appService.getAppTags()).thenAnswer(
      (_) async => [TagDTO(id: 1, key: 'WebSite', name: 'Website')],
    );
    when(() => appService.searchApps(any())).thenAnswer(
      (_) async => AppSearchResponse(
        items: [
          AppItem(
            id: 20,
            key: 'maxkb',
            name: 'MaxKB',
            description: 'Enterprise agent platform',
            versions: ['1.0.0'],
            tags: ['AI'],
          ),
        ],
        total: 1,
      ),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<CurrentServerController>.value(
            value: _FakeCurrentServerController(),
          ),
          Provider<AppService>.value(value: appService),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: const AppsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Installed'), findsOneWidget);
    expect(find.text('App Store'), findsOneWidget);
    expect(find.text('Updates'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.byType(InstalledAppsView), findsWidgets);

    await tester.tap(find.text('App Store'));
    await tester.pumpAndSettle();

    expect(find.byType(AppStoreView), findsOneWidget);
    expect(find.byType(SearchBar), findsNothing);
    expect(find.byType(ModuleSearchField), findsWidgets);
    expect(find.text('MaxKB'), findsOneWidget);
  });
}
