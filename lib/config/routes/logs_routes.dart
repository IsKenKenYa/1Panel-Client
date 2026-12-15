// 日志中心与任务日志相关路由。
import 'package:onepanel_client/config/app_route_constants.dart';
import 'package:onepanel_client/config/app_router_pages.dart';
import 'package:onepanel_client/config/routes/route_entry_helpers.dart';
import 'package:onepanel_client/features/logs/models/system_log_viewer_args.dart';
import 'package:onepanel_client/features/logs/pages/logs_center_page.dart';
import 'package:onepanel_client/features/logs/pages/system_log_entries_page.dart';
import 'package:onepanel_client/features/logs/pages/system_log_viewer_page.dart';
import 'package:onepanel_client/features/logs/pages/task_log_detail_page.dart';
import 'package:onepanel_client/features/logs/providers/logs_provider.dart';
import 'package:onepanel_client/features/logs/providers/system_log_entries_provider.dart';
import 'package:onepanel_client/features/logs/providers/system_logs_provider.dart';
import 'package:onepanel_client/features/logs/providers/task_logs_provider.dart';
import 'package:onepanel_client/shared/models/task_log_detail_args.dart';
import 'package:onepanel_client/ui/routing/route_registry.dart';
import 'package:provider/provider.dart';

Map<String, RouteEntry> buildLogsRouteEntries() {
  return <String, RouteEntry>{
    AppRoutes.logs: shellAwareModuleEntry(
      routeName: AppRoutes.logs,
      defaultBuilder: (_, __) => MultiProvider(
        providers: [
          ChangeNotifierProvider<LogsProvider>(
            create: (_) => LogsProvider(),
          ),
          ChangeNotifierProvider<TaskLogsProvider>(
            create: (_) => TaskLogsProvider(),
          ),
          ChangeNotifierProvider<SystemLogsProvider>(
            create: (_) => SystemLogsProvider(),
          ),
        ],
        child: const LogsCenterPage(),
      ),
    ),
    AppRoutes.systemLogViewer: shellAwareModuleEntry(
      routeName: AppRoutes.systemLogViewer,
      defaultBuilder: (_, settings) =>
          ChangeNotifierProvider<SystemLogsProvider>(
        create: (_) => SystemLogsProvider(),
        child: SystemLogViewerPage(
          args: readRouteArg<SystemLogViewerArgs>(settings.arguments) ??
              const SystemLogViewerArgs(),
        ),
      ),
    ),
    AppRoutes.systemLogEntries: shellAwareModuleEntry(
      routeName: AppRoutes.systemLogEntries,
      defaultBuilder: (_, __) =>
          ChangeNotifierProvider<SystemLogEntriesProvider>(
        create: (_) => SystemLogEntriesProvider(),
        child: const SystemLogEntriesPage(),
      ),
    ),
    AppRoutes.taskLogDetail: shellAwareModuleEntry(
      routeName: AppRoutes.taskLogDetail,
      defaultBuilder: (_, settings) {
        final arg = settings.arguments;
        if (arg is! TaskLogDetailArgs) {
          return const NotFoundPage();
        }
        return ChangeNotifierProvider<TaskLogsProvider>(
          create: (_) => TaskLogsProvider(),
          child: TaskLogDetailPage(args: arg),
        );
      },
    ),
  };
}
