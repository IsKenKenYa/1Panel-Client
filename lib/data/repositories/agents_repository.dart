import 'package:onepanel_client/api/v2/ai_v2.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/data/models/ai/agent_models.dart';
import 'package:onepanel_client/data/models/ai/agent_hermes_session_models.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/repositories/page_result_fallbacks.dart';

class AgentsRepository {
  AgentsRepository({ApiClientManager? clientManager})
      : _clientManager = clientManager ?? ApiClientManager.instance;

  final ApiClientManager _clientManager;

  Future<AIV2Api> _getApi() => _clientManager.getAiApi();

  Future<List<Map<String, dynamic>>> listAgentPlugins(
    Map<String, dynamic> request,
  ) async {
    final api = await _getApi();
    return (await api.listAgentPlugins(request)).data ?? [];
  }

  Future<bool> checkAgentPlugin(int agentId, String type) async {
    final api = await _getApi();
    final response = await api.checkAgentPlugin(
      AgentPluginCheckReq(agentId: agentId, type: type),
    );
    return response.data?.installed ?? false;
  }

  Future<void> installAgentPlugin(
    int agentId,
    String type,
    String taskId,
  ) async {
    final api = await _getApi();
    await api.installAgentPlugin(
      AgentPluginInstallReq(agentId: agentId, type: type, taskID: taskId),
    );
  }

  Future<List<Map<String, dynamic>>> searchAgentPlugins(
    Map<String, dynamic> request,
  ) async {
    final api = await _getApi();
    return (await api.searchAgentPlugins(request)).data ?? [];
  }

  Future<void> operateAgentPlugin(Map<String, dynamic> request) async {
    final api = await _getApi();
    await api.operateAgentPlugin(request);
  }

  Future<void> installAgentMarketPlugin(Map<String, dynamic> request) async {
    final api = await _getApi();
    await api.installAgentMarketPlugin(request);
  }

  Future<PageResult<AgentItem>> pageAgents({
    int page = 1,
    int pageSize = 20,
    String? keyword,
  }) async {
    final api = await _getApi();
    final response = await api.pageAgents(
      SearchWithPage(
        page: page,
        pageSize: pageSize,
        info: keyword,
      ),
    );
    return response.data ?? emptyPageResult<AgentItem>();
  }

  Future<AgentItem> createAgent(AgentCreateReq request) async {
    final api = await _getApi();
    final response = await api.createAgent(request);
    return response.data ?? const AgentItem();
  }

  Future<void> deleteAgent(AgentDeleteReq request) async {
    final api = await _getApi();
    await api.deleteAgent(request);
  }

  Future<void> resetAgentToken(int id) async {
    final api = await _getApi();
    await api.resetAgentToken(AgentTokenResetReq(id: id));
  }

  Future<void> updateAgentModelConfig({
    required int agentId,
    required int accountId,
    required String model,
  }) async {
    final api = await _getApi();
    await api.updateAgentModelConfig(
      AgentModelConfigUpdateReq(
        agentId: agentId,
        accountId: accountId,
        model: model,
      ),
    );
  }

  Future<List<AgentAccountModel>> listAgentAccountModels(int accountId) async {
    final api = await _getApi();
    final response =
        await api.getAgentAccountModels(AgentAccountModelReq(accountId: accountId));
    return response.data ?? const <AgentAccountModel>[];
  }

  Future<void> createAgentAccountModel(
    int accountId,
    AgentAccountModel model,
  ) async {
    final api = await _getApi();
    await api.createAgentAccountModel(
      AgentAccountModelCreateReq(accountId: accountId, model: model),
    );
  }

  Future<void> updateAgentAccountModel(
    int accountId,
    AgentAccountModel model,
  ) async {
    final api = await _getApi();
    await api.updateAgentAccountModel(
      AgentAccountModelUpdateReq(
        accountId: accountId,
        models: <AgentAccountModel>[model],
      ),
    );
  }

  /// 批量更新 Agent 账户模型列表并支持指定 verifyModel（1Panel v2.6.1）。
  Future<void> updateAgentAccountModels(
    AgentAccountModelUpdateReq request,
  ) async {
    final api = await _getApi();
    await api.updateAgentAccountModel(request);
  }

  Future<void> deleteAgentAccountModel(int accountId, int recordId) async {
    final api = await _getApi();
    await api.deleteAgentAccountModel(
      AgentAccountModelDeleteReq(accountId: accountId, recordId: recordId),
    );
  }

  Future<AgentOverview> getAgentOverview(int agentId) async {
    final api = await _getApi();
    final response = await api.getAgentOverview(AgentOverviewReq(agentId: agentId));
    return response.data ?? const AgentOverview();
  }

