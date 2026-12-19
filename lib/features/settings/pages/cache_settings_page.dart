import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/services/app_preferences_service.dart';
import 'package:onepanel_client/core/services/app_settings_controller.dart';
import 'package:onepanel_client/core/services/app_update/app_update_cache_service.dart';
import 'package:onepanel_client/core/services/cache/file_preview_cache_manager.dart';
import 'package:onepanel_client/core/services/logger/log_export_service.dart';
import 'package:onepanel_client/core/services/logger/log_format.dart';
import 'package:onepanel_client/core/services/storage/storage_transparency_service.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/features/settings/widgets/settings_save_action.dart';
import 'package:onepanel_client/features/settings/widgets/system_settings_tiles.dart';
import 'package:onepanel_client/shared/widgets/label_value_row.dart';
import 'package:onepanel_client/shared/widgets/operations/confirm_action_sheet_widget.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';
import 'package:onepanel_client/shared/widgets/settings_scaffold.dart';
import 'package:provider/provider.dart';

class CacheSettingsPage extends StatefulWidget {
  const CacheSettingsPage({super.key});

  @override
  State<CacheSettingsPage> createState() => _CacheSettingsPageState();
}

class _CacheSettingsPageState extends State<CacheSettingsPage> {
  bool _busy = false;
  final AppUpdateCacheService _updateCache = AppUpdateCacheService();
  final StorageTransparencyService _transparency =
      StorageTransparencyService.instance;
  int? _updateCacheSize;
  bool _clearingUpdateCache = false;
  StorageTransparencySummary? _summary;
  String? _summaryError;
  bool _loadingSummary = false;

  @override
  void initState() {
    super.initState();
    _refreshUpdateCacheSize();
    _refreshTransparencySummary();
  }

  Future<void> _refreshUpdateCacheSize() async {
    final size = await _updateCache.totalSize();
    if (!mounted) return;
    setState(() => _updateCacheSize = size);
  }

