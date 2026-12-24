import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/data/models/ai/agent_channel_social_models.dart';
import 'package:onepanel_client/data/models/ai/agent_channel_enterprise_models.dart';
import 'package:onepanel_client/data/models/ai/agent_account_model_pool_models.dart';
import 'package:onepanel_client/data/models/ai/agent_account_models.dart';
import 'package:onepanel_client/data/models/ai/agent_core_models.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/features/ai/agents/agents_provider.dart';
import 'package:onepanel_client/data/repositories/agents_repository.dart';
import 'package:onepanel_client/features/ai/pages/ai_accounts_page.dart';
import 'package:onepanel_client/features/ai/pages/ai_account_models_page.dart';
import 'package:onepanel_client/features/ai/pages/ai_agent_channels_page.dart';
import 'package:onepanel_client/features/ai/pages/ai_hermes_sessions_page.dart';
import 'package:onepanel_client/features/ai/pages/ai_agent_skills_page.dart';
import 'package:onepanel_client/data/models/ai/agent_hermes_session_models.dart';
import 'package:onepanel_client/features/ai/pages/ai_agent_plugins_page.dart';
import 'package:onepanel_client/features/ai/pages/ai_agents_page.dart';
import 'package:onepanel_client/features/ai/pages/ai_gpu_history_page.dart';
import 'package:onepanel_client/features/ai/pages/ai_ollama_models_page.dart';
import 'package:onepanel_client/features/ai/pages/mcp_server_detail_page.dart';
import 'package:onepanel_client/l10n/generated/app_localizations.dart';
import 'package:provider/provider.dart';

class _FakeAgentsRepository extends AgentsRepository {
  _FakeAgentsRepository({this.weixinError});

  final Object? weixinError;
  @override
  Future<List<ProviderInfo>> getAgentProviders() async =>
      const <ProviderInfo>[];

  @override
  Future<PageResult<AgentItem>> pageAgents({
    int page = 1,
    int pageSize = 20,
    String? keyword,
  }) async =>
      const PageResult<AgentItem>(
        items: <AgentItem>[],
        total: 0,
        page: 1,
        pageSize: 20,
        totalPages: 0,
      );

  @override
  Future<PageResult<AgentAccountItem>> pageAccounts({
    int page = 1,
    int pageSize = 100,
    String? provider,
    String? name,
  }) async =>
      const PageResult<AgentAccountItem>(
        items: <AgentAccountItem>[],
        total: 0,
        page: 1,
        pageSize: 20,
        totalPages: 0,
      );

  @override
  Future<List<AgentAccountModel>> listAgentAccountModels(int accountId) async =>
      const <AgentAccountModel>[
        AgentAccountModel(recordId: 1, id: 'gpt-4o', name: 'GPT-4o'),
      ];

  @override
  Future<AgentFeishuConfig> getFeishuConfig(int agentId) async =>
      const AgentFeishuConfig();

  @override
  Future<AgentTelegramConfig> getTelegramConfig(int agentId) async =>
      const AgentTelegramConfig();

  @override
  Future<AgentDiscordConfig> getDiscordConfig(int agentId) async =>
      const AgentDiscordConfig();

  @override
  Future<AgentWecomConfig> getWecomConfig(int agentId) async =>
      const AgentWecomConfig();

  @override
  Future<AgentDingTalkConfig> getDingTalkConfig(int agentId) async =>
      const AgentDingTalkConfig();

  @override
  Future<AgentQQBotConfig> getQQBotConfig(int agentId) async =>
      const AgentQQBotConfig();

  @override
  Future<bool> getWeixinChannelEnabled(int agentId) async {
    if (weixinError != null) {
      throw weixinError!;
    }
    return false;
  }

  @override
  Future<bool> checkAgentPlugin(int agentId, String type) async => true;

  @override
  Future<List<AgentDeleteCheckResource>> checkAgentDelete(int agentId) async =>
      const <AgentDeleteCheckResource>[];

  @override
  Future<void> unbindAgentWebsite(int agentId) async {}

  @override
  Future<List<AgentHermesChatSessionItem>> listHermesChatSessions(
    int agentId,
  ) async =>
      const <AgentHermesChatSessionItem>[
        AgentHermesChatSessionItem(
          id: 's1',
          title: 'Session one',
          model: 'gpt-4o',
          messageCount: 3,
        ),
      ];
}

