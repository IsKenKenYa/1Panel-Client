import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/format_utils.dart';
import 'package:onepanel_client/data/models/database_models.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';
import 'package:onepanel_client/shared/widgets/operations/module_error_state_widget.dart';
import 'package:onepanel_client/shared/widgets/operations/partial_error_toast_listener.dart';

import 'databases_provider.dart';
import 'package:onepanel_client/core/services/databases/databases_service.dart';
import 'widgets/database_tile_content.dart';

import '../../core/utils/snackbar_utils.dart';
class DatabaseRedisPage extends StatelessWidget {
  const DatabaseRedisPage({
    super.key,
    required this.item,
    this.service,
  });

  final DatabaseListItem item;
  final DatabasesService? service;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) =>
          DatabaseDetailProvider(item: item, service: service)..load(),
      child: const _DatabaseRedisPageView(),
    );
  }
}

class _DatabaseRedisPageView extends StatefulWidget {
  const _DatabaseRedisPageView();

  @override
  State<_DatabaseRedisPageView> createState() => _DatabaseRedisPageViewState();
}

class _DatabaseRedisPageViewState extends State<_DatabaseRedisPageView> {
  final _timeoutController = TextEditingController();
  final _maxClientsController = TextEditingController();
  final _appendOnlyController = TextEditingController();
  final _saveController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<DatabaseDetailProvider>().loadRedisCliStatus();
      }
    });
  }

  @override
  void dispose() {
    _timeoutController.dispose();
    _maxClientsController.dispose();
    _appendOnlyController.dispose();
    _saveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DatabaseDetailProvider>();
    final detail = provider.detail;
    final item = provider.item;

    if (provider.isLoading && detail == null) {
      return Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (provider.error != null && detail == null) {
      return Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        appBar: AppBar(title: Text(item.name)),
        body: ModuleErrorStateWidget(
          message: provider.error,
          onRetry: provider.load,
        ),
      );
    }

    final config = detail?.redisConfig ?? const <String, dynamic>{};
    final persistence = detail?.redisPersistence ?? const <String, dynamic>{};
    // Overwrite controllers on every build because the detail data comes from
    // the provider and may have been refreshed. This is acceptable here since
    // the user is viewing config (not actively editing) -- edits go through
    // dedicated submit actions that reload afterward.
    _timeoutController.text = config['timeout']?.toString() ?? '';
    _maxClientsController.text = config['maxclients']?.toString() ?? '';
    _appendOnlyController.text = persistence['appendonly']?.toString() ?? '';
    _saveController.text = persistence['save']?.toString() ?? '';

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(title: Text(item.name)),
      body: PartialErrorToastListener(
        errorMessage: provider.error,
        hasCachedData: detail != null,
        onRetry: provider.load,
        child: RefreshIndicator(
        onRefresh: provider.load,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 1080;
            final children = [
              _RedisOverviewCard(item: item, detail: detail),
              const SizedBox(height: AppDesignTokens.spacingMd),
              _RedisStatusCard(status: detail?.status),
              const SizedBox(height: AppDesignTokens.spacingMd),
              _RedisCliCard(
                available: provider.redisCliAvailable,
                isSubmitting: provider.isSubmitting,
                onInstall: () => _installRedisCli(provider),
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              _RedisConfigCard(
                timeoutController: _timeoutController,
                maxClientsController: _maxClientsController,
                isSubmitting: provider.isSubmitting,
                onSubmit: () => _submitRedisConfig(provider, item),
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              _RedisPersistenceCard(
                appendOnlyController: _appendOnlyController,
                saveController: _saveController,
                isSubmitting: provider.isSubmitting,
                onSubmit: () => _submitRedisPersistence(provider, item),
              ),
            ];

            if (!isWide) {
              return ListView(
                padding: AppDesignTokens.pagePadding,
                children: children,
              );
            }

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppDesignTokens.pagePadding,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 11,
                    child: Column(
                      children: [
                        children[0],
                        children[1],
                        children[2],
                        children[3],
                      ],
                    ),
                  ),
                  const SizedBox(width: AppDesignTokens.spacingMd),
                  Expanded(
                    flex: 9,
                    child: Column(
                      children: [
                        children[4],
                        children[5],
                        children[6],
                        children[7],
                        children[8],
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
    );
  }

  Future<void> _installRedisCli(DatabaseDetailProvider provider) async {
    final ok = await provider.installRedisCli();
    if (!mounted) {
      return;
    }
    _showSaveResult(ok);
  }

  Future<void> _submitRedisConfig(
    DatabaseDetailProvider provider,
    DatabaseListItem item,
  ) async {
    final ok = await provider.updateRedisConfig({
      'dbType': item.engine,
      'timeout': _timeoutController.text.trim(),
      'maxclients': _maxClientsController.text.trim(),
    });
    if (!mounted) {
      return;
    }
    _showSaveResult(ok);
  }

  Future<void> _submitRedisPersistence(
    DatabaseDetailProvider provider,
    DatabaseListItem item,
  ) async {
    // The API requires both 'type' and 'dbType' fields for Redis persistence
    // updates -- this is a server-side requirement, not a client convention.
    final ok = await provider.updateRedisPersistence({
      'type': item.engine,
      'dbType': item.engine,
      'appendonly': _appendOnlyController.text.trim(),
      'save': _saveController.text.trim(),
    });
    if (!mounted) {
      return;
    }
    _showSaveResult(ok);
  }

  void _showSaveResult(bool success) {
    final l10n = context.l10n;
    if (success) {
      SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
    } else {
      SnackBarUtils.showError(context, l10n.commonSaveFailed);
    }
  }
}

class _RedisOverviewCard extends StatelessWidget {
  const _RedisOverviewCard({
    required this.item,
    required this.detail,
  });

  final DatabaseListItem item;
  final DatabaseDetailData? detail;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Redis',
      padding: AppDesignTokens.cardPadding,
      child: Wrap(
        spacing: AppDesignTokens.spacingSm,
        runSpacing: AppDesignTokens.spacingSm,
        children: [
          _RedisMetricTile(
            label: context.l10n.commonName,
            value: item.name,
            icon: Icons.inventory_2_outlined,
          ),
          _RedisMetricTile(
            label: context.l10n.databaseEngineLabel,
            value: item.engine,
            icon: Icons.memory_outlined,
          ),
          _RedisMetricTile(
            label: 'Target',
            value: item.lookupName,
            icon: Icons.hub_outlined,
          ),
          _RedisMetricTile(
            label: context.l10n.databaseAddressLabel,
            value: item.address == null
                ? '-'
                : item.port == null
                    ? item.address!
                    : '${item.address}:${item.port}',
            icon: Icons.settings_ethernet_outlined,
          ),
          _RedisMetricTile(
            label: context.l10n.databaseContainerLabel,
            value: detail?.baseInfo?.containerName ?? '-',
            icon: Icons.widgets_outlined,
          ),
        ],
      ),
    );
  }
}

class _RedisStatusCard extends StatelessWidget {
  const _RedisStatusCard({required this.status});

  final Map<String, dynamic>? status;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: context.l10n.databaseStatusTitle,
      padding: AppDesignTokens.cardPadding,
      child: status == null || status!.isEmpty
          ? const Text('-')
          : Wrap(
              spacing: AppDesignTokens.spacingSm,
              runSpacing: AppDesignTokens.spacingSm,
              children: [
                _RedisMetricTile(
                  label: 'Port',
                  value: '${status!['tcp_port'] ?? '-'}',
                  icon: Icons.settings_ethernet_outlined,
                ),
                _RedisMetricTile(
                  label: 'Uptime',
                  value: '${status!['uptime_in_days'] ?? '-'} d',
                  icon: Icons.schedule_outlined,
                ),
                _RedisMetricTile(
                  label: 'Clients',
                  value: '${status!['connected_clients'] ?? '-'}',
                  icon: Icons.people_outline,
                ),
                _RedisMetricTile(
                  label: 'Ops/sec',
                  value: '${status!['instantaneous_ops_per_sec'] ?? '-'}',
                  icon: Icons.speed_outlined,
                ),
                _RedisMetricTile(
                  label: 'Used Memory',
                  value: formatBytesOrRaw(status!['used_memory']),
                  icon: Icons.memory_outlined,
                ),
                _RedisMetricTile(
                  label: 'Peak Memory',
                  value: formatBytesOrRaw(status!['used_memory_peak']),
                  icon: Icons.stacked_line_chart_outlined,
                ),
                _RedisMetricTile(
                  label: 'RSS',
                  value: formatBytesOrRaw(status!['used_memory_rss']),
                  icon: Icons.storage_outlined,
                ),
                _RedisMetricTile(
                  label: 'Fragmentation',
                  value: '${status!['mem_fragmentation_ratio'] ?? '-'}',
                  icon: Icons.pie_chart_outline,
                ),
                _RedisMetricTile(
                  label: 'Connections',
                  value: '${status!['total_connections_received'] ?? '-'}',
                  icon: Icons.compare_arrows_outlined,
                ),
                _RedisMetricTile(
                  label: 'Commands',
                  value: '${status!['total_commands_processed'] ?? '-'}',
                  icon: Icons.terminal_outlined,
                ),
              ],
            ),
    );
  }
}