  Future<void> _refreshTransparencySummary() async {
    if (_loadingSummary) return;
    setState(() {
      _loadingSummary = true;
      _summaryError = null;
    });
    try {
      final summary = await _transparency.snapshot();
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _summaryError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _summaryError = ErrorMessageUtils.userFacingMessage(e));
    } finally {
      if (mounted) setState(() => _loadingSummary = false);
    }
  }

  Future<void> _apply(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await saveAppPreference(context, action);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clearCache() async {
    final l10n = context.l10n;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.settingsCacheClearConfirm,
      message: l10n.settingsCacheClearConfirmMessage,
      confirmLabel: l10n.settingsCacheClear,
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;
    await _apply(() async {
      await FilePreviewCacheManager().clearAllCache();
      await _refreshTransparencySummary();
      if (mounted) {
        SnackBarUtils.showSuccess(context, l10n.settingsCacheCleared);
      }
    });
  }

  Future<void> _clearMemoryQueryCache() async {
    final l10n = context.l10n;
    _transparency.clearMemoryQueryCache();
    await _refreshTransparencySummary();
    if (!mounted) return;
    SnackBarUtils.showSuccess(context, l10n.storageMemoryQueryCacheCleared);
  }

  Future<void> _clearDiagnosticLogs() async {
    final l10n = context.l10n;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.systemSettingsAppLogsClearTitle,
      message: l10n.systemSettingsAppLogsClearConfirm,
      confirmLabel: l10n.commonConfirm,
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await _transparency.clearDiagnosticLogs();
      await _refreshTransparencySummary();
      if (mounted) {
        SnackBarUtils.showSuccess(context, l10n.storageDiagnosticLogsCleared);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportSanitizedBundle() async {
    final l10n = context.l10n;
    final result = await LogExportService().exportSanitizedDiagnosticBundle(
      format: LogFormat.aiAgent,
    );
    if (!mounted || result.wasCancelled) return;
    if (!result.success) {
      SnackBarUtils.showError(
        context,
        ErrorMessageUtils.truncateForToast(
          result.errorMessage ?? l10n.commonSaveFailed,
        ),
      );
      return;
    }
    final displayName = result.displayName ?? result.filePath;
    if (result.privateFallbackUsed) {
      SnackBarUtils.showWarning(context, l10n.fileSavePrivateFallback);
    } else {
      SnackBarUtils.showSuccess(
        context,
        displayName == null || displayName.isEmpty
            ? l10n.fileSaveSuccessDownloads
            : l10n.fileSaveSuccessPicker(displayName),
      );
    }
  }

  Future<void> _clearTempCache() async {
    final l10n = context.l10n;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.storageClearTempCache,
      message: l10n.storagePartitionTempAndExportCacheNote,
      confirmLabel: l10n.storageClearTempCache,
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await _transparency.clearTempCache();
      await _refreshUpdateCacheSize();
      await _refreshTransparencySummary();
      if (mounted) {
        SnackBarUtils.showSuccess(context, l10n.storageTempCacheCleared);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clearUpdateCache() async {
    final l10n = context.l10n;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.settingsUpdateCacheClear,
      message: l10n.settingsUpdateCacheDesc,
      confirmLabel: l10n.settingsUpdateCacheClear,
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;
    setState(() => _clearingUpdateCache = true);
    try {
      await _updateCache.clear();
      await _refreshUpdateCacheSize();
      await _refreshTransparencySummary();
      if (mounted) {
        SnackBarUtils.showSuccess(context, l10n.settingsUpdateCacheCleared);
      }
    } finally {
      if (mounted) setState(() => _clearingUpdateCache = false);
    }
  }

  String _formatSize(int bytes) {
    if (bytes >= 1000000) {
      return '${(bytes / 1000000).toStringAsFixed(1)} MB';
    }
    if (bytes >= 1000) {
      return '${(bytes / 1000).toStringAsFixed(1)} KB';
    }
    return '$bytes B';
  }

  String _formatPercent(Object? raw) {
    final value = (raw as num?)?.toDouble() ?? 0.0;
    return '${(value * 100).toStringAsFixed(1)}%';
  }

  Widget _buildTransparencySection(BuildContext context) {
    final l10n = context.l10n;
    final summary = _summary;
    if (summary == null) {
      return SectionCard(
        title: l10n.storagePartitionsTitle,
        padding: AppDesignTokens.pagePadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_summaryError != null) ...[
              Text(
                _summaryError!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
              ),
              const SizedBox(height: AppDesignTokens.spacingSm),
              OutlinedButton.icon(
                onPressed: _refreshTransparencySummary,
                icon: const Icon(Icons.refresh),
                label: Text(l10n.commonRetry),
              ),
            ] else
              Text(
                l10n.commonLoading,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
          ],
        ),
      );
    }

    final vault = summary.partitionById('credentialVault');
    final query = summary.partitionById('memoryQueryCache');
    final logs = summary.partitionById('diagnosticLogs');
    final temp = summary.partitionById('tempAndExportCache');
    final prefs = summary.partitionById('localPreferencesAndDirectory');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (vault != null) ...[
          SectionCard(
            title: l10n.storagePartitionCredentialVault,
            description: l10n.storagePartitionCredentialVaultNote,
            padding: AppDesignTokens.pagePadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LabelValueRow(
                  label: l10n.storageMetricPath,
                  value: vault.path,
                ),
                LabelValueRow(
                  label: l10n.storageMetricServers,
                  value: '${vault.details['configuredServerCount'] ?? 0}',
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDesignTokens.spacingMd),
        ],
        if (query != null) ...[
          SectionCard(
            title: l10n.storagePartitionMemoryQueryCache,
            description: l10n.storagePartitionMemoryQueryCacheNote,
            padding: AppDesignTokens.pagePadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LabelValueRow(
                  label: l10n.storageMetricHitRate,
                  value: _formatPercent(query.details['hitRate']),
                ),
                LabelValueRow(
                  label: l10n.storageMetricEntries,
                  value:
                      '${query.details['entries'] ?? 0} / ${query.details['maxEntries'] ?? 0}',
                ),
                LabelValueRow(
                  label: l10n.storageMetricCoalesced,
                  value: '${query.details['coalesced'] ?? 0}',
                ),
                LabelValueRow(
                  label: l10n.storageMetricEvictions,
                  value: '${query.details['evictions'] ?? 0}',
                ),
                const SizedBox(height: AppDesignTokens.spacingMd),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _clearMemoryQueryCache,
                  icon: const Icon(Icons.cleaning_services_outlined),
                  label: Text(l10n.storageClearMemoryQueryCache),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDesignTokens.spacingMd),
        ],
        if (logs != null) ...[
          SectionCard(
            title: l10n.storagePartitionDiagnosticLogs,
            description: l10n.storagePartitionDiagnosticLogsNote,
            padding: AppDesignTokens.pagePadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LabelValueRow(
                  label: l10n.storageMetricPath,
                  value: logs.path,
                ),
                LabelValueRow(
                  label: l10n.storageMetricFileCount,
                  value: '${logs.fileCount}',
                ),
                LabelValueRow(
                  label: l10n.storageMetricTotalSize,
                  value: _formatSize(logs.totalBytes),
                ),
                LabelValueRow(
                  label: l10n.storageMetricRetention,
                  value: l10n.storageMetricRetentionValue(
                    (logs.details['retentionDays'] as num?)?.toInt() ?? 30,
                    (logs.details['maxFiles'] as num?)?.toInt() ?? 5,
                  ),
                ),
                const SizedBox(height: AppDesignTokens.spacingMd),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _exportSanitizedBundle,
                  icon: const Icon(Icons.download_outlined),
                  label: Text(l10n.storageExportSanitizedBundle),
                ),
                const SizedBox(height: AppDesignTokens.spacingSm),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _clearDiagnosticLogs,
                  icon: const Icon(Icons.delete_outline),
                  label: Text(l10n.storageClearDiagnosticLogs),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDesignTokens.spacingMd),
        ],
        if (temp != null) ...[
          SectionCard(
            title: l10n.storagePartitionTempAndExportCache,
            description: l10n.storagePartitionTempAndExportCacheNote,
            padding: AppDesignTokens.pagePadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LabelValueRow(
                  label: l10n.storageMetricPath,
                  value: temp.path,
                ),
                LabelValueRow(
                  label: l10n.storageMetricFileCount,
                  value: '${temp.fileCount}',
                ),
                LabelValueRow(
                  label: l10n.storageMetricTotalSize,
                  value: _formatSize(temp.totalBytes),
                ),
                const SizedBox(height: AppDesignTokens.spacingMd),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _clearTempCache,
                  icon: const Icon(Icons.delete_outline),
                  label: Text(l10n.storageClearTempCache),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDesignTokens.spacingMd),
        ],
        if (prefs != null)
          SectionCard(
            title: l10n.storagePartitionLocalPrefs,
            description: l10n.storagePartitionLocalPrefsNote,
            padding: AppDesignTokens.pagePadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LabelValueRow(
                  label: l10n.storageMetricPath,
                  value: prefs.path,
                ),
                LabelValueRow(
                  label: l10n.storageMetricPrefKeys,
                  value: '${prefs.details['preferenceKeyCount'] ?? 0}',
                ),
                LabelValueRow(
                  label: l10n.storageMetricServers,
                  value: '${prefs.details['serverDirectoryCount'] ?? 0}',
                ),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settings = context.watch<AppSettingsController>();
    final strategy = kIsWeb ? CacheStrategy.memoryOnly : settings.cacheStrategy;
    final sizes = {50, 100, 200, 500, settings.cacheMaxSizeMB}.toList()..sort();
    final stats = FilePreviewCacheManager().getMemoryCacheStats();
    return SettingsScaffold(
      title: l10n.settingsCacheTitle,
      body: RefreshIndicator(
        onRefresh: () async {
          await _refreshUpdateCacheSize();
          await _refreshTransparencySummary();
        },
        child: ListView(
          padding: AppDesignTokens.scrollPagePadding(context),
          children: [
            _buildTransparencySection(context),
            const SizedBox(height: AppDesignTokens.spacingLg),
            SectionCard(
              title: l10n.settingsPreviewCache,
              padding: AppDesignTokens.pagePadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!kIsWeb)
                    InputDecorator(
                      decoration: InputDecoration(
                        labelText: l10n.settingsCacheStrategy,
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<CacheStrategy>(
                          isExpanded: true,
                          value: strategy,
                          items: [
                            for (final value in CacheStrategy.values)
                              DropdownMenuItem(
                                value: value,
                                child: Text(switch (value) {
                                  CacheStrategy.hybrid =>
                                    l10n.settingsCacheStrategyHybrid,
                                  CacheStrategy.memoryOnly =>
                                    l10n.settingsCacheStrategyMemoryOnly,
                                  CacheStrategy.diskOnly =>
                                    l10n.settingsCacheStrategyDiskOnly,
                                }),
                              ),
                          ],
                          onChanged: _busy
                              ? null
                              : (value) {
                                  if (value != null) {
                                    _apply(
                                      () => settings.updateCacheStrategy(value),
                                    );
                                  }
                                },
                        ),
                      ),
                    ),
                  if (strategy != CacheStrategy.diskOnly) ...[
                    if (!kIsWeb)
                      const SizedBox(height: AppDesignTokens.spacingMd),
                    InputDecorator(
                      decoration: InputDecoration(
                        labelText: l10n.settingsCacheMaxSize,
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: settings.cacheMaxSizeMB,
                          isExpanded: true,
                          items: [
                            for (final size in sizes)
                              DropdownMenuItem(
                                value: size,
                                child: Text('$size MB'),
                              ),
                          ],
                          onChanged: _busy
                              ? null
                              : (value) {
                                  if (value != null) {
                                    _apply(
                                      () =>
                                          settings.updateCacheMaxSizeMB(value),
                                    );
                                  }
                                },
                        ),
                      ),
                    ),
                    const SizedBox(height: AppDesignTokens.spacingMd),
                    LabelValueRow(
                      label: l10n.settingsCacheStatus,
                      value:
                          '${stats['currentSizeMB']} MB / ${settings.cacheMaxSizeMB} MB',
                    ),
                    LabelValueRow(
                      label: l10n.settingsCacheItemCount,
                      value: '${stats['itemCount']}',
                    ),
                    LabelValueRow(
                      label: l10n.settingsCacheExpiration,
                      value:
                          '${stats['expirationMinutes']} ${l10n.settingsCacheExpirationUnit}',
                    ),
                  ],
                  const SizedBox(height: AppDesignTokens.spacingMd),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _clearCache,
                    icon: const Icon(Icons.delete_outline),
                    label: Text(l10n.settingsCacheClear),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDesignTokens.spacingLg),
            SectionCard(
              title: l10n.settingsUpdateCacheTitle,
              description: l10n.settingsUpdateCacheDesc,
              padding: AppDesignTokens.pagePadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _updateCacheSize == null || _updateCacheSize == 0
                        ? l10n.settingsUpdateCacheEmpty
                        : l10n.settingsUpdateCacheSize(
                            _formatSize(_updateCacheSize!),
                          ),
                  ),
                  const SizedBox(height: AppDesignTokens.spacingMd),
                  OutlinedButton.icon(
                    onPressed:
                        _clearingUpdateCache ? null : _clearUpdateCache,
                    icon: const Icon(Icons.delete_outline),
                    label: Text(l10n.settingsUpdateCacheClear),
                  ),
                ],
              ),
            ),
            if (!kIsWeb) ...[
              const SizedBox(height: AppDesignTokens.spacingLg),
              const FileExportSettingsSection(),
            ],
          ],
        ),
      ),
    );
  }
}
