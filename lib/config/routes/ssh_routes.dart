// SSH 管理相关路由。
import 'package:onepanel_client/config/app_route_constants.dart';
import 'package:onepanel_client/config/routes/route_entry_helpers.dart';
import 'package:onepanel_client/features/ssh/pages/ssh_certs_page.dart';
import 'package:onepanel_client/features/ssh/pages/ssh_logs_page.dart';
import 'package:onepanel_client/features/ssh/pages/ssh_sessions_page.dart';
import 'package:onepanel_client/features/ssh/pages/ssh_settings_page.dart';
import 'package:onepanel_client/features/ssh/providers/ssh_certs_provider.dart';
import 'package:onepanel_client/features/ssh/providers/ssh_logs_provider.dart';
import 'package:onepanel_client/features/ssh/providers/ssh_sessions_provider.dart';
import 'package:onepanel_client/features/ssh/providers/ssh_settings_provider.dart';
import 'package:onepanel_client/ui/routing/route_registry.dart';
import 'package:provider/provider.dart';

Map<String, RouteEntry> buildSshRouteEntries() {
  return <String, RouteEntry>{
    AppRoutes.ssh: shellAwareModuleEntry(
      routeName: AppRoutes.ssh,
      defaultBuilder: (_, __) => ChangeNotifierProvider<SshSettingsProvider>(
        create: (_) => SshSettingsProvider(),
        child: const SshSettingsPage(),
      ),
    ),
    AppRoutes.sshCerts: shellAwareModuleEntry(
      routeName: AppRoutes.sshCerts,
      defaultBuilder: (_, __) => ChangeNotifierProvider<SshCertsProvider>(
        create: (_) => SshCertsProvider(),
        child: const SshCertsPage(),
      ),
    ),
    AppRoutes.sshLogs: shellAwareModuleEntry(
      routeName: AppRoutes.sshLogs,
      defaultBuilder: (_, __) => ChangeNotifierProvider<SshLogsProvider>(
        create: (_) => SshLogsProvider(),
        child: const SshLogsPage(),
      ),
    ),
    AppRoutes.sshSessions: shellAwareModuleEntry(
      routeName: AppRoutes.sshSessions,
      defaultBuilder: (_, __) => ChangeNotifierProvider<SshSessionsProvider>(
        create: (_) => SshSessionsProvider(),
        child: const SshSessionsPage(),
      ),
    ),
  };
}
