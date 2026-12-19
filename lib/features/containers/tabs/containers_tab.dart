import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/config/app_router.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/data/models/container_models.dart';
import 'package:onepanel_client/features/containers/containers_provider.dart';
import 'package:onepanel_client/features/containers/widgets/container_card.dart';
import 'package:onepanel_client/features/containers/widgets/containers_stats_card_widget.dart';
import 'package:onepanel_client/shared/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/operations/module_empty_state_widget.dart';

class ContainersTab extends StatefulWidget {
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
  State<ContainersTab> createState() => _ContainersTabState();
}

class _ContainersTabState extends State<ContainersTab> {
  String _orderBy = 'createdAt';
  bool _ascending = false;
  List<ContainerInfo>? _lastContainers;
  String? _lastOrderBy;
  bool? _lastAscending;
  List<ContainerInfo> _cachedSortedContainers = const [];

  List<ContainerInfo> _sortedContainers() {
    if (identical(_lastContainers, widget.containers) &&
        _lastOrderBy == _orderBy &&
        _lastAscending == _ascending) {
      return _cachedSortedContainers;
    }
    final sorted = List<ContainerInfo>.from(widget.containers);
    sorted.sort((a, b) {
      final int cmp;
      switch (_orderBy) {
        case 'name':
          cmp = a.name.toLowerCase().compareTo(b.name.toLowerCase());
        case 'state':
          cmp = a.state.toLowerCase().compareTo(b.state.toLowerCase());
        default:
          cmp = (a.createTime ?? '').compareTo(b.createTime ?? '');
      }
      return _ascending ? cmp : -cmp;
    });
    _lastContainers = widget.containers;
    _lastOrderBy = _orderBy;
    _lastAscending = _ascending;
    _cachedSortedContainers = sorted;
    return sorted;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);
    final bottomPad = shellListBottomPadding(context);
    final containers = _sortedContainers();
    final showEmpty = containers.isEmpty && !widget.isLoading;
    final headerCount = (widget.showStatsHeader ? 1 : 0) + 1;

    return RefreshIndicator(
      onRefresh: widget.onRefresh,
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
              scrollCacheExtent: const ScrollCacheExtent.pixels(600),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: spec.pagePadding + bottomPad,
              itemCount: itemCount,
              itemBuilder: (context, index) {
                final sortBarIndex = widget.showStatsHeader ? 1 : 0;
                if (widget.showStatsHeader && index == 0) {
                  final stats = widget.stats;
                  return Padding(
                    padding: const EdgeInsets.only(
                      bottom: AppDesignTokens.spacingLg,
                    ),
                    child: RepaintBoundary(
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
                    ),
                  );
                }

                if (index == sortBarIndex) {
                  return Padding(
                    padding: const EdgeInsets.only(
                      bottom: AppDesignTokens.spacingSm,
                    ),
                    child: Wrap(
                      spacing: AppDesignTokens.spacingSm,
                      runSpacing: AppDesignTokens.spacingXs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      alignment: WrapAlignment.end,
                      children: [
                        PopupMenuButton<String>(
                          tooltip: l10n.containerSortByLabel,
                          initialValue: _orderBy,
                          onSelected: (value) =>
                              setState(() => _orderBy = value),
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: 'createdAt',
                              child: Text(l10n.containerSortCreatedAt),
                            ),
                            PopupMenuItem(
                              value: 'name',
                              child: Text(l10n.containerSortName),
                            ),
                            PopupMenuItem(
                              value: 'state',
                              child: Text(l10n.containerSortState),
                            ),
                          ],
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: 48,
                              minWidth: 48,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppDesignTokens.spacingSm,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.sort_rounded, size: 18),
                                  const SizedBox(width: 4),
                                  Text(
                                    switch (_orderBy) {
                                      'name' => l10n.containerSortName,
                                      'state' => l10n.containerSortState,
                                      _ => l10n.containerSortCreatedAt,
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: _ascending ? 'ASC' : 'DESC',
                          onPressed: () =>
                              setState(() => _ascending = !_ascending),
                          icon: Icon(
                            _ascending
                                ? Icons.arrow_upward_rounded
                                : Icons.arrow_downward_rounded,
                            size: 18,
                          ),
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
                Widget buildCard(ContainerInfo containerInfo) =>
                    RepaintBoundary(
                      child: ContainerCard(
                      container: containerInfo,
                      onStart: () => widget.onStart(containerInfo.name),
                      onStop: () => widget.onStop(containerInfo.name),
                      onRestart: () => widget.onRestart(containerInfo.name),
                      onDelete: () => widget.onDelete(containerInfo.name),
                      onRename: () => widget.onRename(containerInfo.name),
                      onUpgrade: () => widget.onUpgrade(containerInfo),
                      onCommit: () => widget.onCommit(containerInfo),
                      onEdit: () => widget.onEdit(containerInfo),
                      onCleanLog: () => widget.onCleanLog(containerInfo.name),
                      onTerminal: () => widget.onTerminal(containerInfo),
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
                      ),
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
