import 'package:flutter/material.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/shared/widgets/app_skeleton.dart';
import 'package:onepanel_client/shared/widgets/status_label_widget.dart';
import 'package:onepanel_client/shared/widgets/module_search_field.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:onepanel_client/config/app_router.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/data/models/database_models.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/shared/shell/shell_navigation.dart';
import 'package:onepanel_client/shared/shell/widgets/server_aware_page_scaffold.dart';
import 'package:onepanel_client/shared/widgets/app_card.dart';
import 'package:onepanel_client/shared/widgets/operations/module_empty_state_widget.dart';
import 'package:onepanel_client/shared/widgets/operations/module_error_state_widget.dart';
import 'package:onepanel_client/shared/widgets/operations/partial_error_toast_listener.dart';

import 'databases_provider.dart';
import 'package:onepanel_client/core/services/databases/databases_service.dart';

import '../../core/utils/snackbar_utils.dart';
class DatabasesPage extends StatefulWidget {
  const DatabasesPage({super.key, this.service});

  /// 数据服务，缺省时每个页签自行创建；用例注入固定数据来源。
  final DatabasesService? service;

  @override
  State<DatabasesPage> createState() => _DatabasesPageState();
}

class _DatabasesPageState extends State<DatabasesPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  static const _scopes = <DatabaseScope>[
    DatabaseScope.mysql,
    DatabaseScope.postgresql,
    DatabaseScope.mongodb,
    DatabaseScope.redis,
    DatabaseScope.remote,
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _scopes.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final serverId = context.watch<CurrentServerController>().currentServerId;
    return ServerAwarePageScaffold(
      title: l10n.serverModuleDatabases,
      bottom: TabBar(
        controller: _tabController,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        indicatorPadding: const EdgeInsets.symmetric(
          horizontal: 3,
          vertical: 6,
        ),
        tabs: [
          Tab(text: l10n.databaseMysqlTab),
          Tab(text: l10n.databasePostgresqlTab),
          Tab(text: l10n.databaseMongodbTab),
          Tab(text: l10n.databaseRedisTab),
          Tab(text: l10n.databaseRemoteTab),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          for (final scope in _scopes)
            // Composite key forces tab content to rebuild when the active server
            // changes, ensuring stale data from the previous server is not shown.
            KeyedSubtree(
              key: ValueKey('${scope.value}:${serverId ?? 'none'}'),
              child: _DatabaseScopeTab(scope: scope, service: widget.service),
            ),
        ],
      ),
    );
  }
}

class _DatabaseScopeTab extends StatelessWidget {
  const _DatabaseScopeTab({required this.scope, this.service});

  final DatabaseScope scope;
  final DatabasesService? service;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) {
        final provider = DatabasesProvider(scope: scope, service: service);
        // MySQL and PostgreSQL require target selection before loading data;
        // Redis and remote load directly without target concept.
        if (scope == DatabaseScope.mysql ||
            scope == DatabaseScope.postgresql ||
            scope == DatabaseScope.mongodb) {
          provider.loadTargets().then((_) => provider.load());
        } else {
          provider.load();
        }
        return provider;
      },
      child: _DatabaseScopeTabView(scope: scope),
    );
  }
}

class _DatabaseScopeTabView extends StatelessWidget {
  const _DatabaseScopeTabView({required this.scope});

  final DatabaseScope scope;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DatabasesProvider>();
    final l10n = context.l10n;

    if (provider.state.isLoading && provider.state.items.isEmpty) {
      return AdaptiveWidthContainer(
        maxWidth: AdaptiveLayoutSpec.of(context).contentMaxWidth,
        child: const AppSkeletonList(itemCount: 4, linesPerCard: 3),
      );
    }

    if (provider.state.error != null && provider.state.items.isEmpty) {
      return ModuleErrorStateWidget(
        message: provider.state.error,
        onRetry: () => provider.refresh(forceRefresh: true),
      );
    }

