import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/data/models/ai/agent_account_models.dart';
import 'package:onepanel_client/data/models/ai/agent_channel_bot_models.dart';
import 'package:onepanel_client/data/models/ai/agent_channel_social_models.dart';
import 'package:onepanel_client/data/models/ai/agent_channel_enterprise_models.dart';
import 'package:onepanel_client/data/models/ai/agent_core_models.dart';
import 'package:onepanel_client/data/models/ai/agent_setting_models.dart';
import 'package:onepanel_client/data/models/ai/agent_skill_models.dart';
import 'package:onepanel_client/data/models/ai/agent_account_model_pool_models.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/features/ai/agents/agents_provider.dart';
import 'package:onepanel_client/features/ai/agents/agents_repository.dart';

class _FakeAgentsRepository extends AgentsRepository {
  int? lastResetTokenId;
  bool failReset = false;
  final List<AgentItem> agents = <AgentItem>[
    const AgentItem(id: 1, name: 'A1', agentType: 'agent', status: 'Running'),
  ];

  @override
  Future<List<ProviderInfo>> getAgentProviders() async =>
      const <ProviderInfo>[];

  @override
  Future<PageResult<AgentItem>> pageAgents({
    int page = 1,
    int pageSize = 20,
    String? keyword,
  }) async =>
      PageResult<AgentItem>(
        items: agents,
        total: agents.length,
        page: page,
        pageSize: pageSize,
        totalPages: 1,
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
        pageSize: 100,
        totalPages: 0,
      );

  @override
  Future<void> resetAgentToken(int id) async {
    if (failReset) throw StateError('reset failed');
    lastResetTokenId = id;
  }

  int? lastModelAgentId;
  int? lastModelAccountId;
  String? lastModelId;

  @override
  Future<void> updateAgentModelConfig({
    required int agentId,
    required int accountId,
    required String model,
  }) async {
    if (failReset) throw StateError('model config failed');
    lastModelAgentId = agentId;
    lastModelAccountId = accountId;
    lastModelId = model;
  }

  String? lastCreatedModelId;
  String? lastUpdatedModelId;
  int? lastDeletedRecordId;

  @override
  Future<void> createAgentAccountModel(
    int accountId,
    AgentAccountModel model,
  ) async {
    if (failReset) throw StateError('create model failed');
    lastCreatedModelId = model.id;
  }

  @override
  Future<void> updateAgentAccountModel(
    int accountId,
    AgentAccountModel model,
  ) async {
    if (failReset) throw StateError('update model failed');
    lastUpdatedModelId = model.id;
  }

  @override
  Future<void> deleteAgentAccountModel(int accountId, int recordId) async {
    if (failReset) throw StateError('delete model failed');
    lastDeletedRecordId = recordId;
  }

  bool? lastFeishuEnabled;
  bool? lastTelegramEnabled;

  @override
  Future<void> updateFeishuConfig(AgentFeishuConfigUpdateReq request) async {
    if (failReset) throw StateError('update feishu failed');
    lastFeishuEnabled = request.enabled;
  }

  @override
  Future<void> updateTelegramConfig(
      AgentTelegramConfigUpdateReq request) async {
    if (failReset) throw StateError('update telegram failed');
    lastTelegramEnabled = request.enabled;
  }

  int lastChannelUpdates = 0;

  @override
  Future<void> updateDiscordConfig(AgentDiscordConfigUpdateReq request) async {
    if (failReset) throw StateError('update discord failed');
    lastChannelUpdates++;
  }

  @override
  Future<void> updateWecomConfig(AgentWecomConfigUpdateReq request) async {
    if (failReset) throw StateError('update wecom failed');
    lastChannelUpdates++;
  }

  @override
  Future<void> updateDingTalkConfig(AgentDingTalkConfigUpdateReq request) async {
    if (failReset) throw StateError('update dingtalk failed');
    lastChannelUpdates++;
  }

  @override
  Future<void> updateQQBotConfig(AgentQQBotConfigUpdateReq request) async {
    if (failReset) throw StateError('update qqbot failed');
    lastChannelUpdates++;
  }

  bool weixinEnabled = false;
  String? lastWeixinTaskId;
  int weixinDeletes = 0;

  @override
  Future<bool> getWeixinChannelEnabled(int agentId) async => weixinEnabled;

  @override
  Future<void> loginWeixinChannel(int agentId, String taskId) async {
    if (failReset) throw StateError('login weixin failed');
    lastWeixinTaskId = taskId;
  }

  @override
  Future<void> deleteWeixinChannel(int agentId) async {
    if (failReset) throw StateError('delete weixin failed');
    weixinDeletes++;
  }

  final Map<String, bool> pluginStates = <String, bool>{};
  String? lastInstalledPluginType;

  @override
  Future<bool> checkAgentPlugin(int agentId, String type) async {
    if (failReset) throw StateError('check plugin failed');
    return pluginStates[type] ?? false;
  }

  @override
  Future<void> installAgentPlugin(
    int agentId,
    String type,
    String taskId,
  ) async {
    if (failReset) throw StateError('install plugin failed');
    lastInstalledPluginType = type;
  }

