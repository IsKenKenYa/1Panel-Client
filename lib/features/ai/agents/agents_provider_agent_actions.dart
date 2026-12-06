part of 'agents_provider.dart';

extension AgentsProviderAgentActions on AgentsProvider {
  Future<bool> createAgentSimple({
    required String name,
    required String appVersion,
    required int webUIPort,
    required String agentType,
    int? accountId,
    String? model,
    String? token,
  }) async {
    _isMutating = true;
    _error = null;
    _emitChange();

    try {
      final request = AgentCreateReq(
        name: name,
        appVersion: appVersion,
        webUIPort: webUIPort,
        // openclaw agents require a restrictive CORS origin to prevent
        // the embedded web UI from being loaded by third-party sites.
        allowedOrigins: agentType == 'openclaw'
            ? <String>['http://127.0.0.1:$webUIPort']
            : null,
        agentType: agentType,
        model: model,
        accountId: accountId,
        token: token,
        taskID: DateTime.now().millisecondsSinceEpoch.toString(),
        advanced: true,
        containerName: '',
        allowPort: true,
        specifyIP: '',
        restartPolicy: 'unless-stopped',
        cpuQuota: 0,
        memoryLimit: 0,
        memoryUnit: 'M',
        pullImage: true,
        editCompose: false,
        dockerCompose: '',
      );
      final created = await _repository.createAgent(request);
      await _loadAgents();
      await selectAgent(created, notifyBeforeLoad: false);
      return true;
    } catch (error, stackTrace) {
      _captureError(error, stackTrace, 'create agent failed');
      return false;
    } finally {
      _isMutating = false;
      _emitChange();
    }
  }

  Future<bool> deleteAgent(int id, {bool forceDelete = false}) async {
    _isMutating = true;
    _error = null;
    _emitChange();

    try {
      await _repository.deleteAgent(
        AgentDeleteReq(
          id: id,
          taskID: DateTime.now().millisecondsSinceEpoch.toString(),
          forceDelete: forceDelete,
        ),
      );
      if (_selectedAgent?.id == id) {
        _selectedAgent = null;
      }
      await _loadAgents();
      if (_selectedAgent == null && _agents.isNotEmpty) {
        await selectAgent(_agents.first, notifyBeforeLoad: false);
      }
      return true;
    } catch (error, stackTrace) {
      _captureError(error, stackTrace, 'delete agent failed');
      return false;
    } finally {
      _isMutating = false;
      _emitChange();
    }
  }

  Future<bool> resetAgentToken(int id) async {
    _isMutating = true;
    _error = null;
    _emitChange();
    try {
      await _repository.resetAgentToken(id);
      await _loadAgents();
      return true;
    } catch (error, stackTrace) {
      _captureError(error, stackTrace, 'reset agent token failed');
      return false;
    } finally {
      _isMutating = false;
      _emitChange();
    }
  }

  Future<bool> updateAgentModelConfig({
    required int agentId,
    required int accountId,
    required String model,
  }) async {
    _isMutating = true;
    _error = null;
    _emitChange();
    try {
      await _repository.updateAgentModelConfig(
        agentId: agentId,
        accountId: accountId,
        model: model,
      );
      await _loadAgents();
      return true;
    } catch (error, stackTrace) {
      _captureError(error, stackTrace, 'update agent model config failed');
      return false;
    } finally {
      _isMutating = false;
      _emitChange();
    }
  }

  Future<AgentFeishuConfig> fetchFeishuConfig(int agentId) {
    return _repository.getFeishuConfig(agentId);
  }

  Future<AgentTelegramConfig> fetchTelegramConfig(int agentId) {
    return _repository.getTelegramConfig(agentId);
  }

  Future<AgentDiscordConfig> fetchDiscordConfig(int agentId) {
    return _repository.getDiscordConfig(agentId);
  }

  Future<AgentWecomConfig> fetchWecomConfig(int agentId) {
    return _repository.getWecomConfig(agentId);
  }

  Future<AgentDingTalkConfig> fetchDingTalkConfig(int agentId) {
    return _repository.getDingTalkConfig(agentId);
  }