    return PartialErrorToastListener(
      errorMessage: provider.state.error,
      hasCachedData: provider.state.items.isNotEmpty,
      onRetry: () => provider.refresh(forceRefresh: true),
      child: Column(
      children: [
        Padding(
          padding: AppDesignTokens.pagePadding,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWideToolbar = constraints.maxWidth >= 720;
              final showSourceFilter = scope == DatabaseScope.mysql ||
                  scope == DatabaseScope.postgresql;
              final filterControls = <Widget>[
                if (showSourceFilter)
                  Padding(
                    padding: EdgeInsets.only(
                      right: isWideToolbar ? AppDesignTokens.spacingSm : 0,
                      bottom: isWideToolbar ? 0 : AppDesignTokens.spacingSm,
                    ),
                    child: SegmentedButton<DatabaseSourceFilter>(
                      segments: [
                        ButtonSegment(
                          value: DatabaseSourceFilter.all,
                          label: Text(l10n.databaseSourceAll),
                        ),
                        ButtonSegment(
                          value: DatabaseSourceFilter.local,
                          label: Text(l10n.databaseSourceLocal),
                        ),
                        ButtonSegment(
                          value: DatabaseSourceFilter.remote,
                          label: Text(l10n.databaseRemoteTab),
                        ),
                      ],
                      selected: {provider.state.sourceFilter},
                      onSelectionChanged: (selection) {
                        if (selection.isEmpty) return;
                        provider.setSourceFilter(selection.first);
                      },
                    ),
                  ),
                if (showSourceFilter)
                  SizedBox(
                    width: isWideToolbar ? 300 : double.infinity,
                    child: DropdownButtonFormField<String>(
                      // Composite key forces dropdown rebuild when filter or target
                      // list changes; without it, Flutter may keep stale selection state.
                      key: ValueKey(
                        '${scope.value}:${provider.state.sourceFilter.name}:${provider.state.selectedTarget?.lookupName ?? 'none'}:${provider.state.visibleTargets.length}',
                      ),
                      initialValue: provider.state.selectedTarget?.lookupName,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: context.l10n.databaseTargetInstance,
                      ),
                      items: [
                        for (final target in provider.state.visibleTargets)
                          DropdownMenuItem<String>(
                            value: target.lookupName,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${target.lookupName} [${target.name}]',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  target.source,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                ),
                              ],
                            ),
                          ),
                      ],
                      selectedItemBuilder: (context) {
                        return [
                          for (final target in provider.state.visibleTargets)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '${target.lookupName} [${target.name}]',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ];
                      },
                      onChanged: provider.state.isLoadingTargets
                          ? null
                          : (value) {
                              DatabaseListItem? next;
                              for (final item
                                  in provider.state.visibleTargets) {
                                if (item.lookupName == value) {
                                  next = item;
                                  break;
                                }
                              }
                              provider.selectTarget(next);
                            },
                    ),
                  ),
              ];
              final searchField = ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: isWideToolbar ? 240 : 0,
                  maxWidth: isWideToolbar ? 360 : double.infinity,
                ),
                child: ModuleSearchField(
                  hintText: l10n.commonSearch,
                  onSubmitted: (value) => provider.load(query: value),
                ),
              );
              final actions = Wrap(
                spacing: AppDesignTokens.spacingSm,
                runSpacing: AppDesignTokens.spacingSm,
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => provider.refresh(forceRefresh: true),
                    icon: const Icon(Icons.refresh_outlined),
                    label: Text(l10n.commonRefresh),
                  ),
                  // Redis doesn't support creation through the form (it's managed
                  // as a single instance per server), so disable the button.
                  FilledButton.icon(
                    onPressed: scope == DatabaseScope.redis
                        ? null
                        : () async {
                            await openRouteRespectingShell(
                              context,
                              AppRoutes.databaseForm,
                              arguments: {'scope': scope.value},
                            );
                            // 新建数据库返回后重载列表，避免 fire-and-forget 导致数据陈旧。
                            provider.refresh();
                          },
                    icon: const Icon(Icons.add_outlined),
                    label: Text(l10n.commonCreate),
                  ),
                ],
              );

              if (!isWideToolbar) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: AppDesignTokens.spacingSm,
                      runSpacing: AppDesignTokens.spacingSm,
                      children: [
                        ...filterControls,
                        searchField,
                      ],
                    ),
                    const SizedBox(height: AppDesignTokens.spacingSm),
                    Row(
                      children: [
                        const Spacer(),
                        actions,
                      ],
                    ),
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: AppDesignTokens.spacingSm,
                      runSpacing: AppDesignTokens.spacingSm,
                      children: [
                        ...filterControls,
                        searchField,
                      ],
                    ),
                  ),
                  const SizedBox(width: AppDesignTokens.spacingSm),
                  actions,
                ],
              );
            },
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => provider.refresh(forceRefresh: true),
            child: provider.state.items.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: AppDesignTokens.spacingXl),
                      ModuleEmptyStateWidget(
                        title: l10n.commonEmpty,
                        description: provider.scope == DatabaseScope.remote
                            ? l10n.databaseRemoteEmptyDesc
                            : l10n.databaseEmptyDesc,
                        icon: Icons.storage_outlined,
                      ),
                    ],
                  )
                : AdaptiveWidthContainer(
                    maxWidth: AdaptiveLayoutSpec.of(context).contentMaxWidth,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final columns = switch (constraints.maxWidth) {
                          >= 1360 => 3,
                          >= 820 => 2,
                          _ => 1,
                        };
                        const gap = AppDesignTokens.spacingMd;
                        final rowCount =
                            (provider.state.items.length + columns - 1) ~/
                                columns;
                        return ListView.builder(
                          padding: AppDesignTokens.scrollPagePadding(context),
                          itemCount: rowCount,
                          itemBuilder: (context, rowIndex) {
                            final start = rowIndex * columns;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: gap),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (var col = 0; col < columns; col++) ...[
                                    if (col > 0) const SizedBox(width: gap),
                                    Expanded(
                                      child: start + col <
                                              provider.state.items.length
                                          ? _DatabaseGridCard(
                                              item: provider
                                                  .state.items[start + col],
                                              subtitle: _subtitle(
                                                provider
                                                    .state.items[start + col],
                                              ),
                                              detail: _detail(
                                                provider
                                                    .state.items[start + col],
                                                l10n,
                                              ),
                                              onRefresh: () =>
                                                  provider.refresh(),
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
                    ),
                  ),
          ),
        ),
      ],
      ),
    );
  }

  String _subtitle(DatabaseListItem item) {
    final parts = <String>[item.engine];
    if (item.lookupName != item.name) {
      parts.add(item.lookupName);
    }
    if (item.version?.isNotEmpty == true) {
      parts.add(item.version!);
    }
    if (item.status?.isNotEmpty == true) {
      parts.add(item.status!);
    }
    return parts.join(' · ');
  }

  String _detail(DatabaseListItem item, AppLocalizations l10n) {
    final parts = <String>[];
    if (item.instanceLabel?.isNotEmpty == true &&
        item.instanceLabel != item.lookupName &&
        item.instanceLabel != item.name) {
      parts.add(item.instanceLabel!);
    }
    if (item.address?.isNotEmpty == true) {
      parts.add(
          item.port != null ? '${item.address}:${item.port}' : item.address!);
    }
    if (item.username?.isNotEmpty == true) {
      parts.add(item.username!);
    }
    
    if (item.database?.isNotEmpty == true &&
        item.database != item.name &&
        item.database != item.lookupName) {
      parts.add('${l10n.databaseDbLabel}: ${item.database}');
    }

    // Postgresql or MySQL specific
    final charset = item.raw['charset'] as String?;
    if (charset != null && charset.isNotEmpty) {
      parts.add('${l10n.databaseCharsetLabel}: $charset');
    }

    final format = item.raw['format'] as String?;
    if (format != null && format.isNotEmpty) {
      parts.add('${l10n.databaseFormatLabel}: $format');
    }

    if (item.description?.isNotEmpty == true) {
      parts.add(item.description!);
    }
    return parts.isEmpty ? '-' : parts.join(' · ');
  }
}

