import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/data/models/ai/agent_models.dart';
import 'package:onepanel_client/features/ai/agents/agents_provider.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

import 'ai_agent_create_dialog.dart';
import 'ai_agents_detail_widget.dart';

class AIAgentsListWidget extends StatefulWidget {
  const AIAgentsListWidget({super.key});

  @override
  State<AIAgentsListWidget> createState() => _AIAgentsListWidgetState();
}

class _AIAgentsListWidgetState extends State<AIAgentsListWidget> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);

    return Selector<AgentsProvider, (List<AgentItem>, int?, bool, bool)>(
      selector: (_, p) =>
          (p.agents, p.selectedAgent?.id, p.isLoading, p.isMutating),
      builder: (context, _, _) {
        final provider = context.read<AgentsProvider>();
        return AdaptiveWidthContainer(
          maxWidth: spec.contentMaxWidth,
          padding: EdgeInsets.fromLTRB(
            spec.pagePadding.left,
            AppDesignTokens.spacingSm,
            spec.pagePadding.right,
            AppDesignTokens.spacingLg,
          ),
          child: Column(
            children: <Widget>[
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 580;
                  final searchField = ModuleSearchField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    hintText: l10n.aiAgentsSearchHint,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: provider.searchAgents,
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: l10n.commonClear,
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                              provider.searchAgents('');
                            },
                            icon: const Icon(Icons.close_rounded, size: 18),
                          ),
                  );
                  final actions = Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FilledButton.icon(
                        onPressed: provider.isMutating
                            ? null
                            : () => _showCreateDialog(context),
                        icon: const Icon(Icons.add_outlined, size: 18),
                        label: Text(l10n.commonCreate),
                      ),
                      const SizedBox(width: AppDesignTokens.spacingSm),
                      IconButton.filledTonal(
                        tooltip: l10n.commonRefresh,
                        onPressed: provider.isLoading
                            ? null
                            : () => provider.searchAgents(
                                  _searchController.text.trim(),
                                ),
                        icon: const Icon(Icons.refresh_outlined),
                      ),
                    ],
                  );
                  if (isWide) {
                    return Row(
                      children: [
                        Expanded(child: searchField),
                        const SizedBox(width: AppDesignTokens.spacingSm),
                        actions,
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      searchField,
                      const SizedBox(height: AppDesignTokens.spacingSm),
                      Align(alignment: Alignment.centerRight, child: actions),
                    ],
                  );
                },
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (provider.isLoading && provider.agents.isEmpty) {
                      return const AppSkeletonList(
                        itemCount: 3,
                        linesPerCard: 2,
                        padding: EdgeInsets.zero,
                      );
                    }

                    if (provider.agents.isEmpty && !provider.isLoading) {
                      return ModuleEmptyStateWidget(
                        title: l10n.aiAgentsNoAgents,
                        description: l10n.aiAgentsNoAgentsDesc,
                        icon: Icons.smart_toy_outlined,
                        actions: [
                          FilledButton.icon(
                            onPressed: provider.isMutating
                                ? null
                                : () => _showCreateDialog(context),
                            icon: const Icon(Icons.add_outlined),
                            label: Text(l10n.commonCreate),
                          ),
                        ],
                      );
                    }

                    final list = _buildAgentList(context, provider);
                    final detail = AIAgentsDetailWidget(
                      key: ValueKey<int>(provider.selectedAgent?.id ?? 0),
                    );

                    if (constraints.maxWidth < 900) {
                      return Column(
                        children: <Widget>[
                          SizedBox(height: 240, child: list),
                          const SizedBox(height: AppDesignTokens.spacingSm),
                          Expanded(child: detail),
                        ],
                      );
                    }

                    return Row(
                      children: <Widget>[
                        SizedBox(
                          width: spec.dialogConstraints.maxWidth,
                          child: list,
                        ),
                        const SizedBox(width: AppDesignTokens.spacingMd),
                        Expanded(child: detail),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAgentList(BuildContext context, AgentsProvider provider) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return RepaintBoundary(
      child: SectionCard(
        padding: EdgeInsets.zero,
        child: ListView.separated(
          scrollCacheExtent: const ScrollCacheExtent.pixels(600),
          itemCount: provider.agents.length,
        separatorBuilder: (_, _) => Divider(
          height: 1,
          color: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
        itemBuilder: (context, index) {
          final item = provider.agents[index];
          final selected = provider.selectedAgent?.id == item.id;
          return ExpressiveRow(
            leadingIcon: Icons.smart_toy_outlined,
            title: item.name ?? '-',
            subtitle: '${item.agentType ?? '-'}  ·  ${item.status ?? '-'}',
            trailing: IconButton(
              icon: Icon(
                Icons.delete_outline,
                color: selected ? scheme.primary : scheme.error,
              ),
              tooltip: l10n.commonDelete,
              onPressed: provider.isMutating || item.id == null
                  ? null
                  : () => _confirmDelete(context, item.id!),
            ),
            onTap: () => provider.selectAgent(item),
          );
        },
      ),
      ),
    );
  }

  Future<void> _showCreateDialog(BuildContext context) async {
    final provider = context.read<AgentsProvider>();
    await showAdaptiveFormPanel<void>(
      context,
      contentBuilder: (_) => Padding(
        padding: AppDesignTokens.cardPadding,
        child: ChangeNotifierProvider.value(
          value: provider,
          child: const AIAgentCreateDialog(),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, int id) async {
    final l10n = context.l10n;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.commonDelete,
      message: l10n.aiAgentsDeleteConfirm,
      confirmLabel: l10n.commonDelete,
      isDestructive: true,
    );
    if (confirmed == true && context.mounted) {
      await context.read<AgentsProvider>().deleteAgent(id);
    }
  }
}
