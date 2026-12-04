import 'package:flutter/material.dart';
import 'package:onepanel_client/config/app_route_constants.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/ai/agent_channel_enterprise_models.dart';
import 'package:onepanel_client/data/models/ai/agent_channel_social_models.dart';
import 'package:onepanel_client/features/ai/agents/agents_provider.dart';
import 'package:onepanel_client/shared/models/task_log_detail_args.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

class _ChannelField {
  const _ChannelField({
    required this.key,
    required this.label,
    this.initial = '',
    this.requiredWhenEnabled = false,
  });

  final String key;
  final String label;
  final String initial;
  final bool requiredWhenEnabled;
}

class _ChannelValues {
  const _ChannelValues(this.enabled, this.values);

  final bool enabled;
  final Map<String, String> values;

  String operator [](String key) => values[key] ?? '';
}

/// 智能体渠道配置页：六个渠道的开关、私聊策略与凭据。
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

  Future<_ChannelValues?> _showChannelForm({
    required String title,
    required bool enabled,
    required List<_ChannelField> fields,
  }) async {
    final l10n = context.l10n;
    final form = GlobalKey<FormState>();
    var currentEnabled = enabled;
    final values = <String, String>{
      for (final field in fields) field.key: field.initial,
    };
    return showAdaptiveFormPanel<_ChannelValues>(
      context,
      builder: (dialogContext) => AppFormPanel(
        title: title,
        confirmLabel: l10n.commonSave,
        onConfirm: () async {
          if (form.currentState!.validate()) {
            Navigator.of(dialogContext)
                .pop(_ChannelValues(currentEnabled, Map.of(values)));
          }
        },
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FormField<bool>(
                initialValue: currentEnabled,
                builder: (field) => InputDecorator(
                  decoration: InputDecoration(
                    labelText: l10n.aiAgentChannelsEnabled,
                  ),
                  child: Switch(
                    value: currentEnabled,
                    onChanged: (value) {
                      currentEnabled = value;
                      field.didChange(value);
                    },
                  ),
                ),
              ),
              for (final spec in fields) ...[
                const SizedBox(height: AppDesignTokens.spacingMd),
                TextFormField(
                  initialValue: spec.initial,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(labelText: spec.label),
                  onChanged: (value) => values[spec.key] = value.trim(),
                  validator: (value) {
                    if (!spec.requiredWhenEnabled || !currentEnabled) {
                      return null;
                    }
                    return (value == null || value.trim().isEmpty)
                        ? l10n.aiAccountModelFieldRequired
                        : null;
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<String> _splitList(String raw) {
    return raw
        .split(',')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }

  Future<void> _save({
    required _ChannelValues values,
    required Future<bool> Function(_ChannelValues) save,
    required String successLabel,
  }) async {
    final ok = await save(values);
    if (!mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, successLabel);
      await _load();
    } else {
      SnackBarUtils.showError(context, context.l10n.commonSaveFailed);
    }
  }

  Future<void> _editFeishu() async {
    final l10n = context.l10n;
    final values = await _showChannelForm(
      title: l10n.aiAgentChannelsFeishu,
      enabled: _feishu.enabled,
      fields: <_ChannelField>[
        _ChannelField(
          key: 'dmPolicy',
          label: l10n.aiAgentChannelsDmPolicy,
          initial: _feishu.dmPolicy,
        ),
        _ChannelField(
          key: 'botName',
          label: l10n.aiAgentChannelsBotName,
          initial: _feishu.botName,
        ),
        _ChannelField(
          key: 'appId',
          label: l10n.aiAgentChannelsAppId,
          initial: _feishu.appId,
          requiredWhenEnabled: true,
        ),
        _ChannelField(
          key: 'appSecret',
          label: l10n.aiAgentChannelsAppSecret,
          initial: _feishu.appSecret,
          requiredWhenEnabled: true,
        ),
      ],
    );
    if (values == null || !mounted) return;
    final provider = context.read<AgentsProvider>();
    await _save(
      values: values,
      successLabel: l10n.commonSaveSuccess,
      save: (input) => provider.updateFeishuConfig(
        AgentFeishuConfigUpdateReq(
          agentId: widget.agentId,
          enabled: input.enabled,
          dmPolicy: input['dmPolicy'],
          botName: input['botName'],
          appId: input['appId'],
          appSecret: input['appSecret'],
        ),
      ),
    );
  }

  Future<void> _editTelegram() async {
    final l10n = context.l10n;
    final values = await _showChannelForm(
      title: l10n.aiAgentChannelsTelegram,
      enabled: _telegram.enabled,
      fields: <_ChannelField>[
        _ChannelField(
          key: 'dmPolicy',
          label: l10n.aiAgentChannelsDmPolicy,
          initial: _telegram.dmPolicy,
        ),
        _ChannelField(
          key: 'botToken',
          label: l10n.aiAgentChannelsBotToken,
          initial: _telegram.botToken,
          requiredWhenEnabled: true,
        ),
        _ChannelField(
          key: 'proxy',
          label: l10n.aiAgentChannelsProxy,
          initial: _telegram.proxy,
        ),
      ],
    );
    if (values == null || !mounted) return;
    final provider = context.read<AgentsProvider>();
    await _save(
      values: values,
      successLabel: l10n.commonSaveSuccess,
      save: (input) => provider.updateTelegramConfig(
        AgentTelegramConfigUpdateReq(
          agentId: widget.agentId,
          enabled: input.enabled,
          dmPolicy: input['dmPolicy'],
          botToken: input['botToken'],
          proxy: input['proxy'],
        ),
      ),
    );
  }

  Future<void> _editDiscord() async {
    final l10n = context.l10n;
    final values = await _showChannelForm(
      title: l10n.aiAgentChannelsDiscord,
      enabled: _discord.enabled,
      fields: <_ChannelField>[
        _ChannelField(
          key: 'dmPolicy',
          label: l10n.aiAgentChannelsDmPolicy,
          initial: _discord.dmPolicy,
        ),
        _ChannelField(
          key: 'groupPolicy',
          label: l10n.aiAgentChannelsGroupPolicy,
          initial: _discord.groupPolicy,
        ),
        _ChannelField(
          key: 'token',
          label: l10n.aiAgentChannelsBotToken,
          initial: _discord.token,
          requiredWhenEnabled: true,
        ),
        _ChannelField(
          key: 'proxy',
          label: l10n.aiAgentChannelsProxy,
          initial: _discord.proxy,
        ),
      ],
    );
    if (values == null || !mounted) return;
    final provider = context.read<AgentsProvider>();
    await _save(
      values: values,
      successLabel: l10n.commonSaveSuccess,
      save: (input) => provider.updateDiscordConfig(
        AgentDiscordConfigUpdateReq(
          agentId: widget.agentId,
          enabled: input.enabled,
          dmPolicy: input['dmPolicy'],
          groupPolicy: input['groupPolicy'],
          token: input['token'],
          proxy: input['proxy'],
        ),
      ),
    );
  }

  Future<void> _editWecom() async {
    final l10n = context.l10n;
    final values = await _showChannelForm(
      title: l10n.aiAgentChannelsWecom,
      enabled: _wecom.enabled,
      fields: <_ChannelField>[
        _ChannelField(
          key: 'dmPolicy',
          label: l10n.aiAgentChannelsDmPolicy,
          initial: _wecom.dmPolicy,
        ),
        _ChannelField(
          key: 'botId',
          label: l10n.aiAgentChannelsBotId,
          initial: _wecom.botId,
          requiredWhenEnabled: true,
        ),
        _ChannelField(
          key: 'secret',
          label: l10n.aiAgentChannelsSecret,
          initial: _wecom.secret,
          requiredWhenEnabled: true,
        ),
      ],
    );
    if (values == null || !mounted) return;
    final provider = context.read<AgentsProvider>();
    await _save(
      values: values,
      successLabel: l10n.commonSaveSuccess,
      save: (input) => provider.updateWecomConfig(
        AgentWecomConfigUpdateReq(
          agentId: widget.agentId,
          enabled: input.enabled,
          dmPolicy: input['dmPolicy'],
          botId: input['botId'],
          secret: input['secret'],
        ),
      ),
    );
  }

  Future<void> _editDingTalk() async {
    final l10n = context.l10n;
    final values = await _showChannelForm(
      title: l10n.aiAgentChannelsDingTalk,
      enabled: _dingtalk.enabled,
      fields: <_ChannelField>[
        _ChannelField(
          key: 'dmPolicy',
          label: l10n.aiAgentChannelsDmPolicy,
          initial: _dingtalk.dmPolicy,
        ),
        _ChannelField(
          key: 'clientId',
          label: l10n.aiAgentChannelsClientId,
          initial: _dingtalk.clientId,
          requiredWhenEnabled: true,
        ),
        _ChannelField(
          key: 'clientSecret',
          label: l10n.aiAgentChannelsClientSecret,
          initial: _dingtalk.clientSecret,
          requiredWhenEnabled: true,
        ),
        _ChannelField(
          key: 'allowFrom',
          label: l10n.aiAgentChannelsAllowFrom,
          initial: _dingtalk.allowFrom.join(','),
        ),
        _ChannelField(
          key: 'groupPolicy',
          label: l10n.aiAgentChannelsGroupPolicy,
          initial: _dingtalk.groupPolicy,
        ),
        _ChannelField(
          key: 'groupAllowFrom',
          label: l10n.aiAgentChannelsGroupAllowFrom,
          initial: _dingtalk.groupAllowFrom.join(','),
        ),
      ],
    );
    if (values == null || !mounted) return;
    final provider = context.read<AgentsProvider>();
    await _save(
      values: values,
      successLabel: l10n.commonSaveSuccess,
      save: (input) => provider.updateDingTalkConfig(
        AgentDingTalkConfigUpdateReq(
          agentId: widget.agentId,
          enabled: input.enabled,
          clientId: input['clientId'],
          clientSecret: input['clientSecret'],
          dmPolicy: input['dmPolicy'],
          allowFrom: _splitList(input['allowFrom']),
          groupPolicy: input['groupPolicy'],
          groupAllowFrom: _splitList(input['groupAllowFrom']),
        ),
      ),
    );
  }

  Future<void> _editQQBot() async {
    final l10n = context.l10n;
    final values = await _showChannelForm(
      title: l10n.aiAgentChannelsQQBot,
      enabled: _qqbot.enabled,
      fields: <_ChannelField>[
        _ChannelField(
          key: 'appId',
          label: l10n.aiAgentChannelsAppId,
          initial: _qqbot.appId,
          requiredWhenEnabled: true,
        ),
        _ChannelField(
          key: 'clientSecret',
          label: l10n.aiAgentChannelsClientSecret,
          initial: _qqbot.clientSecret,
          requiredWhenEnabled: true,
        ),
      ],
    );
    if (values == null || !mounted) return;
    final provider = context.read<AgentsProvider>();
    await _save(
      values: values,
      successLabel: l10n.commonSaveSuccess,
      save: (input) => provider.updateQQBotConfig(
        AgentQQBotConfigUpdateReq(
          agentId: widget.agentId,
          enabled: input.enabled,
          appId: input['appId'],
          clientSecret: input['clientSecret'],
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
      subtitle: Text(
        enabled
            ? '${l10n.aiAgentChannelsEnabled} · $policy'
            : l10n.aiAgentChannelsDisabled,
      ),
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
                policy: _feishu.dmPolicy,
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
                policy: '',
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
