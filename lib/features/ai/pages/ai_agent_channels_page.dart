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

part 'ai_agent_channels_page_actions_part.dart';
part 'ai_agent_channels_page_editors_part.dart';

/// 智能体渠道配置页：飞书、Telegram、Discord、企业微信、钉钉、QQ 机器人与微信渠道配置。
class AiAgentChannelsPage extends StatefulWidget {
  const AiAgentChannelsPage({
    required this.agentId,
    this.agentType,
    super.key,
  });

  final int agentId;
  final String? agentType;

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
  bool _weixinSupportsUnbind = false;
  String? _weixinLoadError;
  Map<String, bool> _plugins = const <String, bool>{};
  bool _isLoading = true;
  String? _error;

  String get _normalizedAgentType =>
      (widget.agentType ?? '').trim().toLowerCase();

  bool get _isHermesAgent => _normalizedAgentType.contains('hermes');

  bool get _isOpenClawAgent => _normalizedAgentType == 'openclaw';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<({bool enabled, bool supportsUnbind, String? error})> _loadWeixinState(
    AgentsProvider provider,
  ) async {
    // 1Panel 上游 GetWeixinConfig 仅支持 Hermes；OpenClaw 通过插件安装态与扫码登录接入。
    if (_isOpenClawAgent) {
      return (enabled: false, supportsUnbind: false, error: null);
    }
    try {
      final enabled = await provider.fetchWeixinChannelEnabled(widget.agentId);
      return (enabled: enabled, supportsUnbind: true, error: null);
    } catch (error) {
      if (_isHermesAgent) {
        return (
          enabled: false,
          supportsUnbind: true,
          error: ErrorMessageUtils.userFacingMessage(error),
        );
      }
      // 未传入 agentType 时，OpenClaw 返回不支持不阻断其余渠道加载。
      return (enabled: false, supportsUnbind: false, error: null);
    }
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
        _loadWeixinState(provider),
        provider.fetchChannelPlugins(widget.agentId, _channelTypes),
      ]);
      if (!mounted) return;
      final weixin = results[6]
          as ({bool enabled, bool supportsUnbind, String? error});
      setState(() {
        _feishu = results[0] as AgentFeishuConfig;
        _telegram = results[1] as AgentTelegramConfig;
        _discord = results[2] as AgentDiscordConfig;
        _wecom = results[3] as AgentWecomConfig;
        _dingtalk = results[4] as AgentDingTalkConfig;
        _qqbot = results[5] as AgentQQBotConfig;
        _weixinEnabled = weixin.enabled;
        _weixinSupportsUnbind = weixin.supportsUnbind;
        _weixinLoadError = weixin.error;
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
                  _weixinLoadError ??
                      (_weixinSupportsUnbind
                          ? (_weixinEnabled
                              ? l10n.aiAgentChannelsEnabled
                              : l10n.aiAgentChannelsDisabled)
                          : ((_plugins['weixin'] ?? false)
                              ? l10n.aiAgentChannelsWeixinLogin
                              : l10n.aiAgentChannelsInstallPlugin)),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!_isHermesAgent && !(_plugins['weixin'] ?? true))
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
                      if (_weixinSupportsUnbind)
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
