part of 'ai_agent_channels_page.dart';

extension _AiAgentChannelsPageEditorsPart on _AiAgentChannelsPageState {
  List<Map<String, Object?>> _botMaps(List<AgentChannelBotBase> bots) {
    return bots.map((bot) => bot.toJson()).toList(growable: false);
  }

  String _text(Map<String, Object?> map, String key) {
    final value = map[key];
    return value is String ? value : '';
  }

  bool _flag(Map<String, Object?> map, String key) => map[key] == true;

  List<String> _list(Map<String, Object?> map, String key) {
    final value = map[key];
    return value is List ? value.map((item) => '$item').toList(growable: false) : const <String>[];
  }

  AgentFeishuBot _feishuBot(Map<String, Object?> map) {
    return AgentFeishuBot(
      accountId: _text(map, 'accountId'),
      name: _text(map, 'name'),
      enabled: _flag(map, 'enabled'),
      isDefault: _flag(map, 'isDefault'),
      appId: _text(map, 'appId'),
      appSecret: _text(map, 'appSecret'),
      dmPolicy: _text(map, 'dmPolicy'),
      allowFrom: _list(map, 'allowFrom'),
    );
  }

  AgentTelegramBot _telegramBot(Map<String, Object?> map) {
    return AgentTelegramBot(
      accountId: _text(map, 'accountId'),
      name: _text(map, 'name'),
      enabled: _flag(map, 'enabled'),
      isDefault: _flag(map, 'isDefault'),
      botToken: _text(map, 'botToken'),
      dmPolicy: _text(map, 'dmPolicy'),
      groupPolicy: _text(map, 'groupPolicy'),
      streaming: _text(map, 'streaming'),
    );
  }

  AgentDiscordBot _discordBot(Map<String, Object?> map) {
    return AgentDiscordBot(
      accountId: _text(map, 'accountId'),
      name: _text(map, 'name'),
      enabled: _flag(map, 'enabled'),
      isDefault: _flag(map, 'isDefault'),
      token: _text(map, 'token'),
    );
  }

  AgentDingTalkBot _dingtalkBot(Map<String, Object?> map) {
    return AgentDingTalkBot(
      accountId: _text(map, 'accountId'),
      name: _text(map, 'name'),
      enabled: _flag(map, 'enabled'),
      isDefault: _flag(map, 'isDefault'),
      clientId: _text(map, 'clientId'),
      clientSecret: _text(map, 'clientSecret'),
    );
  }

  AgentQQBotBot _qqbotBot(Map<String, Object?> map) {
    return AgentQQBotBot(
      accountId: _text(map, 'accountId'),
      name: _text(map, 'name'),
      enabled: _flag(map, 'enabled'),
      isDefault: _flag(map, 'isDefault'),
      appId: _text(map, 'appId'),
      clientSecret: _text(map, 'clientSecret'),
      allowFrom: _list(map, 'allowFrom'),
      systemPrompt: _text(map, 'systemPrompt'),
    );
  }

  List<AiChannelFieldSpec> _policyFields(
    AppLocalizations l10n, {
    required String dmPolicy,
    required String groupPolicy,
    required List<String> allowFrom,
    required List<String> groupAllowFrom,
    required String labelPrefix,
  }) {
    return <AiChannelFieldSpec>[
      AiChannelFieldSpec(
        key: 'dmPolicy',
        label: '${l10n.aiAgentChannelsDmPolicy} · $labelPrefix',
        kind: AiChannelFieldKind.select,
        initial: dmPolicy,
        options: const <String>['pairing', 'open', 'allowlist', 'disabled'],
        required: true,
      ),
      AiChannelFieldSpec(
        key: 'allowFrom',
        label: l10n.aiAgentChannelsAllowFrom,
        kind: AiChannelFieldKind.list,
        initial: allowFrom,
        visibleWhenKey: 'dmPolicy',
        visibleWhenValues: const <String>['allowlist'],
      ),
      AiChannelFieldSpec(
        key: 'groupPolicy',
        label: l10n.aiAgentChannelsGroupPolicy,
        kind: AiChannelFieldKind.select,
        initial: groupPolicy,
        options: const <String>['open', 'allowlist', 'disabled'],
        required: true,
      ),
      AiChannelFieldSpec(
        key: 'groupAllowFrom',
        label: l10n.aiAgentChannelsGroupAllowFrom,
        kind: AiChannelFieldKind.list,
        initial: groupAllowFrom,
        visibleWhenKey: 'groupPolicy',
        visibleWhenValues: const <String>['allowlist'],
      ),
    ];
  }

