import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/data/models/container_models.dart';
import 'package:onepanel_client/features/containers/dialogs/repo_create_dialog.dart';
import 'package:onepanel_client/shared/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

import '../containers_provider.dart';

class ReposTab extends StatelessWidget {
  const ReposTab({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);
    final bottomPad = shellListBottomPadding(context);

    return Selector<ContainersProvider, (List<ContainerRepo>, bool, String?)>(
      selector: (_, provider) {
        final state = provider.reposState;
        return (provider.data.repos, state.isLoading, state.error);
      },
      builder: (context, slice, _) {
        final (repos, isLoading, error) = slice;
        final provider = context.read<ContainersProvider>();

        if (isLoading && repos.isEmpty) {
          return AdaptiveWidthContainer(
            maxWidth: spec.contentMaxWidth,
            child: AppSkeletonList(
              itemCount: 4,
              linesPerCard: 2,
              padding: spec.pagePadding + bottomPad,
            ),
          );
        }

        if (error != null && repos.isEmpty) {
          return ModuleErrorStateWidget(
            message: error,
            onRetry: provider.loadRepos,
          );
        }

        if (repos.isEmpty) {
          return RefreshIndicator(
            onRefresh: provider.loadRepos,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: spec.pagePadding + bottomPad,
              children: [
                const SizedBox(height: AppDesignTokens.spacingXl),
                ModuleEmptyStateWidget(
                  icon: Icons.store_outlined,
                  title: l10n.commonEmpty,
                ),
              ],
            ),
          );
        }

        return PartialErrorToastListener(
          errorMessage: error,
          hasCachedData: repos.isNotEmpty,
          onRetry: provider.loadRepos,
          child: RefreshIndicator(
            onRefresh: provider.loadRepos,
            child: AdaptiveWidthContainer(
              maxWidth: spec.contentMaxWidth,
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: spec.pagePadding + bottomPad,
                itemCount: repos.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: AppDesignTokens.spacingMd),
                itemBuilder: (context, index) {
                  final repo = repos[index];
                  return AppCard(
                    leading: const SectionEntryIconBadge(
                      icon: Icons.store_outlined,
                      color: AppDesignTokens.accentBlue,
                    ),
                    title: repo.name,
                    subtitle: Text(
                      repo.downloadUrl,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: PopupMenuButton<String>(
                      tooltip: l10n.commonActionsMenu(repo.name),
                      onSelected: (value) async {
                        if (value == 'edit') {
                          await showAdaptiveFormPanel<void>(
                            context,
                            builder: (context) => RepoCreateDialog(repo: repo),
                          );
                        } else if (value == 'delete') {
                          final confirm = await ConfirmActionSheetWidget.show(
                            context,
                            title: l10n.commonDelete,
                            message: l10n.commonDeleteRepoConfirm,
                            confirmLabel: l10n.commonDelete,
                            isDestructive: true,
                          );

                          if (confirm == true) {
                            await provider.deleteRepo([repo.id]);
                          }
                        }
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: 'edit',
                          child: Text(l10n.commonEdit),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text(
                            l10n.commonDelete,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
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
    );
  }
}