class _NoopAgentsProvider extends AgentsProvider {
  _NoopAgentsProvider() : super(repository: _FakeAgentsRepository());

  @override
  Future<void> loadInitial() async {}
}

Widget _wrap(Widget child, {AgentsProvider? agentsProvider}) {
  return MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('en'),
    home: ChangeNotifierProvider<AgentsProvider>(
      create: (_) =>
          agentsProvider ?? AgentsProvider(repository: _FakeAgentsRepository()),
      child: child,
    ),
  );
}

void main() {
  testWidgets('AI 账户页呈现页面骨架', (tester) async {
    await tester.pumpWidget(_wrap(const AiAccountsPage()));
    await tester.pump();

    expect(find.byType(AiAccountsPage), findsOneWidget);
  });

  testWidgets('AI 智能体页呈现页面骨架', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AiAgentsPage(),
        agentsProvider: _NoopAgentsProvider(),
      ),
    );
    await tester.pump();

    expect(find.byType(AiAgentsPage), findsOneWidget);
  });

  testWidgets('智能体插件页呈现页面骨架', (tester) async {
    await tester.pumpWidget(
      _wrap(const AiAgentPluginsPage(agentId: 'agent-1')),
    );
    await tester.pump();

    expect(find.byType(AiAgentPluginsPage), findsOneWidget);
  });

  testWidgets('GPU 历史页呈现标题', (tester) async {
    await tester.pumpWidget(_wrap(const AiGpuHistoryPage()));
    await tester.pump();

    expect(find.byType(AiGpuHistoryPage), findsOneWidget);
  });

  testWidgets('Ollama 模型页呈现标题', (tester) async {
    await tester.pumpWidget(_wrap(const AiOllamaModelsPage()));
    await tester.pump();

    expect(find.byType(AiOllamaModelsPage), findsOneWidget);
  });

  testWidgets('MCP 服务详情页呈现服务名', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const McpServerDetailPage(
          serverId: 1,
          serverName: 'filesystem',
        ),
      ),
    );
    await tester.pump();

    expect(find.textContaining('filesystem'), findsWidgets);
  });

  testWidgets('账户模型管理页呈现模型列表', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AiAccountModelsPage(accountId: 2, accountName: 'Account A'),
      ),
    );
    await tester.pump();

    expect(find.byType(AiAccountModelsPage), findsOneWidget);
    expect(find.textContaining('Account A'), findsWidgets);
  });

  testWidgets('智能体渠道页呈现飞书与 Telegram', (tester) async {
    await tester.pumpWidget(
      _wrap(const AiAgentChannelsPage(agentId: 1)),
    );
    await tester.pump();

    expect(find.byType(AiAgentChannelsPage), findsOneWidget);
    expect(find.textContaining('Feishu'), findsOneWidget);
    expect(find.textContaining('Telegram'), findsOneWidget);
  });

  testWidgets('OpenClaw 智能体渠道页在微信接口不支持时仍正常呈现全部渠道', (tester) async {
    final repo = _FakeAgentsRepository(
      weixinError: StateError('openclaw does not support'),
    );
    await tester.pumpWidget(
      _wrap(
        const AiAgentChannelsPage(agentId: 2, agentType: 'openclaw'),
        agentsProvider: AgentsProvider(repository: repo),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Feishu'), findsOneWidget);
    expect(find.textContaining('Telegram'), findsOneWidget);
    expect(find.textContaining('openclaw does not support'), findsNothing);
  });

  testWidgets('Hermes 会话页呈现会话列表', (tester) async {
    await tester.pumpWidget(
      _wrap(const AiHermesSessionsPage(agentId: 1)),
    );
    await tester.pump();

    expect(find.byType(AiHermesSessionsPage), findsOneWidget);
    expect(find.textContaining('Session one'), findsOneWidget);
  });

  testWidgets('已安装技能页呈现页面骨架', (tester) async {
    await tester.pumpWidget(
      _wrap(const AiAgentSkillsPage(agentName: 'Agent A')),
    );
    await tester.pump();

    expect(find.byType(AiAgentSkillsPage), findsOneWidget);
    expect(find.textContaining('Agent A'), findsOneWidget);
  });
}
