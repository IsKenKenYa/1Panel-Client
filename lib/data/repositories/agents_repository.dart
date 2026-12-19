import 'dart:convert';

import 'package:kenpanel_cache/read_query_cache.dart';
import 'package:onepanel_client/api/v2/ai_v2.dart';
import 'package:onepanel_client/core/cache/read_query_scope.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/data/models/ai/agent_models.dart';
import 'package:onepanel_client/data/models/ai/agent_hermes_session_models.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/repositories/page_result_fallbacks.dart';

class AgentsRepository {
  AgentsRepository({
    ApiClientManager? clientManager,
    ReadQueryCache? cache,
  })  : _clientManager = clientManager ?? ApiClientManager.instance,
        _cache = cache ?? ReadQueryCache.instance;

  final ApiClientManager _clientManager;
  final ReadQueryCache _cache;

  String _key(String serverKey, String resource) =>
      readQueryKey(serverKey, 'agents', resource);

  String _mapKey(Map<String, dynamic> request) {
    final keys = request.keys.toList()..sort();
    return jsonEncode(<String, dynamic>{for (final k in keys) k: request[k]});
  }

  Future<void> _invalidate() async {
    _cache.invalidatePrefix(_key(await readQueryServerKey(), ''));
  }

  Future<AIV2Api> _getApi() => _clientManager.getAiApi();

