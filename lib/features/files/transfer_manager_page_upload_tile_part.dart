part of 'transfer_manager_page.dart';

class UploadTaskTile extends StatelessWidget {
  final TransferTask task;

  const UploadTaskTile({super.key, required this.task});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final statusColor = _getStatusColor(task.status, theme);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        leading: SectionEntryIconBadge(
          icon: Icons.upload_file,
          color: statusColor,
        ),
        title: task.fileName ?? task.path.split('/').last,
        subtitle: Text(
          formatBytes(
            task.totalSize,
            format: ByteSizeFormat.fixedGB,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: StatusLabelWidget(
          label: _getStatusText(task.status, l10n),
          color: statusColor,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: task.progress.clamp(0, 1),
                minHeight: 8,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation(statusColor),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(task.progressPercent, style: theme.textTheme.bodySmall),
                const Spacer(),
                Text(
                  _getStatusText(task.status, l10n),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: statusColor,
                  ),
                ),
              ],
            ),
            if (task.error != null) ...[
              const SizedBox(height: 8),
              Text(
                task.error!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: _buildActionButtons(context),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildActionButtons(BuildContext context) {
    final manager = context.read<TransferManager>();
    final l10n = context.l10n;
    final buttons = <Widget>[];

    switch (task.status) {
      case TransferStatus.running:
        buttons.addAll([
          OutlinedButton.icon(
            icon: const Icon(Icons.pause),
            label: Text(l10n.transferPause),
            onPressed: () => manager.pauseTask(task.id),
          ),
          const SizedBox(width: 8),
          TextButton.icon(
            icon: const Icon(Icons.close),
            label: Text(l10n.transferCancel),
            onPressed: () => manager.cancelUploadTask(task.id),
          ),
        ]);
        break;
      case TransferStatus.paused:
      case TransferStatus.failed:
        buttons.addAll([
          FilledButton.icon(
            icon: const Icon(Icons.play_arrow_outlined),
            label: Text(l10n.transferResume),
            onPressed: () => manager.resumeTask(task.id),
          ),
          const SizedBox(width: 8),
          TextButton.icon(
            icon: const Icon(Icons.close),
            label: Text(l10n.transferCancel),
            onPressed: () => manager.cancelUploadTask(task.id),
          ),
        ]);
        break;
      case TransferStatus.pending:
        buttons.add(
          TextButton.icon(
            icon: const Icon(Icons.close),
            label: Text(l10n.transferCancel),
            onPressed: () => manager.cancelUploadTask(task.id),
          ),
        );
        break;
      case TransferStatus.completed:
      case TransferStatus.cancelled:
        break;
    }

    return buttons;
  }

  Color _getStatusColor(TransferStatus status, ThemeData theme) {
    switch (status) {
      case TransferStatus.running:
        return theme.colorScheme.primary;
      case TransferStatus.paused:
        return theme.colorScheme.tertiary;
      case TransferStatus.completed:
        return theme.colorScheme.secondary;
      case TransferStatus.failed:
        return theme.colorScheme.error;
      case TransferStatus.cancelled:
        return theme.colorScheme.outline;
      case TransferStatus.pending:
        return theme.colorScheme.secondary;
    }
  }

  String _getStatusText(TransferStatus status, AppLocalizations l10n) {
    switch (status) {
      case TransferStatus.running:
        return l10n.transferStatusRunning;
      case TransferStatus.paused:
        return l10n.transferStatusPaused;
      case TransferStatus.completed:
        return l10n.transferStatusCompleted;
      case TransferStatus.failed:
        return l10n.transferStatusFailed;
      case TransferStatus.cancelled:
        return l10n.transferStatusCancelled;
      case TransferStatus.pending:
        return l10n.transferStatusPending;
    }
  }
}