  Future<AgentQQBotConfig> fetchQQBotConfig(int agentId) {
    return _repository.getQQBotConfig(agentId);
  }

  Future<bool> updateFeishuConfig(AgentFeishuConfigUpdateReq request) {
    return _updateChannelConfig(
      apply: () => _repository.updateFeishuConfig(request),
      label: 'update feishu config failed',
    );
  }

  Future<bool> updateTelegramConfig(AgentTelegramConfigUpdateReq request) {
    return _updateChannelConfig(
      apply: () => _repository.updateTelegramConfig(request),
      label: 'update telegram config failed',
    );
  }

  Future<bool> _updateChannelConfig({
    required Future<void> Function() apply,
    required String label,
  }) async {
    _isMutating = true;
    _error = null;
    _emitChange();
    try {
      await apply();
      await refreshSelectedAgent();
      return true;
    } catch (error, stackTrace) {
      _captureError(error, stackTrace, label);
      return false;
    } finally {
      _isMutating = false;
      _emitChange();
    }
  }

  Future<bool> updateDiscordConfig(AgentDiscordConfigUpdateReq request) {
    return _updateChannelConfig(
      apply: () => _repository.updateDiscordConfig(request),
      label: 'update discord config failed',
    );
  }

  Future<bool> updateWecomConfig(AgentWecomConfigUpdateReq request) {
    return _updateChannelConfig(
      apply: () => _repository.updateWecomConfig(request),
      label: 'update wecom config failed',
    );
  }

  Future<bool> updateDingTalkConfig(AgentDingTalkConfigUpdateReq request) {
    return _updateChannelConfig(
      apply: () => _repository.updateDingTalkConfig(request),
      label: 'update dingtalk config failed',
    );
  }

  Future<bool> updateQQBotConfig(AgentQQBotConfigUpdateReq request) {
    return _updateChannelConfig(
      apply: () => _repository.updateQQBotConfig(request),
      label: 'update qqbot config failed',
    );
  }

  Future<bool> fetchWeixinChannelEnabled(int agentId) {
    return _repository.getWeixinChannelEnabled(agentId);
  }

  Future<String?> loginWeixinChannel(int agentId, String taskId) async {
    _isMutating = true;
    _error = null;
    _emitChange();
    try {
      await _repository.loginWeixinChannel(agentId, taskId);
      return taskId;
    } catch (error, stackTrace) {
      _captureError(error, stackTrace, 'login weixin channel failed');
      return null;
    } finally {
      _isMutating = false;
      _emitChange();
    }
  }

  Future<bool> deleteWeixinChannel(int agentId) {
    return _updateChannelConfig(
      apply: () => _repository.deleteWeixinChannel(agentId),
      label: 'delete weixin channel failed',
    );
  }

  Future<Map<String, bool>> fetchChannelPlugins(
    int agentId,
    List<String> types,
  ) async {
    final results = <String, bool>{};
    for (final type in types) {
      try {
        results[type] = await _repository.checkAgentPlugin(agentId, type);
      } catch (error, stackTrace) {
        _captureError(error, stackTrace, 'check channel plugin failed');
        results[type] = false;
      }
    }
    return results;
  }

  Future<String?> installChannelPlugin(
    int agentId,
    String type,
    String taskId,
  ) async {
    _isMutating = true;
    _error = null;
    _emitChange();
    try {
      await _repository.installAgentPlugin(agentId, type, taskId);
      return taskId;
    } catch (error, stackTrace) {
      _captureError(error, stackTrace, 'install channel plugin failed');
      return null;
    } finally {
      _isMutating = false;
      _emitChange();
    }
  }

  Future<bool> approveChannelPairing({
    required int agentId,
    required String type,
    required String pairingCode,
    String? accountId,
  }) async {
    _isMutating = true;
    _error = null;
    _emitChange();
    try {
      await _repository.approveChannelPairing(
        agentId: agentId,
        type: type,
        pairingCode: pairingCode,
        accountId: accountId,
      );
      return true;
    } catch (error, stackTrace) {
      _captureError(error, stackTrace, 'approve channel pairing failed');
      return false;
    } finally {
      _isMutating = false;
      _emitChange();
    }
  }

