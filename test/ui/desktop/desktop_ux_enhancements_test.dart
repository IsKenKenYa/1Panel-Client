import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/platform/platform_capabilities.dart';
import 'package:onepanel_client/core/services/app_settings_controller.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/container_models.dart'
    hide Container;
import 'package:onepanel_client/data/models/dashboard_models.dart';
import 'package:onepanel_client/data/models/monitor_models.dart';
import 'package:onepanel_client/features/containers/widgets/container_card.dart';
import 'package:onepanel_client/features/dashboard/dashboard_page.dart';
import 'package:onepanel_client/features/dashboard/dashboard_provider.dart';
import 'package:onepanel_client/features/dashboard/services/dashboard_service.dart';
import 'package:onepanel_client/features/dashboard/widgets/widgets.dart';
import 'package:onepanel_client/features/server/server_models.dart';
import 'package:onepanel_client/features/server/widgets/server_card.dart';
import 'package:onepanel_client/features/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/features/shell/controllers/pinned_modules_controller.dart';
import 'package:onepanel_client/features/shell/widgets/desktop_shell_scope.dart';
import 'package:onepanel_client/features/shell/widgets/server_aware_page_scaffold.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:onepanel_client/ui/desktop/common/app/desktop_shell_page.dart';
import 'package:onepanel_client/ui/desktop/common/widgets/desktop_top_tool_area.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('NetworkSpeedCard 与 DiskPartitionsCard 渲染实时速率图与磁盘分区列表', (
    tester,
  ) async {
    final t1 = DateTime(2026, 11, 28, 12, 0, 0);
    final t2 = DateTime(2026, 11, 28, 12, 0, 5);
    final data = DashboardData(
      netBytesSent: 1024 * 1024 * 250,
      netBytesRecv: 1024 * 1024 * 1024,
      uploadSpeedBytesPerSec: 128 * 1024,
      downloadSpeedBytesPerSec: 512 * 1024,
      uploadSpeedHistory: [
        NetworkSpeedPoint(time: t1, bytesPerSecond: 64 * 1024),
        NetworkSpeedPoint(time: t2, bytesPerSecond: 128 * 1024),
      ],
      downloadSpeedHistory: [
        NetworkSpeedPoint(time: t1, bytesPerSecond: 256 * 1024),
        NetworkSpeedPoint(time: t2, bytesPerSecond: 512 * 1024),
      ],
      disks: const [
        DiskData(
          path: '/',
          type: 'ext4',
          device: '/dev/vda1',
          total: 100 * 1024 * 1024 * 1024,
          used: 40 * 1024 * 1024 * 1024,
          free: 60 * 1024 * 1024 * 1024,
          usedPercent: 40.0,
        ),
        DiskData(
          path: '/data',
          type: 'xfs',
          device: '/dev/vdb1',
          total: 200 * 1024 * 1024 * 1024,
          used: 150 * 1024 * 1024 * 1024,
          free: 50 * 1024 * 1024 * 1024,
          usedPercent: 75.0,
        ),
      ],
      lastUpdated: t2,
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('zh'),
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  NetworkSpeedCard(data: data),
                  DiskPartitionsCard(disks: data.disks),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('实时网络速率'), findsOneWidget);
    expect(find.text('/ (ext4)'), findsOneWidget);
    expect(find.text('/data (xfs)'), findsOneWidget);
    expect(find.text('40.0%'), findsOneWidget);
    expect(find.text('75.0%'), findsOneWidget);
  });

  testWidgets('ServerCard 与 ContainerCard 支持桌面右键上下文菜单', (tester) async {
    var serverEdited = false;
    var containerLogsTapped = false;

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('zh'),
        home: Scaffold(
          body: Column(
            children: [
              ServerCard(
                data: ServerCardViewModel(
                  config: ApiConfig(
                    id: 's1',
                    name: 'Node-A',
                    url: 'https://node-a.example',
                    apiKey: '',
                  ),
                  isCurrent: false,
                  metrics: const ServerMetricsSnapshot(isReachable: true),
                ),
                onTap: () {},
                onEdit: () => serverEdited = true,
                onDelete: () {},
              ),
              ContainerCard(
                container: const ContainerInfo(
                  id: 'c1',
                  name: 'web-nginx',
                  image: 'nginx:alpine',
                  status: 'Up 2 hours',
                  state: 'running',
                ),
                onLogs: () => containerLogsTapped = true,
                onStop: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.byType(ServerCard),
      buttons: kSecondaryMouseButton,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('编辑').last);
    await tester.pumpAndSettle();
    expect(serverEdited, isTrue);

    await tester.tap(
      find.byType(ContainerCard),
      buttons: kSecondaryMouseButton,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('日志').last);
    await tester.pumpAndSettle();
    expect(containerLogsTapped, isTrue);
  });

  testWidgets('DesktopShellScope 下根页面收敛双层顶栏且支持折叠与快速跳转面板', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 820);
    tester.view.devicePixelRatio = 1;
    PlatformCapabilities.setTargetPlatformForTest(TargetPlatform.linux);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(() => PlatformCapabilities.setTargetPlatformForTest(null));

    final serverController = CurrentServerController();
    addTearDown(serverController.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: serverController),
          ChangeNotifierProvider(create: (_) => PinnedModulesController()),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('zh'),
          home: DesktopShellScope(
            child: ServerAwarePageScaffold(
              title: '概览',
              requireServer: false,
              actions: [
                IconButton(
                  tooltip: '刷新',
                  onPressed: () {},
                  icon: const Icon(Icons.refresh_outlined),
                ),
              ],
              body: const Center(child: Text('body-content')),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppBar), findsNothing);
    expect(find.byIcon(Icons.refresh_outlined), findsOneWidget);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AppSettingsController()),
          ChangeNotifierProvider.value(value: serverController),
          ChangeNotifierProvider(create: (_) => PinnedModulesController()),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale('zh'),
          home: MediaQuery(
            data: MediaQueryData(size: Size(1280, 820)),
            child: DesktopShellPage(
              initialIndex: 0,
              initialModuleId: 'settings',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester.widget<NavigationRail>(find.byType(NavigationRail)).extended,
      isTrue,
    );
    await tester.tap(find.byIcon(Icons.chevron_left_rounded));
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationRail>(find.byType(NavigationRail)).extended,
      isFalse,
    );

    await tester.tap(
      find.descendant(
        of: find.byType(DesktopTopToolArea),
        matching: find.byIcon(Icons.search_rounded),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('快速跳转'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('快速跳转'), findsNothing);
  });

  testWidgets('DashboardPage 在宽屏桌面渲染三栏 Bento 网格并展示速率与磁盘分区', (tester) async {
    tester.view.physicalSize = const Size(1440, 960);
    tester.view.devicePixelRatio = 1;
    PlatformCapabilities.setTargetPlatformForTest(TargetPlatform.macOS);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(() => PlatformCapabilities.setTargetPlatformForTest(null));

    final now = DateTime(2026, 11, 28, 12, 0, 10);
    final dashboardProvider = DashboardProvider(
      service: _StaticDashboardService(
        DashboardData(
          systemInfo: const SystemInfo(
            hostname: 'bento-host',
            os: 'Linux',
            platform: 'Ubuntu',
            platformVersion: '24.04',
            cpuCores: 8,
          ),
          cpuPercent: 25.0,
          memoryPercent: 50.0,
          diskPercent: 60.0,
          load: 0.45,
          load5: 0.40,
          load15: 0.35,
          memoryUsage: '8.0 GB / 16.0 GB',
          diskUsage: '60.0 GB / 100.0 GB',
          netBytesSent: 1024 * 1024,
          netBytesRecv: 2048 * 1024,
          uploadSpeedBytesPerSec: 2048,
          downloadSpeedBytesPerSec: 4096,
          uploadSpeedHistory: [
            NetworkSpeedPoint(
              time: now.subtract(const Duration(seconds: 5)),
              bytesPerSecond: 1024,
            ),
            NetworkSpeedPoint(time: now, bytesPerSecond: 2048),
          ],
          downloadSpeedHistory: [
            NetworkSpeedPoint(
              time: now.subtract(const Duration(seconds: 5)),
              bytesPerSecond: 2048,
            ),
            NetworkSpeedPoint(time: now, bytesPerSecond: 4096),
          ],
          disks: const [
            DiskData(
              path: '/',
              type: 'ext4',
              device: '/dev/vda1',
              total: 100 * 1024 * 1024 * 1024,
              used: 60 * 1024 * 1024 * 1024,
              free: 40 * 1024 * 1024 * 1024,
              usedPercent: 60.0,
            ),
          ],
          lastUpdated: now,
        ),
      ),
    );
    await dashboardProvider.loadData();
    addTearDown(dashboardProvider.dispose);

    final serverController = _SelectedServerController(
      ApiConfig(
        id: 'bento-server',
        name: 'bento-host',
        url: 'https://bento.example',
        apiKey: '',
      ),
    );
    addTearDown(serverController.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AppSettingsController()),
          ChangeNotifierProvider<CurrentServerController>.value(
            value: serverController,
          ),
          ChangeNotifierProvider.value(value: dashboardProvider),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('zh'),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(1440, 960),
              disableAnimations: true,
            ),
            child: const DesktopShellScope(child: DashboardPage()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final healthX = tester.getTopLeft(find.byType(HealthOverviewGrid)).dx;
    final speedX = tester.getTopLeft(find.byType(NetworkSpeedCard)).dx;
    final infoX = tester.getTopLeft(find.byType(ServerInfoCard)).dx;
    expect(speedX, greaterThan(healthX + 200));
    expect(infoX, greaterThan(speedX + 200));
    expect(find.byType(DiskPartitionsCard), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('DiskPartitionsCard 超过四个挂载点时支持展开与收起全部磁盘分区', (
    tester,
  ) async {
    final disks = [
      for (var i = 0; i < 6; i++)
        DiskData(
          path: '/mnt/disk-$i',
          type: 'ext4',
          device: '/dev/vd$i',
          total: 100,
          used: 50,
          free: 50,
          usedPercent: 50.0,
        ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('zh'),
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: SingleChildScrollView(
              child: DiskPartitionsCard(disks: disks),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('/mnt/disk-0 (ext4)'), findsOneWidget);
    expect(find.text('/mnt/disk-5 (ext4)'), findsNothing);
    expect(find.text('展开全部 (6)'), findsOneWidget);

    await tester.tap(find.text('展开全部 (6)'));
    await tester.pumpAndSettle();
    expect(find.text('/mnt/disk-5 (ext4)'), findsOneWidget);
    expect(find.text('收起'), findsOneWidget);
  });

  testWidgets('DesktopShellPage 在移动宽度 Web 模式下保留模块顶栏', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final serverController = _SelectedServerController(
      ApiConfig(
        id: 'web-mobile-server',
        name: 'Web Node',
        url: 'https://web.example',
        apiKey: '',
      ),
    );
    addTearDown(serverController.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AppSettingsController()),
          ChangeNotifierProvider<CurrentServerController>.value(
            value: serverController,
          ),
          ChangeNotifierProvider(create: (_) => PinnedModulesController()),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: Locale('zh'),
          home: DesktopShellPage(
            useWebNavigation: true,
            initialModuleId: 'verification',
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(AppBar), findsOneWidget);
    expect(find.byKey(const Key('shell-drawer-menu-button')), findsOneWidget);
  });
}

class _SelectedServerController extends CurrentServerController {
  _SelectedServerController(this._server);

  final ApiConfig _server;

  @override
  bool get hasServer => true;

  @override
  ApiConfig? get currentServer => _server;

  @override
  String? get currentServerId => _server.id;

  @override
  List<ApiConfig> get servers => <ApiConfig>[_server];
}

class _StaticDashboardService extends DashboardService {
  _StaticDashboardService(this._data);

  final DashboardData _data;

  @override
  Future<DashboardData> loadDashboardData({bool forceRefresh = false}) async =>
      _data;

  @override
  Future<DashboardData> loadLiveData(DashboardData previous) async => _data;

  @override
  Future<({List<ProcessInfo> cpu, List<ProcessInfo> memory})>
      loadTopProcesses() async =>
          (cpu: const <ProcessInfo>[], memory: const <ProcessInfo>[]);
}