  Future<List<Map<String, dynamic>>> listAgentPlugins(
    Map<String, dynamic> request,
  ) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<Map<String, dynamic>>>(
      key: _key(serverKey, 'plugins|${_mapKey(request)}'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _getApi();
        return (await api.listAgentPlugins(request)).data ?? [];
      },
    );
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
    await _invalidate();
  }

  Future<List<Map<String, dynamic>>> searchAgentPlugins(
    Map<String, dynamic> request,
  ) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<Map<String, dynamic>>>(
      key: _key(serverKey, 'pluginsSearch|${_mapKey(request)}'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _getApi();
        return (await api.searchAgentPlugins(request)).data ?? [];
      },
    );
  }

  Future<void> operateAgentPlugin(Map<String, dynamic> request) async {
    final api = await _getApi();
    await api.operateAgentPlugin(request);
    await _invalidate();
  }

  Future<void> installAgentMarketPlugin(Map<String, dynamic> request) async {
    final api = await _getApi();
    await api.installAgentMarketPlugin(request);
    await _invalidate();
  }

  Future<PageResult<AgentItem>> pageAgents({
    int page = 1,
    int pageSize = 20,
    String? keyword,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<PageResult<AgentItem>>(
      key: _key(serverKey, 'page|$page|$pageSize|${keyword ?? ''}'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _getApi();
        final response = await api.pageAgents(
          SearchWithPage(
            page: page,
            pageSize: pageSize,
            info: keyword,
          ),
        );
        return response.data ?? emptyPageResult<AgentItem>();
      },
    );
  }

  Future<AgentItem> createAgent(AgentCreateReq request) async {
    final api = await _getApi();
    final response = await api.createAgent(request);
    await _invalidate();
    return response.data ?? const AgentItem();
  }

  Future<void> deleteAgent(AgentDeleteReq request) async {
    final api = await _getApi();
    await api.deleteAgent(request);
    await _invalidate();
  }

  Future<void> resetAgentToken(int id) async {
    final api = await _getApi();
    await api.resetAgentToken(AgentTokenResetReq(id: id));
    await _invalidate();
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
    await _invalidate();
  }

  Future<List<AgentAccountModel>> listAgentAccountModels(int accountId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<AgentAccountModel>>(
      key: _key(serverKey, 'accountModels|$accountId'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _getApi();
        final response = await api
            .getAgentAccountModels(AgentAccountModelReq(accountId: accountId));
        return response.data ?? const <AgentAccountModel>[];
      },
    );
  }

  Future<void> createAgentAccountModel(
    int accountId,
    AgentAccountModel model,
  ) async {
    final api = await _getApi();
    await api.createAgentAccountModel(
      AgentAccountModelCreateReq(accountId: accountId, model: model),
    );
    await _invalidate();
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
    await _invalidate();
  }

  /// 批量更新 Agent 账户模型列表并支持指定 verifyModel（1Panel v2.6.1）。
  Future<void> updateAgentAccountModels(
    AgentAccountModelUpdateReq request,
  ) async {
    final api = await _getApi();
    await api.updateAgentAccountModel(request);
    await _invalidate();
  }

  Future<void> deleteAgentAccountModel(int accountId, int recordId) async {
    final api = await _getApi();
    await api.deleteAgentAccountModel(
      AgentAccountModelDeleteReq(accountId: accountId, recordId: recordId),
    );
    await _invalidate();
  }

  Future<AgentOverview> getAgentOverview(int agentId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<AgentOverview>(
      key: _key(serverKey, 'overview|$agentId'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _getApi();
        final response =
            await api.getAgentOverview(AgentOverviewReq(agentId: agentId));
        return response.data ?? const AgentOverview();
      },
    );
  }

  Future<List<ProviderInfo>> getAgentProviders() async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<ProviderInfo>>(
      key: _key(serverKey, 'providers'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await _getApi();
        final response = await api.getAgentProviders();
        return response.data ?? const <ProviderInfo>[];
      },
    );
  }

  Future<PageResult<AgentAccountItem>> pageAccounts({
    int page = 1,
    int pageSize = 20,
    String provider = '',
    String name = '',
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<PageResult<AgentAccountItem>>(
      key: _key(serverKey, 'accounts|$page|$pageSize|$provider|$name'),
      ttl: ReadQueryTtl.list,
      load: () async {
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
      },
    );
  }

  Future<void> createAccount(AgentAccountCreateReq request) async {
    final api = await _getApi();
    await api.createAgentAccount(request);
    await _invalidate();
  }

  Future<void> updateAccount(AgentAccountUpdateReq request) async {
    final api = await _getApi();
    await api.updateAgentAccount(request);
    await _invalidate();
  }

  Future<void> verifyAccount(AgentAccountVerifyReq request) async {
    final api = await _getApi();
    await api.verifyAgentAccount(request);
  }

  Future<void> deleteAccount(int id) async {
    final api = await _getApi();
    await api.deleteAgentAccount(AgentAccountDeleteReq(id: id));
    await _invalidate();
  }

  Future<List<AgentSkillItem>> listSkills(int agentId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<AgentSkillItem>>(
      key: _key(serverKey, 'skills|$agentId'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _getApi();
        final response =
            await api.listAgentSkills(AgentSkillsReq(agentId: agentId));
        return response.data ?? const <AgentSkillItem>[];
      },
    );
  }

  Future<List<AgentSkillSearchItem>> searchSkills({
    required int agentId,
    required String source,
    required String keyword,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<AgentSkillSearchItem>>(
      key: _key(serverKey, 'skillsSearch|$agentId|$source|$keyword'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _getApi();
        final response = await api.searchAgentSkills(
          AgentSkillSearchReq(
            agentId: agentId,
            source: source,
            keyword: keyword,
          ),
        );
        return response.data ?? const <AgentSkillSearchItem>[];
      },
    );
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
    await _invalidate();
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
    await _invalidate();
  }

  Future<AgentFeishuConfig> getFeishuConfig(int agentId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<AgentFeishuConfig>(
      key: _key(serverKey, 'feishu|$agentId'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await _getApi();
        final response = await api
            .getAgentFeishuConfig(AgentFeishuConfigReq(agentId: agentId));
        return response.data ?? const AgentFeishuConfig();
      },
    );
  }

  Future<AgentTelegramConfig> getTelegramConfig(int agentId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<AgentTelegramConfig>(
      key: _key(serverKey, 'telegram|$agentId'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await _getApi();
        final response = await api
            .getAgentTelegramConfig(AgentTelegramConfigReq(agentId: agentId));
        return response.data ?? const AgentTelegramConfig();
      },
    );
  }

  Future<void> updateFeishuConfig(AgentFeishuConfigUpdateReq request) async {
    final api = await _getApi();
    await api.updateAgentFeishuConfig(request);
    await _invalidate();
  }

  Future<void> updateTelegramConfig(AgentTelegramConfigUpdateReq request) async {
    final api = await _getApi();
    await api.updateAgentTelegramConfig(request);
    await _invalidate();
  }

  Future<void> updateDiscordConfig(AgentDiscordConfigUpdateReq request) async {
    final api = await _getApi();
    await api.updateAgentDiscordConfig(request);
    await _invalidate();
  }

  Future<void> updateWecomConfig(AgentWecomConfigUpdateReq request) async {
    final api = await _getApi();
    await api.updateAgentWecomConfig(request);
    await _invalidate();
  }

  Future<void> updateDingTalkConfig(AgentDingTalkConfigUpdateReq request) async {
    final api = await _getApi();
    await api.updateAgentDingTalkConfig(request);
    await _invalidate();
  }

  Future<void> updateQQBotConfig(AgentQQBotConfigUpdateReq request) async {
    final api = await _getApi();
    await api.updateAgentQQBotConfig(request);
    await _invalidate();
  }

  Future<bool> getWeixinChannelEnabled(int agentId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<bool>(
      key: _key(serverKey, 'weixin|$agentId'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await _getApi();
        final response = await api.getWeixinChannel(
          request: <String, dynamic>{'agentId': agentId},
        );
        return response.data?['enabled'] == true;
      },
    );
  }

  Future<void> loginWeixinChannel(int agentId, String taskId) async {
    final api = await _getApi();
    await api.loginAgentWeixinChannel(
      AgentWeixinLoginReq(agentId: agentId, taskID: taskId),
    );
    await _invalidate();
  }

  Future<void> deleteWeixinChannel(int agentId) async {
    final api = await _getApi();
    await api.deleteAgentChannel(<String, dynamic>{
      'agentId': agentId,
      'type': 'weixin',
    });
    await _invalidate();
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
    await _invalidate();
  }

  Future<List<AgentHermesChatSessionItem>> listHermesChatSessions(
    int agentId,
  ) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<AgentHermesChatSessionItem>>(
      key: _key(serverKey, 'hermesSessions|$agentId'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _getApi();
        return (await api.searchHermesChatSessions(agentId)).data ??
            const <AgentHermesChatSessionItem>[];
      },
    );
  }

  Future<void> deleteHermesChatSession(int agentId, String id) async {
    final api = await _getApi();
    await api.deleteHermesChatSessions(
      AgentHermesChatSessionDeleteReq(agentId: agentId, id: id),
    );
    await _invalidate();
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
    await _invalidate();
  }

  Future<List<AgentDeleteCheckResource>> checkAgentDelete(int agentId) async {
    final api = await _getApi();
    return (await api.checkAgentDelete(AgentIdReq(agentId: agentId))).data ??
        const <AgentDeleteCheckResource>[];
  }

  Future<void> unbindAgentWebsite(int agentId) async {
    final api = await _getApi();
    await api.unbindAgentWebsite(AgentIdReq(agentId: agentId));
    await _invalidate();
  }

  Future<void> uninstallAgentSkill(int agentId, String name) async {
    final api = await _getApi();
    await api.uninstallAgentSkill(
      AgentSkillUninstallReq(agentId: agentId, name: name),
    );
    await _invalidate();
  }

  Future<AgentDiscordConfig> getDiscordConfig(int agentId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<AgentDiscordConfig>(
      key: _key(serverKey, 'discord|$agentId'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await _getApi();
        final response = await api
            .getAgentDiscordConfig(AgentDiscordConfigReq(agentId: agentId));
        return response.data ?? const AgentDiscordConfig();
      },
    );
  }

  Future<AgentWecomConfig> getWecomConfig(int agentId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<AgentWecomConfig>(
      key: _key(serverKey, 'wecom|$agentId'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await _getApi();
        final response = await api
            .getAgentWecomConfig(AgentWecomConfigReq(agentId: agentId));
        return response.data ?? const AgentWecomConfig();
      },
    );
  }

  Future<AgentDingTalkConfig> getDingTalkConfig(int agentId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<AgentDingTalkConfig>(
      key: _key(serverKey, 'dingtalk|$agentId'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await _getApi();
        final response = await api
            .getAgentDingTalkConfig(AgentDingTalkConfigReq(agentId: agentId));
        return response.data ?? const AgentDingTalkConfig();
      },
    );
  }

  Future<AgentQQBotConfig> getQQBotConfig(int agentId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<AgentQQBotConfig>(
      key: _key(serverKey, 'qqbot|$agentId'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await _getApi();
        final response = await api
            .getAgentQQBotConfig(AgentQQBotConfigReq(agentId: agentId));
        return response.data ?? const AgentQQBotConfig();
      },
    );
  }

  Future<AgentSecurityConfig> getSecurityConfig(int agentId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<AgentSecurityConfig>(
      key: _key(serverKey, 'security|$agentId'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await _getApi();
        final response = await api
            .getAgentSecurityConfig(AgentSecurityConfigReq(agentId: agentId));
        return response.data ?? const AgentSecurityConfig();
      },
    );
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
    await _invalidate();
  }

  Future<AgentOtherConfig> getOtherConfig(int agentId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<AgentOtherConfig>(
      key: _key(serverKey, 'other|$agentId'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await _getApi();
        final response = await api
            .getAgentOtherConfig(AgentOtherConfigReq(agentId: agentId));
        return response.data ?? const AgentOtherConfig();
      },
    );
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
    await _invalidate();
  }

  Future<AgentConfigFile> getConfigFile(int agentId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<AgentConfigFile>(
      key: _key(serverKey, 'configFile|$agentId'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await _getApi();
        final response = await api
            .getAgentConfigFile(AgentConfigFileReq(agentId: agentId));
        return response.data ?? const AgentConfigFile();
      },
    );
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
    await _invalidate();
  }
}