  Future<List<AgentHermesChatSessionItem>> fetchHermesChatSessions(
    int agentId,
  ) {
    return _repository.listHermesChatSessions(agentId);
  }

  Future<bool> renameHermesChatSession(
    int agentId,
    String id,
    String title,
  ) async {
    try {
      await _repository.renameHermesChatSession(agentId, id, title);
      return true;
    } catch (error, stackTrace) {
      _captureError(error, stackTrace, 'rename hermes session failed');
      return false;
    }
  }

  Future<bool> deleteHermesChatSession(int agentId, String id) async {
    try {
      await _repository.deleteHermesChatSession(agentId, id);
      return true;
    } catch (error, stackTrace) {
      _captureError(error, stackTrace, 'delete hermes session failed');
      return false;
    }
  }

  Future<List<AgentDeleteCheckResource>> fetchAgentDeleteBlockers(
    int agentId,
  ) {
    return _repository.checkAgentDelete(agentId);
  }

  Future<bool> unbindAgentWebsite(int agentId) {
    return _updateChannelConfig(
      apply: () => _repository.unbindAgentWebsite(agentId),
      label: 'unbind agent website failed',
    );
  }

  Future<bool> uninstallAgentSkill(String name) async {
    final agentId = _selectedAgent?.id;
    if (agentId == null || agentId <= 0) {
      return false;
    }
    try {
      await _repository.uninstallAgentSkill(agentId, name);
      await refreshSelectedAgent();
      return true;
    } catch (error, stackTrace) {
      _captureError(error, stackTrace, 'uninstall agent skill failed');
      return false;
    }
  }

  Future<void> selectAgent(
    AgentItem agent, {
    bool notifyBeforeLoad = true,
  }) async {
    _selectedAgent = agent;
    _skillSearchResults = const <AgentSkillSearchItem>[];
    if (notifyBeforeLoad) {
      _emitChange();
    }
    await refreshSelectedAgent();
  }

  Future<void> refreshSelectedAgent() async {
    final agentId = _selectedAgent?.id;
    if (agentId == null || agentId <= 0) {
      return;
    }

    _isLoading = true;
    _error = null;
    _emitChange();

    try {
      final results = await Future.wait<dynamic>(<Future<dynamic>>[
        _repository.getAgentOverview(agentId),
        _repository.listSkills(agentId),
        _repository.getSecurityConfig(agentId),
        _repository.getOtherConfig(agentId),
        _repository.getConfigFile(agentId),
        _repository.getFeishuConfig(agentId),
        _repository.getTelegramConfig(agentId),
        _repository.getDiscordConfig(agentId),
        _repository.getWecomConfig(agentId),
        _repository.getDingTalkConfig(agentId),
        _repository.getQQBotConfig(agentId),
      ]);

      _overview = results[0] as AgentOverview;
      _skills = results[1] as List<AgentSkillItem>;
      _securityConfig = results[2] as AgentSecurityConfig;
      _otherConfig = results[3] as AgentOtherConfig;
      _configFile = results[4] as AgentConfigFile;

      final feishu = results[5] as AgentFeishuConfig;
      final telegram = results[6] as AgentTelegramConfig;
      final discord = results[7] as AgentDiscordConfig;
      final wecom = results[8] as AgentWecomConfig;
      final dingtalk = results[9] as AgentDingTalkConfig;
      final qqbot = results[10] as AgentQQBotConfig;

      // Normalize heterogeneous channel configs into a uniform snapshot map
      // so the UI can iterate without caring about per-channel field differences.
      _channels = <String, AgentChannelSnapshot>{
        'feishu': AgentChannelSnapshot(
          key: 'feishu',
          enabled: feishu.enabled,
          policy: feishu.groupPolicy,
        ),
        'telegram': AgentChannelSnapshot(
          key: 'telegram',
          enabled: telegram.enabled,
          policy: telegram.dmPolicy,
        ),
        'discord': AgentChannelSnapshot(
          key: 'discord',
          enabled: discord.enabled,
          policy: discord.dmPolicy,
        ),
        'wecom': AgentChannelSnapshot(
          key: 'wecom',
          enabled: wecom.enabled,
          installed: wecom.installed,
          policy: wecom.dmPolicy,
        ),
        'dingtalk': AgentChannelSnapshot(
          key: 'dingtalk',
          enabled: dingtalk.enabled,
          installed: dingtalk.installed,
          policy: dingtalk.dmPolicy,
        ),
        'qqbot': AgentChannelSnapshot(
          key: 'qqbot',
          enabled: qqbot.enabled,
          installed: qqbot.installed,
        ),
      };
    } catch (error, stackTrace) {
      _captureError(error, stackTrace, 'load selected agent detail failed');
    } finally {
      _isLoading = false;
      _emitChange();
    }
  }

