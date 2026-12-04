import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/ai/agent_hermes_session_models.dart';
import 'package:onepanel_client/features/ai/agents/agents_provider.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

/// Hermes 聊天会话管理页：列出会话，支持重命名与删除。
class AiHermesSessionsPage extends StatefulWidget {
  const AiHermesSessionsPage({required this.agentId, super.key});

  final int agentId;

  @override
  State<AiHermesSessionsPage> createState() => _AiHermesSessionsPageState();
}

class _AiHermesSessionsPageState extends State<AiHermesSessionsPage> {
  List<AgentHermesChatSessionItem> _sessions =
      const <AgentHermesChatSessionItem>[];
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
      final sessions = await context
          .read<AgentsProvider>()
          .fetchHermesChatSessions(widget.agentId);
      if (!mounted) return;
      setState(() {
        _sessions = sessions;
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

  Future<void> _rename(AgentHermesChatSessionItem session) async {
    final l10n = context.l10n;
    final title = await showAppTextInputDialog(
      context,
      title: l10n.aiHermesSessionsRename,
      labelText: l10n.aiHermesSessionsTitleField,
      initialValue: session.title,
    );
    if (title == null || title.trim().isEmpty || !mounted) return;
    final ok = await context.read<AgentsProvider>().renameHermesChatSession(
          widget.agentId,
          session.id,
          title.trim(),
        );
    if (!mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
      await _load();
    } else {
      SnackBarUtils.showError(context, l10n.commonSaveFailed);
    }
  }

  Future<void> _delete(AgentHermesChatSessionItem session) async {
    final l10n = context.l10n;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.commonDelete,
      message: l10n.aiHermesSessionsDeleteConfirm,
      confirmLabel: l10n.commonDelete,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    final ok = await context.read<AgentsProvider>().deleteHermesChatSession(
          widget.agentId,
          session.id,
        );
    if (!mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, l10n.commonDeleted);
      await _load();
    } else {
      SnackBarUtils.showError(context, l10n.commonDeleteFailed);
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
        title: Text(l10n.aiHermesSessionsTitle),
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
        isEmpty: _sessions.isEmpty,
        errorMessage: _error,
        onRetry: _load,
        emptyIcon: Icons.forum_outlined,
        emptyTitle: l10n.aiHermesSessionsEmpty,
        child: AdaptiveWidthContainer(
          maxWidth: spec.contentMaxWidth,
          child: ListView.separated(
            padding: AppDesignTokens.scrollPagePadding(context),
            itemCount: _sessions.length,
            separatorBuilder: (_, __) =>
                const SizedBox(height: AppDesignTokens.spacingMd),
            itemBuilder: (context, index) {
              final session = _sessions[index];
              return AppCard(
                leading: const SectionEntryIconBadge(
                  icon: Icons.forum_outlined,
                  color: AppDesignTokens.accentBlue,
                ),
                title: session.title.isEmpty ? session.id : session.title,
                subtitle: Text(
                  '${session.model} · ${session.messageCount} · '
                  '${session.lastActive}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      tooltip: l10n.aiHermesSessionsRename,
                      onPressed: () => _rename(session),
                    ),
                    IconButton(
                      icon: Icon(Icons.delete_outline, color: scheme.error),
                      tooltip: l10n.commonDelete,
                      onPressed: () => _delete(session),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
