// 路由表装配入口：按功能模块合并 routes/ 下各模块的路由条目。
import 'package:onepanel_client/config/routes/ai_routes.dart';
import 'package:onepanel_client/config/routes/apps_routes.dart';
import 'package:onepanel_client/config/routes/commands_routes.dart';
import 'package:onepanel_client/config/routes/containers_routes.dart';
import 'package:onepanel_client/config/routes/databases_routes.dart';
import 'package:onepanel_client/config/routes/files_routes.dart';
import 'package:onepanel_client/config/routes/firewall_routes.dart';
import 'package:onepanel_client/config/routes/host_assets_routes.dart';
import 'package:onepanel_client/config/routes/logs_routes.dart';
import 'package:onepanel_client/config/routes/operations_routes.dart';
import 'package:onepanel_client/config/routes/runtimes_routes.dart';
import 'package:onepanel_client/config/routes/security_routes.dart';
import 'package:onepanel_client/config/routes/server_routes.dart';
import 'package:onepanel_client/config/routes/settings_routes.dart';
import 'package:onepanel_client/config/routes/shell_routes.dart';
import 'package:onepanel_client/config/routes/ssh_routes.dart';
import 'package:onepanel_client/config/routes/toolbox_routes.dart';
import 'package:onepanel_client/config/routes/websites_routes.dart';
import 'package:onepanel_client/ui/routing/route_registry.dart';

export 'package:onepanel_client/config/routes/route_entry_helpers.dart';

/// 构建应用全部路由条目，按功能模块合并 routes/ 下各模块产出的映射。
Map<String, RouteEntry> buildRouteRegistryEntries() {
  return <String, RouteEntry>{
    ...buildShellRouteEntries(),
    ...buildServerRouteEntries(),
    ...buildSecurityRouteEntries(),
    ...buildAppsRouteEntries(),
    ...buildContainersRouteEntries(),
    ...buildWebsitesRouteEntries(),
    ...buildDatabasesRouteEntries(),
    ...buildFirewallRouteEntries(),
    ...buildFilesRouteEntries(),
    ...buildAiRouteEntries(),
    ...buildSettingsRouteEntries(),
    ...buildToolboxRouteEntries(),
    ...buildOperationsRouteEntries(),
    ...buildLogsRouteEntries(),
    ...buildRuntimesRouteEntries(),
    ...buildCommandsRouteEntries(),
    ...buildHostAssetsRouteEntries(),
    ...buildSshRouteEntries(),
  };
}
