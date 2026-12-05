import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/ai/agent_skill_models.dart';
import 'package:onepanel_client/features/ai/agents/agents_provider.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

/// 智能体已安装技能页：列出技能并支持卸载。
class AiAgentSkillsPage extends StatelessWidget {
  const AiAgentSkillsPage({required this.agentName, super.key});

  final String agentName;

  Future<void> _uninstall(
    BuildContext context,
    AgentsProvider provider,
    AgentSkillItem skill,
  ) async {
    final l10n = context.l10n;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.aiAgentSkillsUninstall,
      message: l10n.aiAgentSkillsUninstallConfirm,
      confirmLabel: l10n.aiAgentSkillsUninstall,
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final ok = await provider.uninstallAgentSkill(skill.name);
    if (!context.mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, l10n.commonDeleted);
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
        title: Text('${l10n.aiAgentSkillsTitle} · $agentName'),
        actions: [
          IconButton(
            tooltip: l10n.commonRefresh,
            icon: const Icon(Icons.refresh_outlined),
            onPressed: () => context.read<AgentsProvider>().refreshSelectedAgent(),
          ),
        ],
      ),
      body: Consumer<AgentsProvider>(
        builder: (context, provider, _) {
          final skills = provider.skills;
          return AsyncStatePageBodyWidget(
            isLoading: false,
            isEmpty: skills.isEmpty,
            emptyIcon: Icons.extension_outlined,
            emptyTitle: l10n.aiAgentSkillsEmpty,
            child: AdaptiveWidthContainer(
              maxWidth: spec.contentMaxWidth,
              child: ListView.separated(
                padding: AppDesignTokens.scrollPagePadding(context),
                itemCount: skills.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppDesignTokens.spacingMd),
                itemBuilder: (context, index) {
                  final skill = skills[index];
                  return AppCard(
                    leading: const SectionEntryIconBadge(
                      icon: Icons.extension_outlined,
                      color: AppDesignTokens.accentPurple,
                    ),
                    title: skill.name,
                    subtitle: Text(skill.description),
                    trailing: IconButton(
                      icon: Icon(Icons.delete_outline, color: scheme.error),
                      tooltip: l10n.aiAgentSkillsUninstall,
                      onPressed: () => _uninstall(context, provider, skill),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