class _DatabaseGridCard extends StatelessWidget {
  const _DatabaseGridCard({
    required this.item,
    required this.subtitle,
    required this.detail,
    required this.onRefresh,
  });

  final DatabaseListItem item;
  final String subtitle;
  final String detail;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final destination = item.scope == DatabaseScope.redis
        ? AppRoutes.databaseRedisConfig
        : AppRoutes.databaseDetail;

    return AppCard(
      title: item.name,
      leading: _DatabaseEngineBadge(item: item),
      subtitle: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          StatusLabelWidget(
            label: subtitle,
            color: scheme.onSurfaceVariant,
            backgroundColor: scheme.surfaceContainerHigh,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            radius: AppDesignTokens.radiusSm,
            textStyle: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          if (item.lookupName != item.name)
            StatusLabelWidget(
              label: item.lookupName,
              color: scheme.onSurfaceVariant,
              backgroundColor: scheme.surfaceContainerHigh,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              radius: AppDesignTokens.radiusSm,
              textStyle: Theme.of(context).textTheme.labelSmall,
            ),
          _StatusChip(item: item),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppDesignTokens.spacingSm),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusMd),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.45),
              ),
            ),
            child: Text(
              detail,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
          ),
          const SizedBox(height: AppDesignTokens.spacingMd),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                onPressed: () => Navigator.pushNamed(
                  context,
                  destination,
                  arguments: item,
                ),
                icon: const Icon(Icons.open_in_new),
                label: Text(l10n.commonMore),
              ),
              OutlinedButton.icon(
                onPressed: detail == '-'
                    ? null
                    : () async {
                        await Clipboard.setData(ClipboardData(text: detail));
                        if (!context.mounted) return;
                        SnackBarUtils.showSuccess(context, l10n.commonCopied);
                      },
                icon: const Icon(Icons.content_copy_outlined),
                label: Text(l10n.commonCopy),
              ),
              IconButton.filledTonal(
                tooltip: l10n.commonRefresh,
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh_outlined),
              ),
            ],
          ),
        ],
      ),
      onTap: () => Navigator.pushNamed(
        context,
        destination,
        arguments: item,
      ),
    );
  }
}

