// 服务器管理、面板概览与实时监控相关路由。
import 'package:onepanel_client/config/app_route_constants.dart';
import 'package:onepanel_client/config/app_router_pages.dart';
import 'package:onepanel_client/config/routes/route_entry_helpers.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/features/dashboard/dashboard_page.dart';
import 'package:onepanel_client/features/monitoring/monitoring_page.dart';
import 'package:onepanel_client/features/server/server_detail_page.dart';
import 'package:onepanel_client/features/server/server_form_page.dart';
import 'package:onepanel_client/features/server/server_list_page.dart';
import 'package:onepanel_client/features/terminal/terminal_page.dart';
import 'package:onepanel_client/ui/routing/route_registry.dart';

Map<String, RouteEntry> buildServerRouteEntries() {
  return <String, RouteEntry>{
    AppRoutes.server: shellAwareModuleEntry(
      routeName: AppRoutes.server,
      defaultBuilder: (_, __) => const ServerListPage(enableCoach: false),
    ),
    AppRoutes.serverSelection: shellAwareModuleEntry(
      routeName: AppRoutes.serverSelection,
      defaultBuilder: (_, __) => const ServerListPage(enableCoach: false),
    ),
    AppRoutes.serverConfig: shellAwareModuleEntry(
      routeName: AppRoutes.serverConfig,
      defaultBuilder: (_, __) => const ServerFormPage(),
    ),
    AppRoutes.serverDetail: shellAwareModuleEntry(
      routeName: AppRoutes.serverDetail,
      defaultBuilder: (_, settings) {
        final arg = settings.arguments;
        if (arg is ApiConfig) {
          return ServerDetailPage(server: arg);
        }
        return const NotFoundPage();
      },
    ),
    AppRoutes.dashboard: shellAwareModuleEntry(
      routeName: AppRoutes.dashboard,
      defaultBuilder: (_, __) => const DashboardPage(),
    ),
    AppRoutes.terminal: shellAwareModuleEntry(
      routeName: AppRoutes.terminal,
      defaultBuilder: (_, __) => const TerminalPage(),
    ),
    AppRoutes.monitoring: shellAwareModuleEntry(
      routeName: AppRoutes.monitoring,
      defaultBuilder: (_, __) => const MonitoringPage(),
    ),
  };
}
