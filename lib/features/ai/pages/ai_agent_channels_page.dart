import 'package:flutter/material.dart';
import 'package:onepanel_client/config/app_route_constants.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/ai/agent_channel_bot_models.dart';
import 'package:onepanel_client/data/models/ai/agent_channel_enterprise_models.dart';
import 'package:onepanel_client/data/models/ai/agent_channel_social_models.dart';
import 'package:onepanel_client/features/ai/agents/agents_provider.dart';
import 'package:onepanel_client/features/ai/widgets/ai_channel_config_dialog.dart';
import 'package:onepanel_client/shared/models/task_log_detail_args.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

/// 智能体渠道配置页：六个渠道的开关、策略与机器人账号。
class AiAgentChannelsPage extends StatefulWidget {
  const AiAgentChannelsPage({required this.agentId, super.key});

  final int agentId;

  @override
  State<AiAgentChannelsPage> createState() => _AiAgentChannelsPageState();
}

class _AiAgentChannelsPageState extends State<AiAgentChannelsPage> {
  static const List<String> _channelTypes = <String>[
    'feishu',
    'telegram',
    'discord',
    'wecom',
    'dingtalk',
    'qqbot',
    'weixin',
  ];

  AgentFeishuConfig _feishu = const AgentFeishuConfig();
  AgentTelegramConfig _telegram = const AgentTelegramConfig();
  AgentDiscordConfig _discord = const AgentDiscordConfig();
  AgentWecomConfig _wecom = const AgentWecomConfig();
  AgentDingTalkConfig _dingtalk = const AgentDingTalkConfig();
  AgentQQBotConfig _qqbot = const AgentQQBotConfig();
  bool _weixinEnabled = false;
  Map<String, bool> _plugins = const <String, bool>{};
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final provider = context.read<AgentsProvider>();
      final results = await Future.wait<dynamic>(<Future<dynamic>>[
        provider.fetchFeishuConfig(widget.agentId),
        provider.fetchTelegramConfig(widget.agentId),
        provider.fetchDiscordConfig(widget.agentId),
        provider.fetchWecomConfig(widget.agentId),
        provider.fetchDingTalkConfig(widget.agentId),
        provider.fetchQQBotConfig(widget.agentId),
        provider.fetchWeixinChannelEnabled(widget.agentId),
        provider.fetchChannelPlugins(widget.agentId, _channelTypes),
      ]);
      if (!mounted) return;
      setState(() {
        _feishu = results[0] as AgentFeishuConfig;
        _telegram = results[1] as AgentTelegramConfig;
        _discord = results[2] as AgentDiscordConfig;
        _wecom = results[3] as AgentWecomConfig;
        _dingtalk = results[4] as AgentDingTalkConfig;
        _qqbot = results[5] as AgentQQBotConfig;
        _weixinEnabled = results[6] as bool;
        _plugins = results[7] as Map<String, bool>;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = ErrorMessageUtils.userFacingMessage(error);
        _isLoading = false;
      });
    }
  }

  Future<void> _save({required Future<bool> Function() save}) async {
    final ok = await save();
    if (!mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, context.l10n.commonSaveSuccess);
      await _load();
    } else {
      SnackBarUtils.showError(context, context.l10n.commonSaveFailed);
    }
  }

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

  Future<void> _loginWeixin() async {
    final l10n = context.l10n;
    final taskId = const Uuid().v4();
    final started = await context.read<AgentsProvider>().loginWeixinChannel(
          widget.agentId,
          taskId,
        );
    if (!mounted) return;
    if (started == null) {
      SnackBarUtils.showError(context, l10n.commonSaveFailed);
      return;
    }
    Navigator.pushNamed(
      context,
      AppRoutes.taskLogDetail,
      arguments: TaskLogDetailArgs(
        taskId: taskId,
        taskName: l10n.aiAgentChannelsWeixinLogin,
        taskType: 'weixin',
        status: 'Running',
      ),
    );
    await _load();
  }

  Future<void> _unbindWeixin() async {
    final l10n = context.l10n;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.aiAgentChannelsWeixinUnbind,
      message: l10n.aiAgentChannelsWeixinUnbindConfirm,
      confirmLabel: l10n.aiAgentChannelsWeixinUnbind,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    final ok = await context.read<AgentsProvider>().deleteWeixinChannel(
          widget.agentId,
        );
    if (!mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, l10n.commonDeleted);
      await _load();
    } else {
      SnackBarUtils.showError(context, l10n.commonDeleteFailed);
    }
  }

  Future<void> _installPlugin(String type) async {
    final l10n = context.l10n;
    final taskId = const Uuid().v4();
    final started = await context.read<AgentsProvider>().installChannelPlugin(
          widget.agentId,
          type,
          taskId,
        );
    if (!mounted) return;
    if (started == null) {
      SnackBarUtils.showError(context, l10n.commonSaveFailed);
      return;
    }
    Navigator.pushNamed(
      context,
      AppRoutes.taskLogDetail,
      arguments: TaskLogDetailArgs(
        taskId: taskId,
        taskName: l10n.aiAgentChannelsInstallPlugin,
        taskType: type,
        status: 'Running',
      ),
    );
    await _load();
  }

  Future<void> _approvePairing(String type) async {
    final l10n = context.l10n;
    final code = await showAppTextInputDialog(
      context,
      title: l10n.aiAgentChannelsApprovePairing,
      labelText: l10n.aiAgentChannelsPairingCode,
    );
    if (code == null || code.trim().isEmpty || !mounted) return;
    final ok = await context.read<AgentsProvider>().approveChannelPairing(
          agentId: widget.agentId,
          type: type,
          pairingCode: code.trim(),
        );
    if (!mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
    } else {
      SnackBarUtils.showError(context, l10n.commonSaveFailed);
    }
  }

  String _policyOf(bool enabled, String policy) {
    return enabled
        ? '${context.l10n.aiAgentChannelsEnabled} · $policy'
        : context.l10n.aiAgentChannelsDisabled;
  }

  Widget _channelCard({
    required AppLocalizations l10n,
    required String type,
    required IconData icon,
    required String title,
    required bool enabled,
    required String policy,
    required VoidCallback onEdit,
  }) {
    final installed = _plugins[type] ?? true;
    return AppCard(
      leading: SectionEntryIconBadge(
        icon: icon,
        color: AppDesignTokens.accentBlue,
      ),
      title: title,
      subtitle: Text(_policyOf(enabled, policy)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!installed)
            IconButton(
              icon: const Icon(Icons.download_outlined),
              tooltip: l10n.aiAgentChannelsInstallPlugin,
              onPressed: () => _installPlugin(type),
            ),
          if (installed)
            IconButton(
              icon: const Icon(Icons.key_outlined),
              tooltip: l10n.aiAgentChannelsApprovePairing,
              onPressed: () => _approvePairing(type),
            ),
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: l10n.commonEdit,
            onPressed: installed ? onEdit : null,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        title: Text(l10n.aiAgentChannelsTitle),
        actions: [
          IconButton(
            tooltip: l10n.commonRefresh,
            icon: const Icon(Icons.refresh_outlined),
            onPressed: _load,
          ),
        ],
      ),
      body: AsyncStatePageBodyWidget(
        isLoading: _isLoading,
        isEmpty: false,
        errorMessage: _error,
        onRetry: _load,
        emptyIcon: Icons.hub_outlined,
        emptyTitle: l10n.aiAgentChannelsTitle,
        child: AdaptiveWidthContainer(
          maxWidth: spec.contentMaxWidth,
          child: ListView(
            padding: AppDesignTokens.scrollPagePadding(context),
            children: [
              _channelCard(
                l10n: l10n,
                type: 'feishu',
                icon: Icons.chat_outlined,
                title: l10n.aiAgentChannelsFeishu,
                enabled: _feishu.enabled,
                policy: _feishu.groupPolicy,
                onEdit: _editFeishu,
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              _channelCard(
                l10n: l10n,
                type: 'telegram',
                icon: Icons.send_outlined,
                title: l10n.aiAgentChannelsTelegram,
                enabled: _telegram.enabled,
                policy: _telegram.dmPolicy,
                onEdit: _editTelegram,
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              _channelCard(
                l10n: l10n,
                type: 'discord',
                icon: Icons.forum_outlined,
                title: l10n.aiAgentChannelsDiscord,
                enabled: _discord.enabled,
                policy: _discord.dmPolicy,
                onEdit: _editDiscord,
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              _channelCard(
                l10n: l10n,
                type: 'wecom',
                icon: Icons.groups_outlined,
                title: l10n.aiAgentChannelsWecom,
                enabled: _wecom.enabled,
                policy: _wecom.dmPolicy,
                onEdit: _editWecom,
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              _channelCard(
                l10n: l10n,
                type: 'dingtalk',
                icon: Icons.business_outlined,
                title: l10n.aiAgentChannelsDingTalk,
                enabled: _dingtalk.enabled,
                policy: _dingtalk.dmPolicy,
                onEdit: _editDingTalk,
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              _channelCard(
                l10n: l10n,
                type: 'qqbot',
                icon: Icons.pets_outlined,
                title: l10n.aiAgentChannelsQQBot,
                enabled: _qqbot.enabled,
                policy: '${_qqbot.bots.length} ${l10n.aiAgentChannelsBots}',
                onEdit: _editQQBot,
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              AppCard(
                leading: const SectionEntryIconBadge(
                  icon: Icons.qr_code_outlined,
                  color: AppDesignTokens.accentBlue,
                ),
                title: l10n.aiAgentChannelsWeixin,
                subtitle: Text(
                  _weixinEnabled
                      ? l10n.aiAgentChannelsEnabled
                      : l10n.aiAgentChannelsDisabled,
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!(_plugins['weixin'] ?? true))
                      IconButton(
                        icon: const Icon(Icons.download_outlined),
                        tooltip: l10n.aiAgentChannelsInstallPlugin,
                        onPressed: () => _installPlugin('weixin'),
                      )
                    else ...[
                      IconButton(
                        icon: const Icon(Icons.qr_code_scanner_outlined),
                        tooltip: l10n.aiAgentChannelsWeixinLogin,
                        onPressed: _loginWeixin,
                      ),
                      IconButton(
                        icon: Icon(Icons.link_off, color: scheme.error),
                        tooltip: l10n.aiAgentChannelsWeixinUnbind,
                        onPressed: _weixinEnabled ? _unbindWeixin : null,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
