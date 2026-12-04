import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/ai/agent_channel_social_models.dart';
import 'package:onepanel_client/features/ai/agents/agents_provider.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

/// 智能体渠道配置页：飞书与 Telegram 的开关、私聊策略与凭据。
class AiAgentChannelsPage extends StatefulWidget {
  const AiAgentChannelsPage({required this.agentId, super.key});

  final int agentId;

  @override
  State<AiAgentChannelsPage> createState() => _AiAgentChannelsPageState();
}

class _AiAgentChannelsPageState extends State<AiAgentChannelsPage> {
  AgentFeishuConfig _feishu = const AgentFeishuConfig();
  AgentTelegramConfig _telegram = const AgentTelegramConfig();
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
      ]);
      if (!mounted) return;
      setState(() {
        _feishu = results[0] as AgentFeishuConfig;
        _telegram = results[1] as AgentTelegramConfig;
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

  Future<void> _editFeishu() async {
    final l10n = context.l10n;
    final form = GlobalKey<FormState>();
    var enabled = _feishu.enabled;
    var dmPolicy = _feishu.dmPolicy;
    var botName = _feishu.botName;
    var appId = _feishu.appId;
    var appSecret = _feishu.appSecret;
    final saved = await showAdaptiveFormPanel<bool>(
      context,
      builder: (dialogContext) => AppFormPanel(
        title: l10n.aiAgentChannelsFeishu,
        confirmLabel: l10n.commonSave,
        onConfirm: () async {
          if (form.currentState!.validate()) {
            Navigator.of(dialogContext).pop(true);
          }
        },
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FormField<bool>(
                initialValue: enabled,
                builder: (field) => InputDecorator(
                  decoration: InputDecoration(
                    labelText: l10n.aiAgentChannelsEnabled,
                  ),
                  child: Switch(
                    value: enabled,
                    onChanged: (value) {
                      enabled = value;
                      field.didChange(value);
                    },
                  ),
                ),
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              TextFormField(
                initialValue: dmPolicy,
                decoration: InputDecoration(
                  labelText: l10n.aiAgentChannelsDmPolicy,
                ),
                onChanged: (value) => dmPolicy = value,
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              TextFormField(
                initialValue: botName,
                decoration: InputDecoration(
                  labelText: l10n.aiAgentChannelsBotName,
                ),
                onChanged: (value) => botName = value,
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              TextFormField(
                initialValue: appId,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: l10n.aiAgentChannelsAppId,
                ),
                onChanged: (value) => appId = value,
                validator: (value) {
                  if (!enabled) return null;
                  return (value == null || value.trim().isEmpty)
                      ? l10n.aiAccountModelFieldRequired
                      : null;
                },
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              TextFormField(
                initialValue: appSecret,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: l10n.aiAgentChannelsAppSecret,
                ),
                onChanged: (value) => appSecret = value,
                validator: (value) {
                  if (!enabled) return null;
                  return (value == null || value.trim().isEmpty)
                      ? l10n.aiAccountModelFieldRequired
                      : null;
                },
              ),
            ],
          ),
        ),
      ),
    );
    if (saved != true || !mounted) return;
    final ok = await context.read<AgentsProvider>().updateFeishuConfig(
          AgentFeishuConfigUpdateReq(
            agentId: widget.agentId,
            enabled: enabled,
            dmPolicy: dmPolicy.trim(),
            botName: botName.trim(),
            appId: appId.trim(),
            appSecret: appSecret.trim(),
          ),
        );
    if (!mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, context.l10n.commonSaveSuccess);
      await _load();
    } else {
      SnackBarUtils.showError(context, context.l10n.commonSaveFailed);
    }
  }

  Future<void> _editTelegram() async {
    final l10n = context.l10n;
    final form = GlobalKey<FormState>();
    var enabled = _telegram.enabled;
    var dmPolicy = _telegram.dmPolicy;
    var botToken = _telegram.botToken;
    var proxy = _telegram.proxy;
    final saved = await showAdaptiveFormPanel<bool>(
      context,
      builder: (dialogContext) => AppFormPanel(
        title: l10n.aiAgentChannelsTelegram,
        confirmLabel: l10n.commonSave,
        onConfirm: () async {
          if (form.currentState!.validate()) {
            Navigator.of(dialogContext).pop(true);
          }
        },
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FormField<bool>(
                initialValue: enabled,
                builder: (field) => InputDecorator(
                  decoration: InputDecoration(
                    labelText: l10n.aiAgentChannelsEnabled,
                  ),
                  child: Switch(
                    value: enabled,
                    onChanged: (value) {
                      enabled = value;
                      field.didChange(value);
                    },
                  ),
                ),
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              TextFormField(
                initialValue: dmPolicy,
                decoration: InputDecoration(
                  labelText: l10n.aiAgentChannelsDmPolicy,
                ),
                onChanged: (value) => dmPolicy = value,
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              TextFormField(
                initialValue: botToken,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: l10n.aiAgentChannelsBotToken,
                ),
                onChanged: (value) => botToken = value,
                validator: (value) {
                  if (!enabled) return null;
                  return (value == null || value.trim().isEmpty)
                      ? l10n.aiAccountModelFieldRequired
                      : null;
                },
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              TextFormField(
                initialValue: proxy,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: l10n.aiAgentChannelsProxy,
                ),
                onChanged: (value) => proxy = value,
              ),
            ],
          ),
        ),
      ),
    );
    if (saved != true || !mounted) return;
    final ok = await context.read<AgentsProvider>().updateTelegramConfig(
          AgentTelegramConfigUpdateReq(
            agentId: widget.agentId,
            enabled: enabled,
            dmPolicy: dmPolicy.trim(),
            botToken: botToken.trim(),
            proxy: proxy.trim(),
          ),
        );
    if (!mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, context.l10n.commonSaveSuccess);
      await _load();
    } else {
      SnackBarUtils.showError(context, context.l10n.commonSaveFailed);
    }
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
              AppCard(
                leading: const SectionEntryIconBadge(
                  icon: Icons.chat_outlined,
                  color: AppDesignTokens.accentBlue,
                ),
                title: l10n.aiAgentChannelsFeishu,
                subtitle: Text(
                  _feishu.enabled
                      ? '${l10n.aiAgentChannelsEnabled} · ${_feishu.dmPolicy}'
                      : l10n.aiAgentChannelsDisabled,
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: l10n.commonEdit,
                  onPressed: _editFeishu,
                ),
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              AppCard(
                leading: const SectionEntryIconBadge(
                  icon: Icons.send_outlined,
                  color: AppDesignTokens.accentBlue,
                ),
                title: l10n.aiAgentChannelsTelegram,
                subtitle: Text(
                  _telegram.enabled
                      ? '${l10n.aiAgentChannelsEnabled} · ${_telegram.dmPolicy}'
                      : l10n.aiAgentChannelsDisabled,
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: l10n.commonEdit,
                  onPressed: _editTelegram,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
