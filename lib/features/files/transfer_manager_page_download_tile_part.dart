part of 'transfer_manager_page.dart';

class _DownloadTaskTile extends StatelessWidget {
  final DownloadTask task;
  final VoidCallback onRefresh;

  const _DownloadTaskTile({required this.task, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final displayStatus = _getDisplayStatus(task);

    return Card.filled(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusLg),
      ),
      child: Padding(
        padding: AppDesignTokens.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.download,
                  color: _getStatusColor(displayStatus, theme),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.filename ?? l10n.systemSettingsUnknown,
                        style: theme.textTheme.titleMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        task.savedDir.split('/').last,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusLabelWidget(
                  label: _getStatusText(displayStatus, l10n),
                  color: _getStatusColor(displayStatus, theme),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: (task.progress / 100).clamp(0, 1),
                minHeight: 8,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation(
                  _getStatusColor(displayStatus, theme),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text('${task.progress}%', style: theme.textTheme.bodySmall),
                const Spacer(),
                Text(
                  _getStatusText(displayStatus, l10n),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: _getStatusColor(displayStatus, theme),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: _buildActionButtons(context, displayStatus),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildActionButtons(
    BuildContext context,
    DownloadTaskStatus displayStatus,
  ) {
    final provider = context.read<TransferManagerProvider>();
    final l10n = context.l10n;
    final buttons = <Widget>[];

    switch (displayStatus) {
      case DownloadTaskStatus.running:
        buttons.addAll([
          OutlinedButton.icon(
            icon: const Icon(Icons.pause),
            label: Text(l10n.transferPause),
            onPressed: () async {
              await provider.pauseTask(task.taskId);
              onRefresh();
            },
          ),
          const SizedBox(width: 8),
          TextButton.icon(
            icon: const Icon(Icons.close),
            label: Text(l10n.transferCancel),
            onPressed: () async {
              await provider.cancelTask(task.taskId);
              onRefresh();
            },
          ),
        ]);
        break;
      case DownloadTaskStatus.paused:
        buttons.addAll([
          FilledButton.icon(
            icon: const Icon(Icons.play_arrow_outlined),
            label: Text(l10n.transferResume),
            onPressed: () async {
              await provider.resumeTask(task.taskId);
              onRefresh();
            },
          ),
          const SizedBox(width: 8),
          TextButton.icon(
            icon: const Icon(Icons.close),
            label: Text(l10n.transferCancel),
            onPressed: () async {
              await provider.cancelTask(task.taskId);
              onRefresh();
            },
          ),
        ]);
        break;
      case DownloadTaskStatus.failed:
        buttons.addAll([
          FilledButton.icon(
            icon: const Icon(Icons.refresh_outlined),
            label: Text(l10n.commonRetry),
            onPressed: () async {
              final result = await provider.retryTaskWithNewAuth(task);
              if (!context.mounted) {
                return;
              }
              switch (result) {
                case RetryDownloadTaskWithNewAuthResult.recreated:
                  onRefresh();
                  break;
                case RetryDownloadTaskWithNewAuthResult.fileAlreadyDownloaded:
                  SnackBarUtils.showInfo(
                    context,
                    l10n.transferFileAlreadyDownloaded,
                  );
                  onRefresh();
                  break;
                case RetryDownloadTaskWithNewAuthResult.failed:
                  break;
              }
            },
          ),
          const SizedBox(width: 8),
          TextButton.icon(
            icon: const Icon(Icons.delete),
            label: Text(l10n.commonDelete),
            onPressed: () async {
              final confirmed = await ConfirmActionSheetWidget.show(
                context,
                title: l10n.deleteConfirmTitle,
                message: l10n.deleteCannotUndoMessage,
                confirmLabel: l10n.commonDelete,
                isDestructive: true,
              );
              if (!confirmed) {
                return;
              }
              await provider.deleteTask(task.taskId);
              onRefresh();
            },
          ),
        ]);
        break;
      case DownloadTaskStatus.complete:
        buttons.addAll([
          FilledButton.icon(
            icon: const Icon(Icons.open_in_new),
            label: Text(l10n.transferOpenFile),
            onPressed: () => _openDownloadedFile(context),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.more_horiz),
            label: Text(l10n.commonMore),
            onPressed: () => _showMoreActions(context),
          ),
        ]);
        break;
      case DownloadTaskStatus.canceled:
      case DownloadTaskStatus.undefined:
        buttons.add(
          TextButton.icon(
            icon: const Icon(Icons.delete),
            label: Text(l10n.commonDelete),
            onPressed: () async {
              final confirmed = await ConfirmActionSheetWidget.show(
                context,
                title: l10n.deleteConfirmTitle,
                message: l10n.deleteCannotUndoMessage,
                confirmLabel: l10n.commonDelete,
                isDestructive: true,
              );
              if (!confirmed) {
                return;
              }
              await provider.deleteTask(task.taskId);
              onRefresh();
            },
          ),
        );
        break;
      case DownloadTaskStatus.enqueued:
        buttons.add(
          TextButton.icon(
            icon: const Icon(Icons.close),
            label: Text(l10n.transferCancel),
            onPressed: () async {
              await provider.cancelTask(task.taskId);
              onRefresh();
            },
          ),
        );
        break;
    }

    return buttons;
  }

  // flutter_downloader marks tasks "failed" with progress=100 when the download
  // completed but post-processing (checksum, file move) failed. The file is
  // usable, so we display it as complete to avoid confusing the user.
  DownloadTaskStatus _getDisplayStatus(DownloadTask task) {
    if (!PlatformCapabilities.current().isOhos &&
        task.status == DownloadTaskStatus.failed &&
        task.progress == 100) {
      return DownloadTaskStatus.complete;
    }
    return task.status;
  }

  String _resolveFileName() {
    final fromTask = task.filename;
    if (fromTask != null && fromTask.trim().isNotEmpty) {
      return fromTask.trim();
    }

    final uri = Uri.tryParse(task.url);
    final rawPath = uri?.queryParameters['path'];
    if (rawPath == null || rawPath.isEmpty) {
      return '';
    }

    final decoded = Uri.decodeComponent(rawPath);
    final lastSlash = decoded.lastIndexOf('/');
    if (lastSlash < 0) {
      return decoded;
    }
    return decoded.substring(lastSlash + 1);
  }

  Future<String?> _downloadedFilePath(BuildContext context) {
    if (PlatformCapabilities.current().isOhos) {
      return context.read<TransferManagerProvider>().savedDownloadLocation(
        task.taskId,
      );
    }
    final fileName = _resolveFileName();
    return Future.value(
      fileName.isEmpty ? task.savedDir : '${task.savedDir}/$fileName',
    );
  }

  Future<void> _openDownloadedFile(BuildContext context) async {
    final l10n = context.l10n;
    final capabilities = PlatformCapabilities.current();
    final filePath = await _downloadedFilePath(context);
    if (!context.mounted) {
      return;
    }
    if (filePath == null) {
      SnackBarUtils.showError(context, l10n.transferFileNotFound);
      return;
    }
    if (capabilities.isOhos) {
      final uri = Uri.parse(filePath);
      final opened = await PlatformFileService().openSaveOutcome(
        SaveOutcome(
          uri: filePath,
          displayName: _resolveFileName(),
          kind: uri.hasScheme
              ? SaveLocationKind.pickerUri
              : SaveLocationKind.other,
        ),
      );
      if (!opened && context.mounted) {
        SnackBarUtils.showError(context, l10n.transferOpenFileError);
      }
      return;
    }
    final file = File(filePath);
    if (!await file.exists()) {
      if (context.mounted) {
        SnackBarUtils.showError(
          context,
          l10n.transferFileNotFound,
          action: SnackBarAction(
            label: l10n.transferCopyPath,
            onPressed: () => _copyToClipboard(context, filePath),
          ),
        );
      }
      return;
    }

    try {
      if (capabilities.supportsOpenDownloadedFile &&
          (Platform.isAndroid || Platform.isIOS)) {
        if (task.status == DownloadTaskStatus.complete) {
          final ok = await FlutterDownloader.open(taskId: task.taskId);
          if (ok == true) {
            return;
          }
        }

        final result = await OpenFilex.open(filePath);
        if (result.type != ResultType.done && context.mounted) {
          SnackBarUtils.showError(
            context,
            l10n.transferOpenFileError,
            action: SnackBarAction(
              label: l10n.transferCopyPath,
              onPressed: () => _copyToClipboard(context, filePath),
            ),
          );
        }
        return;
      }

      if (!capabilities.supportsOpenDownloadedFile) {
        if (context.mounted) {
          SnackBarUtils.showError(
            context,
            l10n.transferOpenDownloadedFileUnsupported,
            action: SnackBarAction(
              label: l10n.transferCopyPath,
              onPressed: () => _copyToClipboard(context, filePath),
            ),
          );
        }
        return;
      }

      await FileSaveService().openFileLocation(filePath);
      if (context.mounted) {
        SnackBarUtils.showSuccess(context, l10n.transferFileLocationOpened);
      }
    } catch (_) {
      if (context.mounted) {
        SnackBarUtils.showError(
          context,
          l10n.transferOpenFileError,
          action: SnackBarAction(
            label: l10n.transferCopyPath,
            onPressed: () => _copyToClipboard(context, filePath),
          ),
        );
      }
    }
  }

  Future<void> _showMoreActions(BuildContext context) async {
    final l10n = context.l10n;
    final provider = context.read<TransferManagerProvider>();
    final filePath = await _downloadedFilePath(context);
    if (!context.mounted) {
      return;
    }
    final dirPath = task.savedDir;
    await showAppFormSheet<void>(
      context,
      title: task.filename ?? l10n.systemSettingsUnknown,
      builder: (sheetContext) => ListTileTheme(
        data: const ListTileThemeData(
          minTileHeight: kMinInteractiveDimension,
          visualDensity: VisualDensity.standard,
        ),
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              leading: const Icon(Icons.open_in_new),
              title: Text(l10n.transferOpenFile),
              onTap: () async {
                Navigator.pop(sheetContext);
                await _openDownloadedFile(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.folder_open),
              title: Text(l10n.transferOpenDownloadsFolder),
              onTap: () async {
                Navigator.pop(sheetContext);
                final ok = await FileSaveService().openDownloadsDirectory();
                if (!context.mounted) {
                  return;
                }
                if (!ok) {
                  SnackBarUtils.showError(
                    context,
                    l10n.transferOpenFileError,
                    action: SnackBarAction(
                      label: l10n.transferCopyDirectoryPath,
                      onPressed: () => _copyToClipboard(context, dirPath),
                    ),
                  );
                  return;
                }
              },
            ),
            if (filePath != null)
              ListTile(
                leading: const Icon(Icons.copy),
                title: Text(l10n.transferCopyPath),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _copyToClipboard(context, filePath);
                },
              ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: Text(l10n.commonDelete),
              textColor: Theme.of(context).colorScheme.error,
              iconColor: Theme.of(context).colorScheme.error,
              onTap: () async {
                Navigator.pop(sheetContext);
                await provider.deleteTask(task.taskId);
                onRefresh();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _copyToClipboard(BuildContext context, String text) {
    Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) {
      return;
    }
    SnackBarUtils.showSuccess(context, context.l10n.commonCopied);
  }

  Color _getStatusColor(DownloadTaskStatus status, ThemeData theme) {
    switch (status) {
      case DownloadTaskStatus.running:
      case DownloadTaskStatus.enqueued:
        return theme.colorScheme.primary;
      case DownloadTaskStatus.paused:
        return theme.colorScheme.tertiary;
      case DownloadTaskStatus.complete:
        return theme.colorScheme.secondary;
      case DownloadTaskStatus.failed:
        return theme.colorScheme.error;
      case DownloadTaskStatus.canceled:
      case DownloadTaskStatus.undefined:
        return theme.colorScheme.outline;
    }
  }

  String _getStatusText(DownloadTaskStatus status, AppLocalizations l10n) {
    switch (status) {
      case DownloadTaskStatus.running:
        return l10n.transferStatusRunning;
      case DownloadTaskStatus.paused:
        return l10n.transferStatusPaused;
      case DownloadTaskStatus.complete:
        return l10n.transferStatusCompleted;
      case DownloadTaskStatus.failed:
        return l10n.transferStatusFailed;
      case DownloadTaskStatus.canceled:
        return l10n.transferStatusCancelled;
      case DownloadTaskStatus.enqueued:
        return l10n.transferStatusPending;
      case DownloadTaskStatus.undefined:
        return l10n.transferStatusFailed;
    }
  }
}
