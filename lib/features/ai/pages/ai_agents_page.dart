import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/ai/agent_account_models.dart';
import 'package:onepanel_client/data/models/ai/agent_core_models.dart';
import 'package:onepanel_client/features/ai/agents/agents_provider.dart';
import 'package:onepanel_client/features/ai/agents/agents_repository.dart';
import 'package:onepanel_client/features/ai/pages/ai_agent_channels_page.dart';
import 'package:onepanel_client/features/ai/pages/ai_agent_plugins_page.dart';
import 'package:onepanel_client/features/ai/pages/ai_hermes_sessions_page.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

/// AI Agent management page.
/// Mirrors frontend's ai/agents/agent page: list/create/delete agents.
class AiAgentsPage extends StatefulWidget {
  const AiAgentsPage({super.key});

  @override
  State<AiAgentsPage> createState() => _AiAgentsPageState();
}

class _AiAgentsPageState extends State<AiAgentsPage> {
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
      await provider.loadInitial();
      if (mounted) setState(() => _isLoading = false);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _deleteAgent(int agentId) async {
    try {
      final repo = AgentsRepository();
      await repo.deleteAgent(AgentDeleteReq(id: agentId, taskID: ''));
      if (!mounted) return;
      SnackBarUtils.showSuccess(context, context.l10n.commonDeleted);
      _load();
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(context, context.l10n.commonDeleteFailed);
      }
    }
  }

  Future<void> _resetToken(int agentId) async {
    final l10n = context.l10n;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.aiAgentsResetToken,
      message: l10n.aiAgentsResetTokenConfirmMessage,
      confirmLabel: l10n.aiAgentsResetToken,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    final ok = await context.read<AgentsProvider>().resetAgentToken(agentId);
    if (!mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
      _load();
    } else {
      SnackBarUtils.showError(context, l10n.commonSaveFailed);
    }
  }

  Future<void> _configureModel(int agentId) async {
    final l10n = context.l10n;
    final provider = context.read<AgentsProvider>();
    final accounts = provider.accounts;
    if (accounts.isEmpty) {
      SnackBarUtils.showError(context, l10n.aiAgentsModelConfigNoAccounts);
      return;
    }
    final account = await showAppSelectionDialog<AgentAccountItem>(
      context,
      title: l10n.aiAgentsModelConfigAccount,
      builder: (dialogContext) => ListView(
        shrinkWrap: true,
        children: [
          for (final account in accounts)
            SimpleDialogOption(
              onPressed: () => Navigator.of(dialogContext).pop(account),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(account.name),
                  Text(
                    account.providerName,
                    style: Theme.of(dialogContext).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
    if (account == null || !mounted) return;
    if (account.models.isEmpty) {
      SnackBarUtils.showError(context, l10n.aiAgentsModelConfigNoModels);
      return;
    }
    final modelId = await showAppSelectionDialog<String>(
      context,
      title: l10n.aiAgentsModelConfigModel,
      builder: (dialogContext) => ListView(
        shrinkWrap: true,
        children: [
          for (final model in account.models)
            SimpleDialogOption(
              onPressed: () => Navigator.of(dialogContext).pop(model.id),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(model.name),
                  Text(
                    model.id,
                    style: Theme.of(dialogContext).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
    if (modelId == null || !mounted) return;
    final ok = await provider.updateAgentModelConfig(
      agentId: agentId,
      accountId: account.id,
      model: modelId,
    );
    if (!mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
    } else {
      SnackBarUtils.showError(context, l10n.commonSaveFailed);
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
        title: Text(l10n.aiAgentsTitle),
        actions: [
          IconButton(
            tooltip: l10n.commonRefresh,
            icon: const Icon(Icons.refresh_outlined),
            onPressed: _load,
          ),
        ],
      ),
      body: Consumer<AgentsProvider>(
        builder: (context, provider, _) {
          final agents = provider.agents;
          return AsyncStatePageBodyWidget(
            isLoading: _isLoading,
            isEmpty: agents.isEmpty,
            errorMessage: _error,
            onRetry: _load,
            emptyIcon: Icons.smart_toy_outlined,
            emptyTitle: l10n.aiAgentsNoAgents,
            child: RefreshIndicator(
              onRefresh: _load,
              child: AdaptiveWidthContainer(
                maxWidth: spec.contentMaxWidth,
                child: ListView.separated(
                  padding: AppDesignTokens.scrollPagePadding(context),
                  itemCount: agents.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppDesignTokens.spacingMd),
                  itemBuilder: (context, index) {
                    final agent = agents[index];
                    return AppCard(
                      leading: const SectionEntryIconBadge(
                        icon: Icons.smart_toy_outlined,
                        color: AppDesignTokens.accentBlue,
                      ),
                      title: agent.name ?? 'Unnamed',
                      subtitle: Text(
                        '${l10n.aiAgentsTypeWith(agent.agentType ?? 'N/A')} · '
                        '${l10n.commonStatus}: ${agent.status ?? 'N/A'}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.forum_outlined),
                            tooltip: l10n.aiHermesSessionsTitle,
                            onPressed: agent.id == null
                                ? null
                                : () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => AiHermesSessionsPage(
                                          agentId: agent.id!,
                                        ),
                                      ),
                                    ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.hub_outlined),
                            tooltip: l10n.aiAgentChannelsTitle,
                            onPressed: agent.id == null
                                ? null
                                : () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => AiAgentChannelsPage(
                                          agentId: agent.id!,
                                        ),
                                      ),
                                    ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.tune_outlined),
                            tooltip: l10n.aiAgentsModelConfig,
                            onPressed: agent.id == null
                                ? null
                                : () => _configureModel(agent.id!),
                          ),
                          IconButton(
                            icon: const Icon(Icons.key_outlined),
                            tooltip: l10n.aiAgentsResetToken,
                            onPressed: agent.id == null
                                ? null
                                : () => _resetToken(agent.id!),
                          ),
                          IconButton(
                            icon: const Icon(Icons.extension_outlined),
                            tooltip: l10n.aiAgentPluginsTitle,
                            onPressed: agent.id == null
                                ? null
                                : () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => AiAgentPluginsPage(
                                          agentId: agent.id.toString(),
                                        ),
                                      ),
                                    ),
                          ),
                          IconButton(
                            icon: Icon(
                              Icons.delete_outline,
                              color: scheme.error,
                            ),
                            tooltip: l10n.commonDelete,
                            onPressed: () => _deleteAgent(agent.id ?? 0),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