  String? lastPairingCode;

  @override
  Future<void> approveChannelPairing({
    required int agentId,
    required String type,
    required String pairingCode,
    String? accountId,
  }) async {
    if (failReset) throw StateError('approve pairing failed');
    lastPairingCode = pairingCode;
  }

  String? lastRenamedSessionTitle;
  String? lastDeletedSessionId;

  @override
  Future<void> renameHermesChatSession(
    int agentId,
    String id,
    String title,
  ) async {
    if (failReset) throw StateError('rename session failed');
    lastRenamedSessionTitle = title;
  }

  @override
  Future<AgentOverview> getAgentOverview(int agentId) async =>
      const AgentOverview();

  @override
  Future<List<AgentSkillItem>> listSkills(int agentId) async =>
      const <AgentSkillItem>[];

  @override
  Future<AgentSecurityConfig> getSecurityConfig(int agentId) async =>
      const AgentSecurityConfig();

  @override
  Future<AgentOtherConfig> getOtherConfig(int agentId) async =>
      const AgentOtherConfig();

  @override
  Future<AgentConfigFile> getConfigFile(int agentId) async =>
      const AgentConfigFile();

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
  Future<void> deleteHermesChatSession(int agentId, String id) async {
    if (failReset) throw StateError('delete session failed');
    lastDeletedSessionId = id;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('重置令牌调用仓库并重新加载列表', () async {
    final repository = _FakeAgentsRepository();
    final provider = AgentsProvider(repository: repository);
    await provider.loadInitial();

    final ok = await provider.resetAgentToken(1);

    expect(ok, isTrue);
    expect(repository.lastResetTokenId, 1);
    expect(provider.agents, isNotEmpty);
  });

  test('重置令牌失败返回 false', () async {
    final repository = _FakeAgentsRepository()..failReset = true;
    final provider = AgentsProvider(repository: repository);
    await provider.loadInitial();

    expect(await provider.resetAgentToken(1), isFalse);
  });

  test('更新模型配置调用仓库并重新加载列表', () async {
    final repository = _FakeAgentsRepository();
    final provider = AgentsProvider(repository: repository);
    await provider.loadInitial();

    final ok = await provider.updateAgentModelConfig(
      agentId: 1,
      accountId: 2,
      model: 'gpt-4o',
    );

    expect(ok, isTrue);
    expect(repository.lastModelAgentId, 1);
    expect(repository.lastModelAccountId, 2);
    expect(repository.lastModelId, 'gpt-4o');
  });

  test('更新模型配置失败返回 false', () async {
    final repository = _FakeAgentsRepository()..failReset = true;
    final provider = AgentsProvider(repository: repository);
    await provider.loadInitial();

    expect(
      await provider.updateAgentModelConfig(
        agentId: 1,
        accountId: 2,
        model: 'gpt-4o',
      ),
      isFalse,
    );
  });

  test('账户模型新增、编辑、删除都调用仓库', () async {
    final repository = _FakeAgentsRepository();
    final provider = AgentsProvider(repository: repository);
    await provider.loadInitial();
    const model = AgentAccountModel(
      recordId: 12,
      id: 'gpt-4o',
      name: 'GPT-4o',
    );

    expect(await provider.createAccountModel(2, model), isTrue);
    expect(repository.lastCreatedModelId, 'gpt-4o');
    expect(await provider.updateAccountModel(2, model), isTrue);
    expect(repository.lastUpdatedModelId, 'gpt-4o');
    expect(await provider.deleteAccountModel(2, 12), isTrue);
    expect(repository.lastDeletedRecordId, 12);
  });

  test('账户模型删除失败返回 false', () async {
    final repository = _FakeAgentsRepository()..failReset = true;
    final provider = AgentsProvider(repository: repository);
    await provider.loadInitial();

    expect(await provider.deleteAccountModel(2, 12), isFalse);
  });

  test('飞书与 Telegram 渠道更新调用仓库', () async {
    final repository = _FakeAgentsRepository();
    final provider = AgentsProvider(repository: repository);
    await provider.loadInitial();

    final feishuOk = await provider.updateFeishuConfig(
      const AgentFeishuConfigUpdateReq(
        agentId: 1,
        enabled: true,
        replyMode: 'auto',
        requireMention: 'open',
        groupPolicy: 'open',
        bots: <AgentFeishuBot>[],
      ),
    );
    final telegramOk = await provider.updateTelegramConfig(
      const AgentTelegramConfigUpdateReq(
        agentId: 1,
        enabled: true,
        dmPolicy: 'open',
        groupPolicy: 'open',
        streaming: 'off',
        defaultAccount: 'default',
        bots: <AgentTelegramBot>[],
      ),
    );

    expect(feishuOk, isTrue);
    expect(telegramOk, isTrue);
    expect(repository.lastFeishuEnabled, isTrue);
    expect(repository.lastTelegramEnabled, isTrue);
  });

  test('渠道更新失败返回 false', () async {
    final repository = _FakeAgentsRepository()..failReset = true;
    final provider = AgentsProvider(repository: repository);
    await provider.loadInitial();

    expect(
      await provider.updateFeishuConfig(
        const AgentFeishuConfigUpdateReq(
          agentId: 1,
          enabled: true,
          replyMode: 'auto',
          requireMention: 'open',
          groupPolicy: 'open',
          bots: <AgentFeishuBot>[],
        ),
      ),
      isFalse,
    );
  });

  test('Discord、企业微信、钉钉与 QQ 机器人更新调用仓库', () async {
    final repository = _FakeAgentsRepository();
    final provider = AgentsProvider(repository: repository);
    await provider.loadInitial();
    const agentId = 1;

    expect(
      await provider.updateDiscordConfig(
        const AgentDiscordConfigUpdateReq(
          agentId: agentId,
          enabled: true,
          dmPolicy: 'open',
          groupPolicy: 'open',
          defaultAccount: 'default',
          bots: <AgentDiscordBot>[],
        ),
      ),
      isTrue,
    );
    expect(
      await provider.updateWecomConfig(
        const AgentWecomConfigUpdateReq(
          agentId: agentId,
          enabled: true,
          dmPolicy: 'open',
          groupPolicy: 'open',
          botId: 'bot',
          secret: 'secret',
        ),
      ),
      isTrue,
    );
    expect(
      await provider.updateDingTalkConfig(
        const AgentDingTalkConfigUpdateReq(
          agentId: agentId,
          enabled: true,
          dmPolicy: 'open',
          allowFrom: <String>[],
          groupPolicy: 'open',
          groupAllowFrom: <String>[],
          groupSessionScope: 'group',
          bots: <AgentDingTalkBot>[],
        ),
      ),
      isTrue,
    );
    expect(
      await provider.updateQQBotConfig(
        const AgentQQBotConfigUpdateReq(
          agentId: agentId,
          enabled: true,
          bots: <AgentQQBotBot>[],
        ),
      ),
      isTrue,
    );
    expect(repository.lastChannelUpdates, 4);
  });

  test('微信渠道登录与解绑调用仓库', () async {
    final repository = _FakeAgentsRepository();
    final provider = AgentsProvider(repository: repository);
    await provider.loadInitial();

    final taskId = await provider.loginWeixinChannel(1, 'task-1');
    final deleted = await provider.deleteWeixinChannel(1);

    expect(taskId, 'task-1');
    expect(repository.lastWeixinTaskId, 'task-1');
    expect(deleted, isTrue);
    expect(repository.weixinDeletes, 1);
  });

  test('微信渠道登录失败返回 null', () async {
    final repository = _FakeAgentsRepository()..failReset = true;
    final provider = AgentsProvider(repository: repository);
    await provider.loadInitial();

    expect(await provider.loginWeixinChannel(1, 'task-1'), isNull);
  });

  test('渠道插件检查与安装调用仓库', () async {
    final repository = _FakeAgentsRepository()
      ..pluginStates['feishu'] = true;
    final provider = AgentsProvider(repository: repository);
    await provider.loadInitial();

    final plugins = await provider.fetchChannelPlugins(
      1,
      <String>['feishu', 'telegram'],
    );
    final taskId = await provider.installChannelPlugin(1, 'telegram', 'task-2');

    expect(plugins['feishu'], isTrue);
    expect(plugins['telegram'], isFalse);
    expect(taskId, 'task-2');
    expect(repository.lastInstalledPluginType, 'telegram');
  });

  test('插件安装失败返回 null', () async {
    final repository = _FakeAgentsRepository()..failReset = true;
    final provider = AgentsProvider(repository: repository);
    await provider.loadInitial();

    expect(await provider.installChannelPlugin(1, 'feishu', 'task-3'), isNull);
  });

  test('批准配对码调用仓库', () async {
    final repository = _FakeAgentsRepository();
    final provider = AgentsProvider(repository: repository);
    await provider.loadInitial();

    final ok = await provider.approveChannelPairing(
      agentId: 1,
      type: 'telegram',
      pairingCode: '123456',
    );

    expect(ok, isTrue);
    expect(repository.lastPairingCode, '123456');
  });

  test('批准配对码失败返回 false', () async {
    final repository = _FakeAgentsRepository()..failReset = true;
    final provider = AgentsProvider(repository: repository);
    await provider.loadInitial();

    expect(
      await provider.approveChannelPairing(
        agentId: 1,
        type: 'telegram',
        pairingCode: '123456',
      ),
      isFalse,
    );
  });

  test('会话重命名与删除调用仓库', () async {
    final repository = _FakeAgentsRepository();
    final provider = AgentsProvider(repository: repository);
    await provider.loadInitial();

    expect(await provider.renameHermesChatSession(1, 's1', '新标题'), isTrue);
    expect(repository.lastRenamedSessionTitle, '新标题');
    expect(await provider.deleteHermesChatSession(1, 's1'), isTrue);
    expect(repository.lastDeletedSessionId, 's1');
  });

  test('会话删除失败返回 false', () async {
    final repository = _FakeAgentsRepository()..failReset = true;
    final provider = AgentsProvider(repository: repository);
    await provider.loadInitial();

    expect(await provider.deleteHermesChatSession(1, 's1'), isFalse);
  });
}
