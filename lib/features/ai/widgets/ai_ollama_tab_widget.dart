import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/ai_models.dart';
import 'package:onepanel_client/data/repositories/ai_repository.dart';
import 'package:onepanel_client/features/ai/providers/ai_provider.dart';
import 'package:onepanel_client/features/ai/widgets/ai_ollama_tab_actions.dart';
import 'package:onepanel_client/shared/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

class AIOllamaTabWidget extends StatefulWidget {
  const AIOllamaTabWidget({super.key});

  @override
  State<AIOllamaTabWidget> createState() => _AIOllamaTabWidgetState();
}

class _AIOllamaTabWidgetState extends State<AIOllamaTabWidget> {
  final _searchController = TextEditingController();
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AIProvider>().searchOllamaModels();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _search(AIProvider provider) {
    final query = _searchController.text.trim();
    return provider.searchOllamaModels(info: query.isEmpty ? null : query);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);
    final bottomPad = shellListBottomPadding(context);

    return Selector<AIProvider, (List<OllamaModel>, bool, String?, String?)>(
      selector: (_, p) => (
        p.ollamaModelList,
        p.isLoading,
        p.errorMessage,
        p.lastOperationMessage,
      ),
      builder: (context, slice, _) {
        final provider = context.read<AIProvider>();
        return PartialErrorToastListener(
          errorMessage: provider.errorMessage,
          hasCachedData: provider.ollamaModelList.isNotEmpty,
          onRetry: () => _search(provider),
          child: RefreshIndicator(
            onRefresh: () => _search(provider),
            child: AdaptiveWidthContainer(
              maxWidth: spec.contentMaxWidth,
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      spec.pagePadding.left,
                      AppDesignTokens.spacingMd,
                      spec.pagePadding.right,
                      AppDesignTokens.spacingSm,
                    ),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide = constraints.maxWidth >= 600;
                        final searchField = ModuleSearchField(
                          controller: _searchController,
                          textInputAction: TextInputAction.search,
                          hintText: l10n.commonSearch,
                          onChanged: (_) => setState(() {}),
                          onSubmitted: (_) => _search(provider),
                          suffixIcon: _searchController.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: l10n.commonClear,
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {});
                                    _search(provider);
                                  },
                                  icon: const Icon(Icons.close_rounded, size: 18),
                                ),
                        );
                        final actions = Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FilledButton.icon(
                              onPressed: provider.isLoading
                                  ? null
                                  : () => AIOllamaTabActions.handleCreate(
                                        context,
                                        provider,
                                      ),
                              icon: const Icon(Icons.add_outlined, size: 18),
                              label: Text(l10n.aiModelCreate),
                            ),
                            const SizedBox(width: AppDesignTokens.spacingSm),
                            IconButton.filledTonal(
                              tooltip: l10n.aiModelSync,
                              onPressed: provider.isLoading
                                  ? null
                                  : () => AIOllamaTabActions.runAction(
                                        context,
                                        provider,
                                        provider.syncOllamaModels,
                                      ),
                              icon: const Icon(Icons.sync_rounded),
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
                            Align(
                              alignment: Alignment.centerRight,
                              child: actions,
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  Expanded(
                    child: _buildListBody(context, provider, spec, bottomPad, l10n),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildListBody(
    BuildContext context,
    AIProvider provider,
    AdaptiveLayoutSpec spec,
    EdgeInsets bottomPad,
    AppLocalizations l10n,
  ) {
    if (provider.isLoading && provider.ollamaModelList.isEmpty) {
      return AppSkeletonList(
        itemCount: 4,
        linesPerCard: 2,
        padding: spec.pagePadding + bottomPad,
      );
    }

    if (provider.errorMessage != null && provider.ollamaModelList.isEmpty) {
      return ModuleErrorStateWidget(
        message: provider.errorMessage,
        onRetry: () => _search(provider),
      );
    }

    if (provider.ollamaModelList.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: spec.pagePadding + bottomPad,
        children: [
          const SizedBox(height: AppDesignTokens.spacingLg),
          ModuleEmptyStateWidget(
            title: l10n.aiOllamaEmpty,
            description: l10n.aiOllamaEmptyDesc,
            icon: Icons.memory_outlined,
            actions: [
              FilledButton.icon(
                onPressed: provider.isLoading
                    ? null
                    : () => AIOllamaTabActions.handleCreate(context, provider),
                icon: const Icon(Icons.add_outlined),
                label: Text(l10n.aiModelCreate),
              ),
              FilledButton.tonalIcon(
                onPressed: provider.isLoading
                    ? null
                    : () => AIOllamaTabActions.runAction(
                          context,
                          provider,
                          provider.syncOllamaModels,
                        ),
                icon: const Icon(Icons.sync_rounded),
                label: Text(l10n.aiModelSync),
              ),
            ],
          ),
        ],
      );
    }

    final models = provider.ollamaModelList;
    final hasOpMessage = (provider.lastOperationMessage ?? '').isNotEmpty;

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 720 ? 2 : 1;
        final rowCount = (models.length + columns - 1) ~/ columns;
        const gap = AppDesignTokens.spacingMd;

        return ListView.builder(
          scrollCacheExtent: const ScrollCacheExtent.pixels(600),
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            spec.pagePadding.left,
            AppDesignTokens.spacingXs,
            spec.pagePadding.right,
            AppDesignTokens.spacingXl + bottomPad.bottom,
          ),
          itemCount: rowCount + (hasOpMessage ? 1 : 0),
          itemBuilder: (context, rowIndex) {
            if (hasOpMessage && rowIndex == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: gap),
                child: SectionCard(
                  title: l10n.aiOperationResult,
                  padding: AppDesignTokens.cardPadding,
                  action: IconButton(
                    tooltip: l10n.commonClose,
                    onPressed: provider.clearLastOperationMessage,
                    icon: const Icon(Icons.close_rounded),
                  ),
                  child: SelectableText(provider.lastOperationMessage!),
                ),
              );
            }
            final dataRowIndex = hasOpMessage ? rowIndex - 1 : rowIndex;
            final start = dataRowIndex * columns;
            return Padding(
              padding: const EdgeInsets.only(bottom: gap),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var col = 0; col < columns; col++) ...[
                    if (col > 0) const SizedBox(width: gap),
                    Expanded(
                      child: start + col < models.length
                          ? RepaintBoundary(
                              child: _buildModelCard(
                                context,
                                provider,
                                models[start + col],
                                l10n,
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildModelCard(
    BuildContext context,
    AIProvider provider,
    OllamaModel model,
    AppLocalizations l10n,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final modelName = model.name ?? '-';
    final modelId = model.id ?? 0;

    return AppCard(
      leading: const SectionEntryIconBadge(
        icon: Icons.smart_toy_outlined,
        color: AppDesignTokens.accentIndigo,
      ),
      title: modelName,
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if ((model.size ?? '').trim().isNotEmpty)
                StatusLabelWidget(
                  label: model.size!,
                  color: scheme.onSecondaryContainer,
                  backgroundColor: scheme.secondaryContainer,
                  radius: AppDesignTokens.radiusSm,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                ),
              if ((model.modified ?? '').trim().isNotEmpty)
                Text(
                  model.modified!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
            ],
          ),
          if ((model.description ?? '').trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                model.description!.trim(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
            ),
        ],
      ),
      trailing: PopupMenuButton<String>(
        tooltip: l10n.commonActionsMenu(modelName),
        onSelected: (value) async {
          if (value == 'editDesc' && modelId > 0) {
            final next = await showAppTextInputDialog(
              context,
              title: l10n.aiOllamaDescriptionEdit,
              labelText: l10n.aiOllamaDescriptionLabel,
              initialValue: model.description ?? '',
              maxLines: 3,
              allowEmpty: true,
            );
            if (next == null || !context.mounted) return;
            final trimmed = next.trim();
            if (trimmed.length > 256) {
              SnackBarUtils.showError(
                context,
                l10n.aiOllamaDescriptionTooLong,
              );
              return;
            }
            try {
              final api = await AIRepository().getApi();
              await api.updateOllamaModelDescription(
                OllamaModelDescriptionUpdateReq(
                  id: modelId,
                  description: trimmed,
                ),
              );
              if (!context.mounted) return;
              SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
              await provider.syncOllamaModels();
            } catch (e) {
              if (context.mounted) {
                SnackBarUtils.showError(context, '$e');
              }
            }
          } else if (value == 'load') {
            AIOllamaTabActions.runAction(
              context,
              provider,
              () => provider.loadOllamaModel(name: modelName),
            );
          } else if (value == 'close') {
            AIOllamaTabActions.runAction(
              context,
              provider,
              () => provider.closeOllamaModel(name: modelName),
            );
          } else if (value == 'recreate') {
            AIOllamaTabActions.runAction(
              context,
              provider,
              () => provider.recreateOllamaModel(name: modelName),
            );
          } else if (value == 'delete' && modelId > 0) {
            AIOllamaTabActions.handleDelete(context, provider, modelId);
          }
        },
        itemBuilder: (_) => [
          if (modelId > 0)
            PopupMenuItem(
              value: 'editDesc',
              child: Text(l10n.aiOllamaDescriptionEdit),
            ),
          PopupMenuItem(value: 'load', child: Text(l10n.commonLoad)),
          PopupMenuItem(value: 'close', child: Text(l10n.commonClose)),
          PopupMenuItem(value: 'recreate', child: Text(l10n.aiModelRecreate)),
          PopupMenuItem(
            value: 'delete',
            child: Text(
              l10n.commonDelete,
              style: TextStyle(color: scheme.error),
            ),
          ),
        ],
      ),
    );
  }
}
