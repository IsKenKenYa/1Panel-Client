// 工具箱相关路由。
import 'package:onepanel_client/config/app_route_constants.dart';
import 'package:onepanel_client/config/routes/route_entry_helpers.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/features/toolbox/pages/toolbox_center_page.dart';
import 'package:onepanel_client/features/toolbox/pages/toolbox_clam_page.dart';
import 'package:onepanel_client/features/toolbox/pages/toolbox_device_page.dart';
import 'package:onepanel_client/features/toolbox/pages/toolbox_disk_page.dart';
import 'package:onepanel_client/features/toolbox/pages/toolbox_fail2ban_page.dart';
import 'package:onepanel_client/features/toolbox/pages/toolbox_ftp_page.dart';
import 'package:onepanel_client/features/toolbox/pages/toolbox_host_tool_page.dart';
import 'package:onepanel_client/features/toolbox/pages/toolbox_supervisor_page.dart';
import 'package:onepanel_client/features/toolbox/pages/toolbox_system_page.dart';
import 'package:onepanel_client/features/toolbox/providers/toolbox_clam_provider.dart';
import 'package:onepanel_client/features/toolbox/providers/toolbox_device_provider.dart';
import 'package:onepanel_client/features/toolbox/providers/toolbox_disk_provider.dart';
import 'package:onepanel_client/features/toolbox/providers/toolbox_fail2ban_provider.dart';
import 'package:onepanel_client/features/toolbox/providers/toolbox_ftp_provider.dart';
import 'package:onepanel_client/features/toolbox/providers/toolbox_host_tool_provider.dart';
import 'package:onepanel_client/features/toolbox/providers/toolbox_system_provider.dart';
import 'package:onepanel_client/features/toolbox/widgets/toolbox_server_scope.dart';
import 'package:onepanel_client/ui/routing/route_registry.dart';
import 'package:provider/provider.dart';

Map<String, RouteEntry> buildToolboxRouteEntries() {
  return <String, RouteEntry>{
    AppRoutes.toolbox: shellAwareModuleEntry(
      routeName: AppRoutes.toolbox,
      defaultBuilder: (_, __) => const ToolboxCenterPage(),
    ),
    AppRoutes.toolboxDevice: shellAwareModuleEntry(
      routeName: AppRoutes.toolboxDevice,
      defaultBuilder: (_, __) =>
          ChangeNotifierProvider<ToolboxDeviceProvider>(
        create: (_) => ToolboxDeviceProvider(),
        child: const ToolboxDevicePage(),
      ),
    ),
    AppRoutes.toolboxDisk: shellAwareModuleEntry(
      routeName: AppRoutes.toolboxDisk,
      defaultBuilder: (context, _) => ToolboxServerScope<ToolboxDiskProvider>(
        title: context.l10n.toolboxDiskTitle,
        create: (id) => ToolboxDiskProvider(serverId: id),
        child: const ToolboxDiskPage(),
      ),
    ),
    AppRoutes.toolboxSystem: shellAwareModuleEntry(
      routeName: AppRoutes.toolboxSystem,
      defaultBuilder: (context, _) => ToolboxServerScope<ToolboxSystemProvider>(
        title: context.l10n.toolboxSystemTitle,
        create: (id) => ToolboxSystemProvider(),
        child: const ToolboxSystemPage(),
      ),
    ),
    AppRoutes.toolboxClam: shellAwareModuleEntry(
      routeName: AppRoutes.toolboxClam,
      defaultBuilder: (context, _) => ToolboxServerScope<ToolboxClamProvider>(
        title: context.l10n.toolboxClamTitle,
        create: (id) => ToolboxClamProvider(serverId: id),
        child: const ToolboxClamPage(),
      ),
    ),
    AppRoutes.toolboxFail2ban: shellAwareModuleEntry(
      routeName: AppRoutes.toolboxFail2ban,
      defaultBuilder: (context, _) =>
          ToolboxServerScope<ToolboxFail2banProvider>(
        title: context.l10n.toolboxFail2banTitle,
        create: (id) => ToolboxFail2banProvider(serverId: id),
        child: const ToolboxFail2banPage(),
      ),
    ),
    AppRoutes.toolboxFtp: shellAwareModuleEntry(
      routeName: AppRoutes.toolboxFtp,
      defaultBuilder: (_, __) => ChangeNotifierProvider<ToolboxFtpProvider>(
        create: (_) => ToolboxFtpProvider(),
        child: const ToolboxFtpPage(),
      ),
    ),
    AppRoutes.toolboxHostTool: shellAwareModuleEntry(
      routeName: AppRoutes.toolboxHostTool,
      defaultBuilder: (context, _) =>
          ToolboxServerScope<ToolboxHostToolProvider>(
        title: context.l10n.toolboxHostToolTitle,
        create: (id) => ToolboxHostToolProvider(serverId: id),
        child: const ToolboxHostToolPage(),
      ),
    ),
    AppRoutes.toolboxSupervisor: shellAwareModuleEntry(
      routeName: AppRoutes.toolboxSupervisor,
      defaultBuilder: (_, __) => const ToolboxSupervisorPage(),
    ),
  };
}
