import 'dart:io';
import 'package:flutter/material.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:open_filex/open_filex.dart';
import 'package:provider/provider.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/platform/platform_capabilities.dart';
import 'package:onepanel_client/core/platform/services/ohos_platform_channel.dart';
import 'package:onepanel_client/core/platform/services/platform_file_service.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/core/utils/format_utils.dart';
import 'package:onepanel_client/core/services/transfer/transfer_task.dart';
import 'package:onepanel_client/core/services/transfer/transfer_manager.dart';
import 'package:onepanel_client/core/services/file_save_service.dart';
import 'package:onepanel_client/features/files/files_provider.dart';
import 'package:onepanel_client/features/files/providers/transfer_manager_provider.dart';
import 'package:onepanel_client/features/files/upload_history_page.dart';

part 'transfer_manager_page_download_tile_part.dart';
part 'transfer_manager_page_upload_tile_part.dart';

class TransferManagerPage extends StatefulWidget {
  const TransferManagerPage({super.key});

  @override
  State<TransferManagerPage> createState() => _TransferManagerPageState();
}

class _TransferManagerPageState extends State<TransferManagerPage> {
  late final TransferManagerProvider _provider = TransferManagerProvider()
    ..initialize();

  @override
  void dispose() {
    _provider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return ChangeNotifierProvider<TransferManagerProvider>.value(
      value: _provider,
      child: Consumer<TransferManagerProvider>(
        builder: (context, provider, _) {
          return Scaffold(
            backgroundColor: Theme.of(context).colorScheme.surface,
            appBar: AppBar(
              title: Text(l10n.transferManagerTitle),
              actions: [
                IconButton(
                  icon: const Icon(Icons.history),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => ChangeNotifierProvider.value(
                          value: context.read<FilesProvider>(),
                          child: const UploadHistoryPage(),
                        ),
                      ),
                    );
                  },
                  tooltip: l10n.filesUploadHistory,
                ),
                IconButton(
                  icon: const Icon(Icons.refresh_outlined),
                  onPressed: provider.isDownloadSupported
                      ? provider.loadTasks
                      : null,
                  tooltip: l10n.commonRefresh,
                ),
                IconButton(
                  icon: const Icon(Icons.delete_sweep_outlined),
                  onPressed: provider.isDownloadSupported
                      ? () => _showClearDialog(context, provider)
                      : null,
                  tooltip: l10n.transferClearCompleted,
                ),
              ],
            ),
            body: provider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : !provider.isDownloadSupported
                ? ModuleEmptyStateWidget(
                    title:
                        provider.unsupportedReason ==
                            'transferBackgroundDownloadUnsupported'
                        ? l10n.transferBackgroundDownloadUnsupported
                        : (provider.unsupportedReason ??
                              l10n.transferBackgroundDownloadUnsupported),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth >= 840;
                      if (isWide) {
                        return Row(
                          children: [
                            Expanded(
                              child: _buildDownloadsPane(
                                context,
                                l10n,
                                theme,
                                provider,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildUploadsPane(context, l10n, theme),
                            ),
                          ],
                        );
                      }

                      return Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                            child: SegmentedButton<TransferChannel>(
                              segments: [
                                ButtonSegment<TransferChannel>(
                                  value: TransferChannel.downloads,
                                  icon: const Icon(Icons.download),
                                  label: Text(l10n.transferDownloads),
                                ),
                                ButtonSegment<TransferChannel>(
                                  value: TransferChannel.uploads,
                                  icon: const Icon(Icons.upload),
                                  label: Text(l10n.transferUploads),
                                ),
                              ],
                              selected: {provider.channel},
                              onSelectionChanged: (value) {
                                provider.setChannel(value.first);
                              },
                            ),
                          ),
                          Expanded(
                            child: AnimatedSwitcher(
                              duration:
                                  MediaQuery.disableAnimationsOf(context)
                                  ? Duration.zero
                                  : AppDesignTokens.motionFast,
                              child:
                                  provider.channel == TransferChannel.downloads
                                  ? _buildDownloadsPane(
                                      context,
                                      l10n,
                                      theme,
                                      provider,
                                    )
                                  : _buildUploadsPane(context, l10n, theme),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          );
        },
      ),
    );
  }

  Widget _buildDownloadsPane(
    BuildContext context,
    AppLocalizations l10n,
    ThemeData theme,
    TransferManagerProvider provider,
  ) {
    final active = provider.getActiveDownloads();
    final completed = provider.getCompletedDownloads();

    if (active.isEmpty && completed.isEmpty) {
      return ModuleEmptyStateWidget(title: l10n.transferEmpty);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      children: [
        if (active.isNotEmpty) ...[
          SectionTitle(l10n.transferTabActive),
          for (final task in active)
            DownloadTaskTile(task: task, onRefresh: provider.loadTasks),
          const SizedBox(height: 16),
        ],
        if (completed.isNotEmpty) ...[
          SectionTitle(l10n.transferTabCompleted),
          for (final task in completed)
            DownloadTaskTile(task: task, onRefresh: provider.loadTasks),
        ],
      ],
    );
  }

  Widget _buildUploadsPane(
    BuildContext context,
    AppLocalizations l10n,
    ThemeData theme,
  ) {
    return Consumer<TransferManager>(
      builder: (context, manager, _) {
        final active = manager.activeTasks;
        final pending = manager.pendingTasks;

        if (active.isEmpty && pending.isEmpty) {
          return ModuleEmptyStateWidget(title: l10n.transferEmpty);
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          children: [
            if (active.isNotEmpty) ...[
              SectionTitle(l10n.transferTabActive),
              for (final task in active) UploadTaskTile(task: task),
              const SizedBox(height: 16),
            ],
            if (pending.isNotEmpty) ...[
              SectionTitle(l10n.transferTabPending),
              for (final task in pending) UploadTaskTile(task: task),
            ],
          ],
        );
      },
    );
  }

  Future<void> _showClearDialog(
    BuildContext context,
    TransferManagerProvider provider,
  ) async {
    final l10n = context.l10n;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.transferClearTitle,
      message: l10n.transferClearConfirm,
      isDestructive: true,
    );
    if (confirmed && context.mounted) {
      await provider.clearCompletedDownloads();
    }
  }
}
