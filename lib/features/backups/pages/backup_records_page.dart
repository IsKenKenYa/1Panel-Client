import 'package:flutter/material.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/config/app_router.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/features/backups/models/backup_record_list_item.dart';
import 'package:onepanel_client/features/backups/models/backup_records_args.dart';
import 'package:onepanel_client/features/backups/models/backup_recover_args.dart';
import 'package:onepanel_client/features/backups/providers/backup_records_provider.dart';
import 'package:onepanel_client/features/backups/widgets/backup_record_card_widget.dart';
import 'package:onepanel_client/features/backups/widgets/backup_record_filter_sheet_widget.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/shared/shell/widgets/server_aware_page_scaffold.dart';
import 'package:onepanel_client/shared/i18n/backup_l10n_helper.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

class BackupRecordsPage extends StatefulWidget {
  const BackupRecordsPage({super.key, this.args});

  final BackupRecordsArgs? args;

  @override
  State<BackupRecordsPage> createState() => _BackupRecordsPageState();
}

class _BackupRecordsPageState extends State<BackupRecordsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !context.read<CurrentServerController>().hasServer) {
        return;
      }
      context.read<BackupRecordsProvider>().initialize(widget.args);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Consumer<BackupRecordsProvider>(
      builder: (context, provider, _) {
        return ServerAwarePageScaffold(
          title: l10n.operationsBackupRecordsTitle,
          onServerChanged: () =>
              context.read<BackupRecordsProvider>().initialize(
                    widget.args,
                    forceRefresh: true,
                  ),
          actions: <Widget>[
            IconButton(
              onPressed: provider.isMutating ? null : _runBackup,
              icon: const Icon(Icons.backup_outlined),
              tooltip: l10n.backupRecordsRunAction,
            ),
            IconButton(
              onPressed: _openFilter,
              icon: const Icon(Icons.filter_alt_outlined),
              tooltip: l10n.backupRecordsFilterAction,
            ),
            IconButton(
              onPressed: provider.isLoading
                  ? null
                  : () => provider.load(forceRefresh: true),
              icon: const Icon(Icons.refresh_outlined),
              tooltip: l10n.commonRefresh,
            ),
          ],
          body: AsyncStatePageBodyWidget(
            isLoading: provider.isLoading,
            isEmpty: provider.isEmpty,
            errorMessage: localizeBackupError(l10n, provider.errorMessage),
            onRetry: () => provider.load(forceRefresh: true),
            emptyTitle: l10n.backupRecordsEmptyTitle,
            emptyDescription: l10n.backupRecordsEmptyDescription,
            child: RefreshIndicator(
              onRefresh: () => provider.load(forceRefresh: true),
              child: AdaptiveWidthContainer(
                maxWidth: AdaptiveLayoutSpec.of(context).contentMaxWidth,
                child: ListView.separated(
                  padding: AppDesignTokens.scrollPagePadding(context),
                  itemCount: provider.items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final item = provider.items[index];
                  return BackupRecordCardWidget(
                    item: item,
                    onDownload: () => provider.download(item),
                    onDelete: () => _delete(item),
                    onEditDescription: () => _editDescription(item),
                    onRecover: () => Navigator.pushNamed(
                      context,
                      AppRoutes.backupRecover,
                      arguments: BackupRecoverArgs(
                        initialRecord: item.record,
                        type: provider.type,
                        name: provider.name,
                        detailName: provider.detailName,
                      ),
                    ),
                  );
                },
              ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _openFilter() async {
    final provider = context.read<BackupRecordsProvider>();
    final result = await showAppFormSheet<Map<String, String>>(
      context,
      title: context.l10n.backupRecordsFilterAction,
      builder: (_) => SingleChildScrollView(
        child: BackupRecordFilterSheetWidget(
          initialType: provider.type,
          initialName: provider.name,
          initialDetailName: provider.detailName,
        ),
      ),
    );
    if (!mounted || result == null) {
      return;
    }
    provider.updateFilters(
      type: result['type'],
      name: result['name'],
      detailName: result['detailName'],
    );
    await provider.load();
  }

  Future<void> _delete(BackupRecordListItem item) async {
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: context.l10n.commonDelete,
      message: context.l10n.backupRecordsDeleteConfirm(
        item.record.fileName ?? '',
      ),
      confirmLabel: context.l10n.commonDelete,
      confirmIcon: Icons.delete_outline,
      isDestructive: true,
    );
    if (!confirmed || !mounted) {
      return;
    }
    await context.read<BackupRecordsProvider>().delete(item);
  }

  Future<void> _runBackup() async {
    final provider = context.read<BackupRecordsProvider>();
    final name = provider.name.isEmpty ? provider.detailName : provider.name;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: context.l10n.backupRecordsRunAction,
      message: context.l10n.backupRecordsRunConfirmMessage(
        provider.type,
        name,
      ),
      confirmLabel: context.l10n.backupRecordsRunAction,
      confirmIcon: Icons.backup_outlined,
    );
    if (!confirmed || !mounted) {
      return;
    }
    await provider.runBackup();
  }

  Future<void> _editDescription(BackupRecordListItem item) async {
    final value = await showAppTextInputDialog(
      context,
      title: context.l10n.backupRecordsEditDescriptionTitle,
      labelText: context.l10n.backupRecordsDescriptionLabel,
      initialValue: item.record.description ?? '',
      allowEmpty: true,
      confirmLabel: context.l10n.commonSave,
    );
    if (!mounted || value == null) {
      return;
    }
    await context.read<BackupRecordsProvider>().updateDescription(item, value);
  }
}
