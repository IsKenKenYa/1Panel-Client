import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/data/models/container_models.dart';
import 'package:onepanel_client/features/containers/dialogs/template_create_dialog.dart';
import 'package:onepanel_client/shared/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

import '../containers_provider.dart';

class TemplatesTab extends StatelessWidget {
  const TemplatesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);
    final bottomPad = shellListBottomPadding(context);

    return Selector<ContainersProvider,
        (List<ContainerTemplate>, bool, String?)>(
      selector: (_, provider) {
        final state = provider.templatesState;
        return (provider.data.templates, state.isLoading, state.error);
      },
      builder: (context, slice, _) {
        final (templates, isLoading, error) = slice;
        final provider = context.read<ContainersProvider>();

        if (isLoading && templates.isEmpty) {
          return AdaptiveWidthContainer(
            maxWidth: spec.contentMaxWidth,
            child: AppSkeletonList(
              itemCount: 4,
              linesPerCard: 2,
              padding: spec.pagePadding + bottomPad,
            ),
          );
        }

        if (error != null && templates.isEmpty) {
          return ModuleErrorStateWidget(
            message: error,
            onRetry: provider.loadTemplates,
          );
        }

        if (templates.isEmpty) {
          return RefreshIndicator(
            onRefresh: provider.loadTemplates,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: spec.pagePadding + bottomPad,
              children: [
                const SizedBox(height: AppDesignTokens.spacingXl),
                ModuleEmptyStateWidget(
                  icon: Icons.description_outlined,
                  title: l10n.commonEmpty,
                ),
              ],
            ),
          );
        }

        return PartialErrorToastListener(
          errorMessage: error,
          hasCachedData: templates.isNotEmpty,
          onRetry: provider.loadTemplates,
          child: RefreshIndicator(
            onRefresh: provider.loadTemplates,
            child: AdaptiveWidthContainer(
              maxWidth: spec.contentMaxWidth,
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: spec.pagePadding + bottomPad,
                itemCount: templates.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: AppDesignTokens.spacingMd),
                itemBuilder: (context, index) {
                  final template = templates[index];
                  return AppCard(
                    leading: const SectionEntryIconBadge(
                      icon: Icons.description_outlined,
                      color: AppDesignTokens.accentPurple,
                    ),
                    title: template.name,
                    subtitle: Text(
                      template.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: PopupMenuButton<String>(
                      tooltip: l10n.commonActionsMenu(template.name),
                      onSelected: (value) async {
                        if (value == 'edit') {
                          await showAdaptiveFormPanel<void>(
                            context,
                            builder: (context) =>
                                TemplateCreateDialog(template: template),
                          );
                        } else if (value == 'delete') {
                          final confirm = await ConfirmActionSheetWidget.show(
                            context,
                            title: l10n.commonDelete,
                            message: l10n.commonDeleteTemplateConfirm,
                            confirmLabel: l10n.commonDelete,
                            isDestructive: true,
                          );

                          if (confirm == true) {
                            await provider.deleteTemplate([template.id]);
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