class _DatabaseEngineBadge extends StatelessWidget {
  const _DatabaseEngineBadge({required this.item});

  final DatabaseListItem item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    final (icon, accent) = switch (item.scope) {
      DatabaseScope.mysql => (Icons.storage_outlined, AppDesignTokens.accentBlue),
      DatabaseScope.postgresql => (
        Icons.dataset_outlined,
        AppDesignTokens.accentIndigo,
      ),
      DatabaseScope.mongodb => (
        Icons.account_tree_outlined,
        AppDesignTokens.success,
      ),
      DatabaseScope.redis => (Icons.memory_outlined, AppDesignTokens.danger),
      DatabaseScope.remote => (Icons.cloud_outlined, AppDesignTokens.accentCyan),
    };
    final foreground = Color.lerp(
      accent,
      scheme.onSurface,
      isDark ? 0.50 : 0.25,
    )!;
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusMd),
      ),
      child: Icon(icon, color: foreground),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.item});

  final DatabaseListItem item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final statusText = item.status?.trim().isNotEmpty == true
        ? item.status!
        : (item.source == 'remote' ? 'remote' : 'local');
    final isPositive = statusText.toLowerCase().contains('run') ||
        statusText.toLowerCase().contains('local');
    final bg =
        isPositive ? scheme.primaryContainer : scheme.surfaceContainerHighest;
    final fg = isPositive ? scheme.onPrimaryContainer : scheme.onSurfaceVariant;
    return StatusLabelWidget(
      label: statusText,
      color: fg,
      backgroundColor: bg,
      textStyle: Theme.of(context).textTheme.labelMedium,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      radius: 999,
    );
  }
}
