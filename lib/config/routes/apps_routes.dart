// 应用商店与模块入口相关路由。
import 'package:onepanel_client/config/app_route_constants.dart';
import 'package:onepanel_client/config/app_router_pages.dart';
import 'package:onepanel_client/config/routes/route_entry_helpers.dart';
import 'package:onepanel_client/data/models/app_models.dart';
import 'package:onepanel_client/features/apps/app_detail_page.dart';
import 'package:onepanel_client/features/apps/apps_page.dart';
import 'package:onepanel_client/features/apps/installed_app_detail_page.dart';
import 'package:onepanel_client/features/shell/module_registry.dart';
import 'package:onepanel_client/ui/routing/route_registry.dart';

Map<String, RouteEntry> buildAppsRouteEntries() {
  return <String, RouteEntry>{
    AppRoutes.apps: shellAwareModuleEntry(
      routeName: AppRoutes.apps,
      defaultBuilder: (_, __) => const AppsPage(),
    ),
    AppRoutes.appStore: shellAwareModuleEntry(
      routeName: AppRoutes.appStore,
      defaultBuilder: (_, __) => const AppsPage(initialTabIndex: 1),
    ),
    AppRoutes.appDetail: shellAwareModuleEntry(
      routeName: AppRoutes.appDetail,
      defaultBuilder: (_, settings) {
        final arg = settings.arguments;
        if (arg is AppItem) {
          return AppDetailPage(app: arg);
        }
        if (arg is Map<String, dynamic>) {
          final appItem = AppItem(
            id: int.tryParse(arg['appId']?.toString() ?? ''),
            key: arg['key'] as String?,
            versions:
                arg['version'] != null ? [arg['version'] as String] : null,
            type: arg['type'] as String?,
          );
          return AppDetailPage(app: appItem);
        }
        return const NotFoundPage();
      },
    ),
    AppRoutes.installedAppDetail: shellAwareModuleEntry(
      routeName: AppRoutes.installedAppDetail,
      defaultBuilder: (_, settings) {
        final arg = settings.arguments;
        if (arg is InstalledAppDetailArgs) {
          return InstalledAppDetailPage(
            appInfo: arg.appInfo,
            installedAppsProvider: arg.installedAppsProvider,
          );
        }
        if (arg is AppInstallInfo) {
          return InstalledAppDetailPage(appInfo: arg);
        }
        if (arg is Map<String, dynamic> && arg.containsKey('appId')) {
          return InstalledAppDetailPage(appId: arg['appId'] as String);
        }
        return const NotFoundPage();
      },
    ),
    AppRoutes.vm: shellAwareModuleEntry(
      routeName: AppRoutes.vm,
      // 虚拟机模块与壳内嵌共用 ModuleRegistry 的注册点。
      defaultBuilder: (context, _) => ModuleRegistry.vmBuilder(context),
    ),
  };
}