  Future<void> _editFeishu() async {
    final l10n = context.l10n;
    final result = await showAiChannelConfigDialog(
      context,
      title: l10n.aiAgentChannelsFeishu,
      enabled: _feishu.enabled,
      botCountLabel: l10n.aiAgentChannelsBots,
      fields: <AiChannelFieldSpec>[
        AiChannelFieldSpec(
          key: 'groupSessionScope',
          label: l10n.aiAgentChannelsGroupSessionScope,
          kind: AiChannelFieldKind.select,
          initial: _feishu.groupSessionScope,
          options: const <String>[
            'group',
            'group_sender',
            'group_topic',
            'group_topic_sender',
          ],
          required: true,
        ),
        AiChannelFieldSpec(
          key: 'streaming',
          label: l10n.aiAgentChannelsStreaming,
          kind: AiChannelFieldKind.toggle,
          initial: _feishu.streaming,
        ),
        AiChannelFieldSpec(
          key: 'threadSession',
          label: l10n.aiAgentChannelsThreadSession,
          kind: AiChannelFieldKind.toggle,
          initial: _feishu.threadSession,
        ),
        AiChannelFieldSpec(
          key: 'replyMode',
          label: l10n.aiAgentChannelsReplyMode,
          kind: AiChannelFieldKind.text,
          initial: _feishu.replyMode,
          required: true,
        ),
        AiChannelFieldSpec(
          key: 'requireMention',
          label: l10n.aiAgentChannelsRequireMention,
          kind: AiChannelFieldKind.select,
          initial: _feishu.requireMention,
          options: const <String>['true', 'false', 'open'],
          required: true,
        ),
        ..._policyFields(
          l10n,
          dmPolicy: '',
          groupPolicy: _feishu.groupPolicy,
          allowFrom: const <String>[],
          groupAllowFrom: _feishu.groupAllowFrom,
          labelPrefix: l10n.aiAgentChannelsFeishu,
        ).where((field) => field.key != 'dmPolicy' && field.key != 'allowFrom'),
      ],
      bots: _botMaps(_feishu.bots),
      botSpec: const AiChannelBotSpec(
        fields: <AiChannelFieldSpec>[
          AiChannelFieldSpec(
            key: 'appId',
            label: 'App ID',
            required: true,
          ),
          AiChannelFieldSpec(
            key: 'appSecret',
            label: 'App Secret',
            kind: AiChannelFieldKind.password,
          ),
          AiChannelFieldSpec(
            key: 'dmPolicy',
            label: 'DM policy',
            kind: AiChannelFieldKind.select,
            initial: 'pairing',
            options: <String>['pairing', 'open', 'allowlist', 'disabled'],
            required: true,
          ),
          AiChannelFieldSpec(
            key: 'allowFrom',
            label: 'Allowed DM users',
            kind: AiChannelFieldKind.list,
            visibleWhenKey: 'dmPolicy',
            visibleWhenValues: <String>['allowlist'],
          ),
        ],
      ),
    );
    if (result == null || !mounted) return;
    final bots = result.bots.map(_feishuBot).toList(growable: false);
    await _save(
      save: () => context.read<AgentsProvider>().updateFeishuConfig(
            AgentFeishuConfigUpdateReq(
              agentId: widget.agentId,
              enabled: result.enabled,
              replyMode: result.text('replyMode'),
              requireMention: result.text('requireMention'),
              groupPolicy: result.text('groupPolicy'),
              groupSessionScope: result.text('groupSessionScope'),
              streaming: result.flag('streaming'),
              threadSession: result.flag('threadSession'),
              groupAllowFrom: result.list('groupAllowFrom'),
              bots: bots,
            ),
          ),
    );
  }

