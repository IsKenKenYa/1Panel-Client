import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/shared/widgets/operations/module_error_state_widget.dart';
import 'package:onepanel_client/shared/widgets/operations/partial_error_toast_listener.dart';
import 'package:onepanel_client/features/containers/providers/container_detail_provider.dart';
import 'package:provider/provider.dart';
import 'package:onepanel_client/shared/widgets/log_viewer/log_viewer.dart';

class ContainerLogsView extends StatefulWidget {
  const ContainerLogsView({super.key});

  @override
  State<ContainerLogsView> createState() => _ContainerLogsViewState();
}

class _ContainerLogsViewState extends State<ContainerLogsView> {
  final _controller = LogViewerController();
  String _lastLogs = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (logs, logsLoading, logsError) = context.select<
        ContainerDetailProvider, (String, bool, String?)>(
      (p) => (p.logs, p.logsLoading, p.logsError),
    );
    final provider = context.read<ContainerDetailProvider>();

    // Only push logs to the controller when content actually changes;
    // provider may notify without new data (e.g., loading state toggles).
    if (logs != _lastLogs) {
      _lastLogs = logs;
      final latestLogs = _lastLogs;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && identical(_lastLogs, latestLogs)) {
          _controller.setLogs(latestLogs);
        }
      });
    }

    if (logsLoading && _lastLogs.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (logsError != null && _lastLogs.isEmpty) {
      return ModuleErrorStateWidget(
        message: l10n.containerOperateFailed(logsError),
        onRetry: provider.loadLogs,
      );
    }

    return PartialErrorToastListener(
      errorMessage:
          logsError != null ? l10n.containerOperateFailed(logsError) : null,
      hasCachedData: _lastLogs.isNotEmpty,
      onRetry: provider.loadLogs,
      child: Column(
        children: [
          const _FollowBar(),
          Expanded(
            child: RepaintBoundary(
              child: LogViewer(
                controller: _controller,
                onRefresh: provider.loadLogs,
                emptyMessage: l10n.containerNoLogs,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 跟随状态条：显示当前是否持续接收日志，并提供停止跟随与恢复跟随。
class _FollowBar extends StatelessWidget {
  const _FollowBar();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final followLogs =
        context.select<ContainerDetailProvider, bool>((p) => p.followLogs);
    final provider = context.read<ContainerDetailProvider>();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: scheme.surfaceContainerHighest,
      child: Row(
        children: [
          Icon(
            followLogs ? Icons.podcasts : Icons.pause_circle_outline,
            size: 18,
            color: followLogs ? scheme.primary : scheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              followLogs
                  ? l10n.containerLogsFollowing
                  : l10n.containerLogsFollowPaused,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          TextButton.icon(
            onPressed: followLogs
                ? provider.stopFollowing
                : () => provider.loadLogs(follow: true),
            icon: Icon(followLogs ? Icons.stop : Icons.play_arrow_outlined),
            label: Text(
              followLogs
                  ? l10n.containerLogsStopFollow
                  : l10n.containerLogsResumeFollow,
            ),
          ),
        ],
      ),
    );
  }
}
