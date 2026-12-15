// AI 管理模块相关路由。
import 'package:onepanel_client/config/app_route_constants.dart';
import 'package:onepanel_client/config/app_router_pages.dart';
import 'package:onepanel_client/config/routes/route_entry_helpers.dart';
import 'package:onepanel_client/features/ai/pages/ai_accounts_page.dart';
import 'package:onepanel_client/features/ai/pages/ai_agent_plugins_page.dart';
import 'package:onepanel_client/features/ai/pages/ai_agents_page.dart';
import 'package:onepanel_client/features/ai/pages/ai_gpu_history_page.dart';
import 'package:onepanel_client/features/ai/pages/ai_ollama_models_page.dart';
import 'package:onepanel_client/features/ai/pages/mcp_server_detail_page.dart';
import 'package:onepanel_client/features/shell/module_registry.dart';
import 'package:onepanel_client/ui/routing/route_registry.dart';

Map<String, RouteEntry> buildAiRouteEntries() {
  return <String, RouteEntry>{
    AppRoutes.ai: shellAwareModuleEntry(
      routeName: AppRoutes.ai,
      // Delegate to ModuleRegistry.buildAiModule so provider registration
      // has a single source of truth (architecture review candidate ⑧).
      defaultBuilder: (context, _) => ModuleRegistry.buildAiModule(context),
    ),
    AppRoutes.aiAccounts: shellAwareModuleEntry(
      routeName: AppRoutes.aiAccounts,
      defaultBuilder: (_, __) => const AiAccountsPage(),
    ),
    AppRoutes.aiOllamaModels: shellAwareModuleEntry(
      routeName: AppRoutes.aiOllamaModels,
      defaultBuilder: (_, __) => const AiOllamaModelsPage(),
    ),
    AppRoutes.aiAgents: shellAwareModuleEntry(
      routeName: AppRoutes.aiAgents,
      defaultBuilder: (_, __) => const AiAgentsPage(),
    ),
    AppRoutes.aiGpuHistory: shellAwareModuleEntry(
      routeName: AppRoutes.aiGpuHistory,
      defaultBuilder: (_, __) => const AiGpuHistoryPage(),
    ),
    AppRoutes.mcpServerDetail: shellAwareModuleEntry(
      routeName: AppRoutes.mcpServerDetail,
      defaultBuilder: (_, settings) {
        final arg =
            readRouteArg<Map<String, dynamic>>(settings.arguments) ?? const {};
        final serverId = arg['serverId'] as int?;
        if (serverId == null) {
          return const NotFoundPage();
        }
        return McpServerDetailPage(
          serverId: serverId,
          serverName: arg['serverName']?.toString() ?? '',
        );
      },
    ),
    AppRoutes.aiAgentPlugins: shellAwareModuleEntry(
      routeName: AppRoutes.aiAgentPlugins,
      defaultBuilder: (_, settings) {
        final arg =
            readRouteArg<Map<String, dynamic>>(settings.arguments) ?? const {};
        final agentId = arg['agentId'];
        if (agentId == null) {
          return const NotFoundPage();
        }
        return AiAgentPluginsPage(agentId: agentId.toString());
      },
    ),
  };
}