  Future<void> _editTelegram() async {
    final l10n = context.l10n;
    final result = await showAiChannelConfigDialog(
      context,
      title: l10n.aiAgentChannelsTelegram,
      enabled: _telegram.enabled,
      botCountLabel: l10n.aiAgentChannelsBots,
      fields: <AiChannelFieldSpec>[
        ..._policyFields(
          l10n,
          dmPolicy: _telegram.dmPolicy,
          groupPolicy: _telegram.groupPolicy,
          allowFrom: _telegram.allowFrom,
          groupAllowFrom: _telegram.groupAllowFrom,
          labelPrefix: l10n.aiAgentChannelsTelegram,
        ),
        AiChannelFieldSpec(
          key: 'proxy',
          label: l10n.aiAgentChannelsProxy,
          kind: AiChannelFieldKind.text,
          initial: _telegram.proxy,
        ),
        AiChannelFieldSpec(
          key: 'streaming',
          label: l10n.aiAgentChannelsStreaming,
          kind: AiChannelFieldKind.select,
          initial: _telegram.streaming,
          options: const <String>['off', 'partial', 'block', 'progress'],
          required: true,
        ),
        AiChannelFieldSpec(
          key: 'defaultAccount',
          label: l10n.aiAgentChannelsDefaultAccount,
          kind: AiChannelFieldKind.text,
          initial: _telegram.defaultAccount,
          required: true,
        ),
      ],
      bots: _botMaps(_telegram.bots),
      botSpec: const AiChannelBotSpec(
        fields: <AiChannelFieldSpec>[
          AiChannelFieldSpec(
            key: 'botToken',
            label: 'Bot token',
            kind: AiChannelFieldKind.password,
            required: true,
          ),
          AiChannelFieldSpec(
            key: 'dmPolicy',
            label: 'DM policy',
            kind: AiChannelFieldKind.select,
            initial: 'pairing',
            options: <String>['pairing', 'open', 'allowlist', 'disabled'],
            required: true,
          ),
          AiChannelFieldSpec(
            key: 'groupPolicy',
            label: 'Group policy',
            kind: AiChannelFieldKind.select,
            initial: 'open',
            options: <String>['open', 'allowlist', 'disabled'],
            required: true,
          ),
          AiChannelFieldSpec(
            key: 'streaming',
            label: 'Streaming',
            kind: AiChannelFieldKind.select,
            initial: 'off',
            options: <String>['off', 'partial', 'block', 'progress'],
            required: true,
          ),
        ],
      ),
    );
    if (result == null || !mounted) return;
    final bots = result.bots.map(_telegramBot).toList(growable: false);
    await _save(
      save: () => context.read<AgentsProvider>().updateTelegramConfig(
            AgentTelegramConfigUpdateReq(
              agentId: widget.agentId,
              enabled: result.enabled,
              dmPolicy: result.text('dmPolicy'),
              groupPolicy: result.text('groupPolicy'),
              streaming: result.text('streaming'),
              defaultAccount: result.text('defaultAccount'),
              allowFrom: result.list('allowFrom'),
              groupAllowFrom: result.list('groupAllowFrom'),
              proxy: result.text('proxy'),
              bots: bots,
            ),
          ),
    );
  }

  Future<void> _editDiscord() async {
    final l10n = context.l10n;
    final result = await showAiChannelConfigDialog(
      context,
      title: l10n.aiAgentChannelsDiscord,
      enabled: _discord.enabled,
      botCountLabel: l10n.aiAgentChannelsBots,
      fields: <AiChannelFieldSpec>[
        AiChannelFieldSpec(
          key: 'dmPolicy',
          label: l10n.aiAgentChannelsDmPolicy,
          kind: AiChannelFieldKind.select,
          initial: _discord.dmPolicy,
          options: const <String>['pairing', 'open'],
          required: true,
        ),
        AiChannelFieldSpec(
          key: 'groupPolicy',
          label: l10n.aiAgentChannelsGroupPolicy,
          kind: AiChannelFieldKind.select,
          initial: _discord.groupPolicy,
          options: const <String>['open', 'disabled'],
          required: true,
        ),
        AiChannelFieldSpec(
          key: 'proxy',
          label: l10n.aiAgentChannelsProxy,
          kind: AiChannelFieldKind.text,
          initial: _discord.proxy,
        ),
        AiChannelFieldSpec(
          key: 'defaultAccount',
          label: l10n.aiAgentChannelsDefaultAccount,
          kind: AiChannelFieldKind.text,
          initial: _discord.defaultAccount,
          required: true,
        ),
      ],
      bots: _botMaps(_discord.bots),
      botSpec: const AiChannelBotSpec(
        fields: <AiChannelFieldSpec>[
          AiChannelFieldSpec(
            key: 'token',
            label: 'Token',
            kind: AiChannelFieldKind.password,
            required: true,
          ),
        ],
      ),
    );
    if (result == null || !mounted) return;
    final bots = result.bots.map(_discordBot).toList(growable: false);
    await _save(
      save: () => context.read<AgentsProvider>().updateDiscordConfig(
            AgentDiscordConfigUpdateReq(
              agentId: widget.agentId,
              enabled: result.enabled,
              dmPolicy: result.text('dmPolicy'),
              groupPolicy: result.text('groupPolicy'),
              proxy: result.text('proxy'),
              defaultAccount: result.text('defaultAccount'),
              bots: bots,
            ),
          ),
    );
  }

