import 'package:flutter/material.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/config/app_router.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/data/models/container_models.dart';
import 'package:onepanel_client/features/containers/containers_provider.dart';
import 'package:onepanel_client/features/containers/widgets/container_card.dart';
import 'package:onepanel_client/features/containers/widgets/containers_stats_card_widget.dart';
import 'package:onepanel_client/features/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/operations/module_empty_state_widget.dart';

class ContainersTab extends StatelessWidget {
  final List<ContainerInfo> containers;
  final ContainersOverviewStats stats;
  final bool isLoading;
  final bool showStatsHeader;
  final Future<void> Function() onRefresh;
  final Future<void> Function(String) onStart;
  final Future<void> Function(String) onStop;
  final Future<void> Function(String) onRestart;
  final void Function(String) onDelete;
  final void Function(String) onRename;
  final void Function(ContainerInfo) onUpgrade;
  final void Function(ContainerInfo) onCommit;
  final void Function(ContainerInfo) onEdit;
  final void Function(String) onCleanLog;
  final void Function(ContainerInfo) onTerminal;

  const ContainersTab({
    super.key,
    required this.containers,
    required this.stats,
    required this.isLoading,
    this.showStatsHeader = true,
    required this.onRefresh,
    required this.onStart,
    required this.onStop,
    required this.onRestart,
    required this.onDelete,
    required this.onRename,
    required this.onUpgrade,
    required this.onCommit,
    required this.onEdit,
    required this.onCleanLog,
    required this.onTerminal,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);
    final bottomPad = shellListBottomPadding(context);
    final showEmpty = containers.isEmpty && !isLoading;
    final headerCount = showStatsHeader ? 1 : 0;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: AdaptiveWidthContainer(
        maxWidth: spec.contentMaxWidth,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 820 ? 2 : 1;
            final rowCount =
                showEmpty ? 1 : (containers.length + columns - 1) ~/ columns;
            final itemCount = rowCount + headerCount;
            const gap = AppDesignTokens.spacingMd;

            return ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: spec.pagePadding + bottomPad,
              itemCount: itemCount,
              itemBuilder: (context, index) {
                if (showStatsHeader && index == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(
                      bottom: AppDesignTokens.spacingLg,
                    ),
                    child: ContainersStatsCard(
                      title: l10n.containerStatsTitle,
                      items: [
                        ContainersStatItem(
                          title: l10n.containerStatsTotal,
                          value: stats.total.toString(),
                          color: colorScheme.primary,
                          icon: Icons.inventory_2,
                        ),
                        ContainersStatItem(
                          title: l10n.containerStatsRunning,
                          value: stats.running.toString(),
                          color: colorScheme.tertiary,
                          icon: Icons.play_circle,
                        ),
                        ContainersStatItem(
                          title: l10n.containerStatsStopped,
                          value: stats.stopped.toString(),
                          color: colorScheme.secondary,
                          icon: Icons.stop_circle,
                        ),
                      ],
                    ),
                  );
                }

                if (showEmpty) {
                  return ModuleEmptyStateWidget(
                    icon: Icons.inventory_2_outlined,
                    title: l10n.containerEmptyTitle,
                    description: l10n.containerEmptyDesc,
                  );
                }

                final rowIndex = index - headerCount;
                final start = rowIndex * columns;
                Widget buildCard(ContainerInfo containerInfo) => ContainerCard(
                      container: containerInfo,
                      onStart: () => onStart(containerInfo.name),
                      onStop: () => onStop(containerInfo.name),
                      onRestart: () => onRestart(containerInfo.name),
                      onDelete: () => onDelete(containerInfo.name),
                      onRename: () => onRename(containerInfo.name),
                      onUpgrade: () => onUpgrade(containerInfo),
                      onCommit: () => onCommit(containerInfo),
                      onEdit: () => onEdit(containerInfo),
                      onCleanLog: () => onCleanLog(containerInfo.name),
                      onTerminal: () => onTerminal(containerInfo),
                      onTap: () {
                        Navigator.pushNamed(
                          context,
                          AppRoutes.containerDetail,
                          arguments: containerInfo,
                        );
                      },
                      onLogs: () {
                        Navigator.pushNamed(
                          context,
                          AppRoutes.containerDetail,
                          arguments: containerInfo,
                        );
                      },
                    );

                if (columns == 1) {
                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: index == itemCount - 1 ? 0 : gap,
                    ),
                    child: buildCard(containers[start]),
                  );
                }

                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index == itemCount - 1 ? 0 : gap,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var col = 0; col < columns; col++) ...[
                        if (col > 0) const SizedBox(width: gap),
                        Expanded(
                          child: start + col < containers.length
                              ? buildCard(containers[start + col])
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
