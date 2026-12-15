import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/shared/widgets/app_skeleton.dart';
import 'package:onepanel_client/shared/widgets/operations/confirm_action_sheet_widget.dart';
import 'package:provider/provider.dart';

import 'package:onepanel_client/data/models/database_models.dart';

import 'databases_provider.dart';
import 'package:onepanel_client/core/services/databases/databases_service.dart';
import 'widgets/database_detail_actions_widget.dart';
import 'widgets/database_detail_management_widget.dart';
import 'widgets/database_detail_sections_widget.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';
import 'package:onepanel_client/shared/widgets/operations/module_error_state_widget.dart';
import 'package:onepanel_client/shared/widgets/operations/partial_error_toast_listener.dart';

class DatabaseDetailPage extends StatelessWidget {
  const DatabaseDetailPage({
    super.key,
    required this.item,
    this.service,
  });

  final DatabaseListItem item;
  final DatabasesService? service;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => DatabaseDetailProvider(
        item: item,
        service: service,
      )..load(),
      child: const _DatabaseDetailPageView(),
    );
  }
}

class _DatabaseDetailPageView extends StatelessWidget {
  const _DatabaseDetailPageView();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DatabaseDetailProvider>();
    final detail = provider.detail;
    final item = provider.item;

    final spec = AdaptiveLayoutSpec.of(context);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(item.name),
        actions: <Widget>[
          IconButton(
            onPressed: () => _deleteDatabase(context, provider),
            tooltip: context.l10n.commonDelete,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: provider.isLoading && detail == null
          ? AdaptiveWidthContainer(
              maxWidth: spec.contentMaxWidth,
              child: AppSkeletonList(
                itemCount: 3,
                linesPerCard: 3,
                padding: spec.pagePadding,
              ),
            )
          : provider.error != null && detail == null
              ? ModuleErrorStateWidget(
                  message: provider.error,
                  onRetry: () => provider.load(forceRefresh: true),
                )
              : PartialErrorToastListener(
                  errorMessage: provider.error,
                  hasCachedData: detail != null,
                  onRetry: () => provider.load(forceRefresh: true),
                  child: RefreshIndicator(
                  onRefresh: () => provider.load(forceRefresh: true),
                  child: AdaptiveWidthContainer(
                    maxWidth: spec.contentMaxWidth,
                    child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth >= 1080;
                      final content = switch (item.scope) {
                        DatabaseScope.mysql => _MysqlDetailSections(
                            item: item,
                            detail: detail,
                            grantedUsers: provider.grantedUsers,
                          ),
                        DatabaseScope.postgresql => _PostgresqlDetailSections(
                            item: item,
                            detail: detail,
                          ),
                        _ => DatabaseDetailSectionsWidget(
                            item: item,
                            detail: detail,
                          ),
                      };
                      final management =
                          DatabaseDetailManagementWidget(item: item);
                      const actions = DatabaseDetailActionsWidget();

                      if (!isWide) {
                        return ListView(
                          padding: AppDesignTokens.cardPadding,
                          children: [
                            content,
                            management,
                            actions,
                          ],
                        );
                      }

                      return SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: AppDesignTokens.cardPadding,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 11,
                              child: Column(
                                children: [
                                  content,
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 7,
                              child: Column(
                                children: [
                                  management,
                                  actions,
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                ),
                ),
    );
  }
}

class _MysqlDetailSections extends StatelessWidget {
  const _MysqlDetailSections({
    required this.item,
    required this.detail,
    this.grantedUsers = const <String>[],
  });

  final DatabaseListItem item;
  final DatabaseDetailData? detail;
  final List<String> grantedUsers;

  @override
  Widget build(BuildContext context) {
    final sections = DatabaseDetailSectionsWidget(
      item: item,
      detail: detail,
      grantedUsers: grantedUsers,
    );
    return Column(
      children: [
        _DatabaseHeaderCard(
          title: 'MySQL',
          item: item,
          accentIcon: Icons.storage_outlined,
        ),
        const SizedBox(height: 16),
        sections,
      ],
    );
  }
}

class _PostgresqlDetailSections extends StatelessWidget {
  const _PostgresqlDetailSections({
    required this.item,
    required this.detail,
  });

  final DatabaseListItem item;
  final DatabaseDetailData? detail;

  @override
  Widget build(BuildContext context) {
    final sections = DatabaseDetailSectionsWidget(
      item: item,
      detail: detail,
    );
    return Column(
      children: [
        _DatabaseHeaderCard(
          title: 'PostgreSQL',
          item: item,
          accentIcon: Icons.dataset_outlined,
        ),
        const SizedBox(height: 16),
        sections,
      ],
    );
  }
}

class _DatabaseHeaderCard extends StatelessWidget {
  const _DatabaseHeaderCard({
    required this.title,
    required this.item,
    required this.accentIcon,
  });

  final String title;
  final DatabaseListItem item;
  final IconData accentIcon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SectionCard(
      title: title,
      padding: AppDesignTokens.cardPadding,
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          _HeaderBadge(
            icon: accentIcon,
            label: item.lookupName,
          ),
          _HeaderBadge(
            icon: Icons.inventory_2_outlined,
            label: item.name,
          ),
          _HeaderBadge(
            icon: Icons.route_outlined,
            label: item.source,
          ),
          if (item.version?.isNotEmpty == true)
            _HeaderBadge(
              icon: Icons.new_releases_outlined,
              label: item.version!,
            ),
          if (item.status?.isNotEmpty == true)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                item.status!,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: scheme.onPrimaryContainer,
                    ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HeaderBadge extends StatelessWidget {
  const _HeaderBadge({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(maxWidth: 280),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: scheme.onSurfaceVariant),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _deleteDatabase(
  BuildContext context,
  DatabaseDetailProvider provider,
) async {
  final l10n = context.l10n;
  final dependencies = await provider.checkDelete();
  final message = dependencies.isEmpty
      ? l10n.databaseDeleteConfirmMessage(provider.item.name)
      : l10n.databaseDeleteDependenciesMessage(
          dependencies.length,
          dependencies.join('、'),
        );
  if (!context.mounted) {
    return;
  }
  final confirmed = await ConfirmActionSheetWidget.show(
    context,
    title: l10n.commonDelete,
    message: message,
    confirmLabel: l10n.commonDelete,
    confirmIcon: Icons.delete_outline_rounded,
    isDestructive: true,
  );
  if (!confirmed) {
    return;
  }
  final deleted = await provider.delete();
  if (!context.mounted) {
    return;
  }
  if (deleted) {
    Navigator.of(context).pop();
    return;
  }
  SnackBarUtils.showError(
    context,
    ErrorMessageUtils.userFacingMessage(provider.error ?? ''),
  );
}