  Future<void> _editWecom() async {
    final l10n = context.l10n;
    final result = await showAiChannelConfigDialog(
      context,
      title: l10n.aiAgentChannelsWecom,
      enabled: _wecom.enabled,
      botCountLabel: l10n.aiAgentChannelsBots,
      bots: const <Map<String, Object?>>[],
      fields: <AiChannelFieldSpec>[
        ..._policyFields(
          l10n,
          dmPolicy: _wecom.dmPolicy,
          groupPolicy: _wecom.groupPolicy,
          allowFrom: _wecom.allowFrom,
          groupAllowFrom: _wecom.groupAllowFrom,
          labelPrefix: l10n.aiAgentChannelsWecom,
        ),
        AiChannelFieldSpec(
          key: 'botId',
          label: l10n.aiAgentChannelsBotId,
          kind: AiChannelFieldKind.text,
          initial: _wecom.botId,
          required: true,
        ),
        AiChannelFieldSpec(
          key: 'secret',
          label: l10n.aiAgentChannelsSecret,
          kind: AiChannelFieldKind.password,
          initial: _wecom.secret,
          required: true,
        ),
      ],
    );
    if (result == null || !mounted) return;
    await _save(
      save: () => context.read<AgentsProvider>().updateWecomConfig(
            AgentWecomConfigUpdateReq(
              agentId: widget.agentId,
              enabled: result.enabled,
              dmPolicy: result.text('dmPolicy'),
              groupPolicy: result.text('groupPolicy'),
              allowFrom: result.list('allowFrom'),
              groupAllowFrom: result.list('groupAllowFrom'),
              botId: result.text('botId'),
              secret: result.text('secret'),
            ),
          ),
    );
  }