class _RedisConfigCard extends StatelessWidget {
  const _RedisConfigCard({
    required this.timeoutController,
    required this.maxClientsController,
    required this.isSubmitting,
    required this.onSubmit,
  });

  final TextEditingController timeoutController;
  final TextEditingController maxClientsController;
  final bool isSubmitting;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: context.l10n.databaseRedisConfigTitle,
      padding: AppDesignTokens.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: timeoutController,
            decoration: InputDecoration(
              labelText: context.l10n.databaseRedisTimeoutLabel,
            ),
          ),
          const SizedBox(height: AppDesignTokens.spacingSm),
          TextField(
            controller: maxClientsController,
            decoration: InputDecoration(
              labelText: context.l10n.databaseRedisMaxClientsLabel,
            ),
          ),
          const SizedBox(height: AppDesignTokens.spacingMd),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: isSubmitting ? null : onSubmit,
              icon: const Icon(Icons.save_outlined),
              label: Text(context.l10n.commonSave),
            ),
          ),
        ],
      ),
    );
  }
}

class _RedisPersistenceCard extends StatelessWidget {
  const _RedisPersistenceCard({
    required this.appendOnlyController,
    required this.saveController,
    required this.isSubmitting,
    required this.onSubmit,
  });

  final TextEditingController appendOnlyController;
  final TextEditingController saveController;
  final bool isSubmitting;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: context.l10n.databaseRedisPersistenceTitle,
      padding: AppDesignTokens.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: appendOnlyController,
            decoration: InputDecoration(
              labelText: context.l10n.databaseRedisAppendOnlyLabel,
            ),
          ),
          const SizedBox(height: AppDesignTokens.spacingSm),
          TextField(
            controller: saveController,
            decoration: InputDecoration(
              labelText: context.l10n.databaseRedisSaveLabel,
            ),
          ),
          const SizedBox(height: AppDesignTokens.spacingMd),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: isSubmitting ? null : onSubmit,
              icon: const Icon(Icons.save_outlined),
              label: Text(context.l10n.commonSave),
            ),
          ),
        ],
      ),
    );
  }
}

class _RedisMetricTile extends StatelessWidget {
  const _RedisMetricTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(minWidth: 180, maxWidth: 260),
      padding: const EdgeInsets.all(AppDesignTokens.spacingMd),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusMd),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: DatabaseTileContent.metric(icon: icon, title: label, subtitle: value),
    );
  }
}

class _RedisCliCard extends StatelessWidget {
  const _RedisCliCard({
    required this.available,
    required this.isSubmitting,
    required this.onInstall,
  });

  final bool available;
  final bool isSubmitting;
  final VoidCallback onInstall;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SectionCard(
      title: l10n.databaseRedisCliTitle,
      padding: AppDesignTokens.cardPadding,
      child: Row(
        children: [
          Icon(
            available ? Icons.check_circle_outline : Icons.error_outline,
            color: available
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.error,
          ),
          const SizedBox(width: AppDesignTokens.spacingSm),
          Expanded(
            child: Text(
              available
                  ? l10n.databaseRedisCliInstalled
                  : l10n.databaseRedisCliMissing,
            ),
          ),
          if (!available)
            FilledButton.tonal(
              onPressed: isSubmitting ? null : onInstall,
              child: Text(l10n.databaseRedisCliInstall),
            ),
        ],
      ),
    );
  }
}