  Future<List<ProviderInfo>> getAgentProviders() async {
    final api = await _getApi();
    final response = await api.getAgentProviders();
    return response.data ?? const <ProviderInfo>[];
  }

  Future<PageResult<AgentAccountItem>> pageAccounts({
    int page = 1,
    int pageSize = 20,
    String provider = '',
    String name = '',
  }) async {
    final api = await _getApi();
    final response = await api.pageAgentAccounts(
      AgentAccountSearch(
        page: page,
        pageSize: pageSize,
        provider: provider,
        name: name,
      ),
    );
    return response.data ?? emptyPageResult<AgentAccountItem>();
  }

  Future<void> createAccount(AgentAccountCreateReq request) async {
    final api = await _getApi();
    await api.createAgentAccount(request);
  }

  Future<void> updateAccount(AgentAccountUpdateReq request) async {
    final api = await _getApi();
    await api.updateAgentAccount(request);
  }

  Future<void> verifyAccount(AgentAccountVerifyReq request) async {
    final api = await _getApi();
    await api.verifyAgentAccount(request);
  }

  Future<void> deleteAccount(int id) async {
    final api = await _getApi();
    await api.deleteAgentAccount(AgentAccountDeleteReq(id: id));
  }

  Future<List<AgentSkillItem>> listSkills(int agentId) async {
    final api = await _getApi();
    final response = await api.listAgentSkills(AgentSkillsReq(agentId: agentId));
    return response.data ?? const <AgentSkillItem>[];
  }

  Future<List<AgentSkillSearchItem>> searchSkills({
    required int agentId,
    required String source,
    required String keyword,
  }) async {
    final api = await _getApi();
    final response = await api.searchAgentSkills(
      AgentSkillSearchReq(
        agentId: agentId,
        source: source,
        keyword: keyword,
      ),
    );
    return response.data ?? const <AgentSkillSearchItem>[];
  }

  Future<void> updateSkill({
    required int agentId,
    required String name,
    required bool enabled,
  }) async {
    final api = await _getApi();
    await api.updateAgentSkill(
      AgentSkillUpdateReq(
        agentId: agentId,
        name: name,
        enabled: enabled,
      ),
    );
  }

  Future<void> installSkill({
    required int agentId,
    required String source,
    required String slug,
    required String taskId,
  }) async {
    final api = await _getApi();
    await api.installAgentSkill(
      AgentSkillInstallReq(
        agentId: agentId,
        source: source,
        slug: slug,
        taskID: taskId,
      ),
    );
  }

  Future<AgentFeishuConfig> getFeishuConfig(int agentId) async {
    final api = await _getApi();
    final response =
        await api.getAgentFeishuConfig(AgentFeishuConfigReq(agentId: agentId));
    return response.data ?? const AgentFeishuConfig();
  }

  Future<AgentTelegramConfig> getTelegramConfig(int agentId) async {
    final api = await _getApi();
    final response = await api
        .getAgentTelegramConfig(AgentTelegramConfigReq(agentId: agentId));
    return response.data ?? const AgentTelegramConfig();
  }

  Future<void> updateFeishuConfig(AgentFeishuConfigUpdateReq request) async {
    final api = await _getApi();
    await api.updateAgentFeishuConfig(request);
  }

  Future<void> updateTelegramConfig(AgentTelegramConfigUpdateReq request) async {
    final api = await _getApi();
    await api.updateAgentTelegramConfig(request);
  }

  Future<void> updateDiscordConfig(AgentDiscordConfigUpdateReq request) async {
    final api = await _getApi();
    await api.updateAgentDiscordConfig(request);
  }

  Future<void> updateWecomConfig(AgentWecomConfigUpdateReq request) async {
    final api = await _getApi();
    await api.updateAgentWecomConfig(request);
  }

  Future<void> updateDingTalkConfig(AgentDingTalkConfigUpdateReq request) async {
    final api = await _getApi();
    await api.updateAgentDingTalkConfig(request);
  }

  Future<void> updateQQBotConfig(AgentQQBotConfigUpdateReq request) async {
    final api = await _getApi();
    await api.updateAgentQQBotConfig(request);
  }

  Future<bool> getWeixinChannelEnabled(int agentId) async {
    final api = await _getApi();
    final response = await api.getWeixinChannel(
      request: <String, dynamic>{'agentId': agentId},
    );
    return response.data?['enabled'] == true;
  }

  Future<void> loginWeixinChannel(int agentId, String taskId) async {
    final api = await _getApi();
    await api.loginAgentWeixinChannel(
      AgentWeixinLoginReq(agentId: agentId, taskID: taskId),
    );
  }

  Future<void> deleteWeixinChannel(int agentId) async {
    final api = await _getApi();
    await api.deleteAgentChannel(<String, dynamic>{
      'agentId': agentId,
      'type': 'weixin',
    });
  }