  Future<bool> updateSkillEnabled(AgentSkillItem item, bool enabled) async {
    final agentId = _selectedAgent?.id;
    if (agentId == null || agentId <= 0) {
      return false;
    }

    try {
      await _repository.updateSkill(
        agentId: agentId,
        name: item.name,
        enabled: enabled,
      );
      _skills = await _repository.listSkills(agentId);
      _emitChange();
      return true;
    } catch (error, stackTrace) {
      _captureError(error, stackTrace, 'update skill failed');
      _emitChange();
      return false;
    }
  }

  Future<void> searchSkills({
    required String source,
    required String keyword,
  }) async {
    final agentId = _selectedAgent?.id;
    if (agentId == null || agentId <= 0 || keyword.trim().isEmpty) {
      _skillSearchResults = const <AgentSkillSearchItem>[];
      _emitChange();
      return;
    }

    try {
      _skillSearchResults = await _repository.searchSkills(
        agentId: agentId,
        source: source,
        keyword: keyword.trim(),
      );
    } catch (error, stackTrace) {
      _captureError(error, stackTrace, 'search skills failed');
    }
    _emitChange();
  }

  Future<bool> installSkill({
    required String source,
    required String slug,
  }) async {
    final agentId = _selectedAgent?.id;
    if (agentId == null || agentId <= 0) {
      return false;
    }

    try {
      await _repository.installSkill(
        agentId: agentId,
        source: source,
        slug: slug,
        taskId: DateTime.now().millisecondsSinceEpoch.toString(),
      );
      await refreshSelectedAgent();
      return true;
    } catch (error, stackTrace) {
      _captureError(error, stackTrace, 'install skill failed');
      _emitChange();
      return false;
    }
  }

  Future<bool> saveSecurityOrigins(List<String> allowedOrigins) async {
    final agentId = _selectedAgent?.id;
    if (agentId == null || agentId <= 0) {
      return false;
    }

    try {
      await _repository.updateSecurityConfig(
        agentId: agentId,
        allowedOrigins: allowedOrigins,
      );
      _securityConfig = await _repository.getSecurityConfig(agentId);
      _emitChange();
      return true;
    } catch (error, stackTrace) {
      _captureError(error, stackTrace, 'save security config failed');
      _emitChange();
      return false;
    }
  }

  Future<bool> saveOtherConfig({
    required String timezone,
    required bool browserEnabled,
    required String npmRegistry,
  }) async {
    final agentId = _selectedAgent?.id;
    if (agentId == null || agentId <= 0) {
      return false;
    }

    try {
      await _repository.updateOtherConfig(
        agentId: agentId,
        userTimezone: timezone,
        browserEnabled: browserEnabled,
        npmRegistry: npmRegistry,
      );
      _otherConfig = await _repository.getOtherConfig(agentId);
      _emitChange();
      return true;
    } catch (error, stackTrace) {
      _captureError(error, stackTrace, 'save other config failed');
      _emitChange();
      return false;
    }
  }

  Future<bool> saveConfigFile(String content) async {
    final agentId = _selectedAgent?.id;
    if (agentId == null || agentId <= 0) {
      return false;
    }

    try {
      await _repository.updateConfigFile(agentId: agentId, content: content);
      _configFile = await _repository.getConfigFile(agentId);
      _emitChange();
      return true;
    } catch (error, stackTrace) {
      _captureError(error, stackTrace, 'save config file failed');
      _emitChange();
      return false;
    }
  }
}
