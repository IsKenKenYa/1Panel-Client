// 文件管理扩展页相关路由。
import 'package:onepanel_client/config/app_route_constants.dart';
import 'package:onepanel_client/config/app_router_pages.dart';
import 'package:onepanel_client/config/routes/route_entry_helpers.dart';
import 'package:onepanel_client/features/files/file_history_page.dart';
import 'package:onepanel_client/features/files/file_permission_page.dart';
import 'package:onepanel_client/features/files/file_share_page.dart';
import 'package:onepanel_client/features/files/recycle_bin_status_page.dart';
import 'package:onepanel_client/features/files/wget_manager_page.dart';
import 'package:onepanel_client/ui/routing/route_registry.dart';

Map<String, RouteEntry> buildFilesRouteEntries() {
  return <String, RouteEntry>{
    AppRoutes.fileShare: shellAwareModuleEntry(
      routeName: AppRoutes.fileShare,
      defaultBuilder: (_, __) => const FileSharePage(),
    ),
    AppRoutes.wgetManager: shellAwareModuleEntry(
      routeName: AppRoutes.wgetManager,
      defaultBuilder: (_, __) => const WgetManagerPage(),
    ),
    AppRoutes.fileHistory: shellAwareModuleEntry(
      routeName: AppRoutes.fileHistory,
      defaultBuilder: (_, settings) {
        final arg =
            readRouteArg<Map<String, dynamic>>(settings.arguments) ?? const {};
        return FileHistoryPage(path: arg['path']?.toString() ?? '/');
      },
    ),
    AppRoutes.filePermission: shellAwareModuleEntry(
      routeName: AppRoutes.filePermission,
      defaultBuilder: (_, settings) {
        final arg =
            readRouteArg<Map<String, dynamic>>(settings.arguments) ?? const {};
        final paths = (arg['paths'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(growable: false);
        if (paths.isEmpty) {
          return const NotFoundPage();
        }
        return FilePermissionPage(paths: paths);
      },
    ),
    AppRoutes.recycleBinStatus: shellAwareModuleEntry(
      routeName: AppRoutes.recycleBinStatus,
      defaultBuilder: (_, __) => const RecycleBinStatusPage(),
    ),
  };
}