  Future<void> approveChannelPairing({
    required int agentId,
    required String type,
    required String pairingCode,
    String? accountId,
  }) async {
    final api = await _getApi();
    await api.approveAgentChannelPairing(
      AgentChannelPairingApproveReq(
        agentId: agentId,
        type: type,
        pairingCode: pairingCode,
        accountId: accountId,
      ),
    );
  }

  Future<List<AgentHermesChatSessionItem>> listHermesChatSessions(
    int agentId,
  ) async {
    final api = await _getApi();
    return (await api.searchHermesChatSessions(agentId)).data ??
        const <AgentHermesChatSessionItem>[];
  }

  Future<void> deleteHermesChatSession(int agentId, String id) async {
    final api = await _getApi();
    await api.deleteHermesChatSessions(
      AgentHermesChatSessionDeleteReq(agentId: agentId, id: id),
    );
  }

  Future<void> renameHermesChatSession(
    int agentId,
    String id,
    String title,
  ) async {
    final api = await _getApi();
    await api.renameHermesChatSession(
      AgentHermesChatSessionRenameReq(
        agentId: agentId,
        id: id,
        title: title,
      ),
    );
  }

  Future<List<AgentDeleteCheckResource>> checkAgentDelete(int agentId) async {
    final api = await _getApi();
    return (await api.checkAgentDelete(AgentIdReq(agentId: agentId))).data ??
        const <AgentDeleteCheckResource>[];
  }

  Future<void> unbindAgentWebsite(int agentId) async {
    final api = await _getApi();
    await api.unbindAgentWebsite(AgentIdReq(agentId: agentId));
  }

  Future<void> uninstallAgentSkill(int agentId, String name) async {
    final api = await _getApi();
    await api.uninstallAgentSkill(
      AgentSkillUninstallReq(agentId: agentId, name: name),
    );
  }

  Future<AgentDiscordConfig> getDiscordConfig(int agentId) async {
    final api = await _getApi();
    final response =
        await api.getAgentDiscordConfig(AgentDiscordConfigReq(agentId: agentId));
    return response.data ?? const AgentDiscordConfig();
  }

  Future<AgentWecomConfig> getWecomConfig(int agentId) async {
    final api = await _getApi();
    final response =
        await api.getAgentWecomConfig(AgentWecomConfigReq(agentId: agentId));
    return response.data ?? const AgentWecomConfig();
  }

  Future<AgentDingTalkConfig> getDingTalkConfig(int agentId) async {
    final api = await _getApi();
    final response = await api
        .getAgentDingTalkConfig(AgentDingTalkConfigReq(agentId: agentId));
    return response.data ?? const AgentDingTalkConfig();
  }

  Future<AgentQQBotConfig> getQQBotConfig(int agentId) async {
    final api = await _getApi();
    final response =
        await api.getAgentQQBotConfig(AgentQQBotConfigReq(agentId: agentId));
    return response.data ?? const AgentQQBotConfig();
  }

  Future<AgentSecurityConfig> getSecurityConfig(int agentId) async {
    final api = await _getApi();
    final response =
        await api.getAgentSecurityConfig(AgentSecurityConfigReq(agentId: agentId));
    return response.data ?? const AgentSecurityConfig();
  }

  Future<void> updateSecurityConfig({
    required int agentId,
    required List<String> allowedOrigins,
  }) async {
    final api = await _getApi();
    await api.updateAgentSecurityConfig(
      AgentSecurityConfigUpdateReq(
        agentId: agentId,
        allowedOrigins: allowedOrigins,
      ),
    );
  }

  Future<AgentOtherConfig> getOtherConfig(int agentId) async {
    final api = await _getApi();
    final response =
        await api.getAgentOtherConfig(AgentOtherConfigReq(agentId: agentId));
    return response.data ?? const AgentOtherConfig();
  }

  Future<void> updateOtherConfig({
    required int agentId,
    required String userTimezone,
    required bool browserEnabled,
    required String npmRegistry,
  }) async {
    final api = await _getApi();
    await api.updateAgentOtherConfig(
      AgentOtherConfigUpdateReq(
        agentId: agentId,
        userTimezone: userTimezone,
        browserEnabled: browserEnabled,
        npmRegistry: npmRegistry,
      ),
    );
  }

  Future<AgentConfigFile> getConfigFile(int agentId) async {
    final api = await _getApi();
    final response =
        await api.getAgentConfigFile(AgentConfigFileReq(agentId: agentId));
    return response.data ?? const AgentConfigFile();
  }

  Future<void> updateConfigFile({
    required int agentId,
    required String content,
  }) async {
    final api = await _getApi();
    await api.updateAgentConfigFile(
      AgentConfigFileUpdateReq(
        agentId: agentId,
        content: content,
      ),
    );
  }
}
