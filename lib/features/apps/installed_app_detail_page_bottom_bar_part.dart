part of 'installed_app_detail_page.dart';

class _BottomBar extends StatelessWidget {
  final AppInstallInfo? appInfo;
  final bool loading;
  final Future<void> Function(String url) onOpenWeb;
  final Future<void> Function() onOpenContainer;
  final VoidCallback onStart;
  final VoidCallback onStop;
  final VoidCallback onRestart;
  final VoidCallback onUninstall;

  const _BottomBar({
    required this.appInfo,
    required this.loading,
    required this.onOpenWeb,
    required this.onOpenContainer,
    required this.onStart,
    required this.onStop,
    required this.onRestart,
    required this.onUninstall,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final spec = AdaptiveLayoutSpec.of(context);
    if (loading || appInfo == null) {
      return const SizedBox.shrink();
    }

    final isRunning = appInfo!.status?.toLowerCase() == 'running';

    return Material(
      color: AppTheme.floatSurface(scheme),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: scheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: AdaptiveWidthContainer(
            maxWidth: spec.contentMaxWidth,
            heightFactor: 1,
            padding: EdgeInsets.symmetric(
              horizontal: spec.pagePadding.left,
              vertical: AppDesignTokens.spacingMd,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if ((appInfo!.webUI != null && appInfo!.webUI!.isNotEmpty) ||
                    (appInfo!.container != null &&
                        appInfo!.container!.isNotEmpty)) ...[
                  Row(
                    children: [
                      if (appInfo!.webUI != null &&
                          appInfo!.webUI!.isNotEmpty)
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => onOpenWeb(appInfo!.webUI!),
                            icon: const Icon(Icons.web_rounded, size: 18),
                            label: Text(l10n.appActionWeb),
                          ),
                        ),
                      if (appInfo!.webUI != null &&
                          appInfo!.webUI!.isNotEmpty &&
                          appInfo!.container != null &&
                          appInfo!.container!.isNotEmpty)
                        const SizedBox(width: AppDesignTokens.spacingMd),
                      if (appInfo!.container != null &&
                          appInfo!.container!.isNotEmpty)
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: onOpenContainer,
                            icon: const Icon(Icons.layers_outlined, size: 18),
                            label: Text(l10n.viewContainer),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppDesignTokens.spacingSm),
                ],
                Row(
                  children: [
                    Expanded(
                      child: isRunning
                          ? OutlinedButton.icon(
                              onPressed: onStop,
                              icon: const Icon(Icons.stop_rounded, size: 18),
                              label: Text(l10n.appActionStop),
                            )
                          : FilledButton.icon(
                              onPressed: onStart,
                              icon: const Icon(
                                Icons.play_arrow_rounded,
                                size: 18,
                              ),
                              label: Text(l10n.appActionStart),
                            ),
                    ),
                    const SizedBox(width: AppDesignTokens.spacingMd),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: onRestart,
                        icon: const Icon(Icons.restart_alt_rounded, size: 18),
                        label: Text(l10n.appActionRestart),
                      ),
                    ),
                    const SizedBox(width: AppDesignTokens.spacingMd),
                    IconButton.outlined(
                      tooltip: l10n.appActionUninstall,
                      onPressed: onUninstall,
                      style: IconButton.styleFrom(
                        foregroundColor: scheme.error,
                        side: BorderSide(
                          color: scheme.error.withValues(alpha: 0.45),
                        ),
                      ),
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