  Future<void> _editDingTalk() async {
    final l10n = context.l10n;
    final result = await showAiChannelConfigDialog(
      context,
      title: l10n.aiAgentChannelsDingTalk,
      enabled: _dingtalk.enabled,
      botCountLabel: l10n.aiAgentChannelsBots,
      fields: <AiChannelFieldSpec>[
        AiChannelFieldSpec(
          key: 'dmPolicy',
          label: l10n.aiAgentChannelsDmPolicy,
          kind: AiChannelFieldKind.select,
          initial: _dingtalk.dmPolicy,
          options: const <String>['allowlist', 'open', 'disabled'],
          required: true,
        ),
        AiChannelFieldSpec(
          key: 'allowFrom',
          label: l10n.aiAgentChannelsAllowFrom,
          kind: AiChannelFieldKind.list,
          initial: _dingtalk.allowFrom,
          visibleWhenKey: 'dmPolicy',
          visibleWhenValues: const <String>['allowlist'],
        ),
        AiChannelFieldSpec(
          key: 'groupPolicy',
          label: l10n.aiAgentChannelsGroupPolicy,
          kind: AiChannelFieldKind.select,
          initial: _dingtalk.groupPolicy,
          options: const <String>['open', 'allowlist', 'disabled'],
          required: true,
        ),
        AiChannelFieldSpec(
          key: 'groupAllowFrom',
          label: l10n.aiAgentChannelsGroupAllowFrom,
          kind: AiChannelFieldKind.list,
          initial: _dingtalk.groupAllowFrom,
          visibleWhenKey: 'groupPolicy',
          visibleWhenValues: const <String>['allowlist'],
        ),
        AiChannelFieldSpec(
          key: 'separateSessionByConversation',
          label: l10n.aiAgentChannelsSeparateSession,
          kind: AiChannelFieldKind.toggle,
          initial: _dingtalk.separateSessionByConversation,
        ),
        AiChannelFieldSpec(
          key: 'groupSessionScope',
          label: l10n.aiAgentChannelsGroupSessionScope,
          kind: AiChannelFieldKind.select,
          initial: _dingtalk.groupSessionScope,
          options: const <String>['group', 'group_sender'],
          required: true,
        ),
        AiChannelFieldSpec(
          key: 'sharedMemoryAcrossConversations',
          label: l10n.aiAgentChannelsSharedMemory,
          kind: AiChannelFieldKind.toggle,
          initial: _dingtalk.sharedMemoryAcrossConversations,
        ),
        AiChannelFieldSpec(
          key: 'asyncMode',
          label: l10n.aiAgentChannelsAsyncMode,
          kind: AiChannelFieldKind.toggle,
          initial: _dingtalk.asyncMode,
        ),
        AiChannelFieldSpec(
          key: 'ackText',
          label: l10n.aiAgentChannelsAckText,
          kind: AiChannelFieldKind.text,
          initial: _dingtalk.ackText,
          visibleWhenKey: 'asyncMode',
          visibleWhenValues: const <String>['true'],
        ),
      ],
      bots: _botMaps(_dingtalk.bots),
      botSpec: const AiChannelBotSpec(
        showName: false,
        nameFromAccountId: true,
        fields: <AiChannelFieldSpec>[
          AiChannelFieldSpec(
            key: 'clientId',
            label: 'Client ID',
            required: true,
          ),
          AiChannelFieldSpec(
            key: 'clientSecret',
            label: 'Client secret',
            kind: AiChannelFieldKind.password,
            required: true,
          ),
        ],
      ),
    );
    if (result == null || !mounted) return;
    final bots = result.bots.map(_dingtalkBot).toList(growable: false);
    await _save(
      save: () => context.read<AgentsProvider>().updateDingTalkConfig(
            AgentDingTalkConfigUpdateReq(
              agentId: widget.agentId,
              enabled: result.enabled,
              dmPolicy: result.text('dmPolicy'),
              groupPolicy: result.text('groupPolicy'),
              groupSessionScope: result.text('groupSessionScope'),
              allowFrom: result.list('allowFrom'),
              groupAllowFrom: result.list('groupAllowFrom'),
              separateSessionByConversation:
                  result.flag('separateSessionByConversation'),
              sharedMemoryAcrossConversations:
                  result.flag('sharedMemoryAcrossConversations'),
              asyncMode: result.flag('asyncMode'),
              ackText: result.text('ackText'),
              bots: bots,
            ),
          ),
    );
  }

  Future<void> _editQQBot() async {
    final l10n = context.l10n;
    final result = await showAiChannelConfigDialog(
      context,
      title: l10n.aiAgentChannelsQQBot,
      enabled: _qqbot.enabled,
      botCountLabel: l10n.aiAgentChannelsBots,
      fields: const <AiChannelFieldSpec>[],
      bots: _botMaps(_qqbot.bots),
      botSpec: const AiChannelBotSpec(
        fields: <AiChannelFieldSpec>[
          AiChannelFieldSpec(
            key: 'appId',
            label: 'App ID',
            required: true,
          ),
          AiChannelFieldSpec(
            key: 'clientSecret',
            label: 'App Secret',
            kind: AiChannelFieldKind.password,
            required: true,
          ),
          AiChannelFieldSpec(
            key: 'allowFrom',
            label: 'Allowed DM users',
            kind: AiChannelFieldKind.list,
          ),
          AiChannelFieldSpec(
            key: 'systemPrompt',
            label: 'System prompt',
            kind: AiChannelFieldKind.multiline,
          ),
        ],
      ),
    );
    if (result == null || !mounted) return;
    final bots = result.bots.map(_qqbotBot).toList(growable: false);
    await _save(
      save: () => context.read<AgentsProvider>().updateQQBotConfig(
            AgentQQBotConfigUpdateReq(
              agentId: widget.agentId,
              enabled: result.enabled,
              bots: bots,
            ),
          ),
    );
  }
}
