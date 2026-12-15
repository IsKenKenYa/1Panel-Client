part of 'installed_app_detail_page.dart';

class _InfoTab extends StatelessWidget {
  final AppInstallInfo? appInfo;
  final bool loading;
  final String? error;
  final AppItem? storeDetail;
  final String? storeDetailError;
  final List<AppServiceResponse> services;
  final String? servicesError;
  final List<AppVersion> updateVersions;
  final VoidCallback onShowConnInfo;
  final VoidCallback onUpgrade;
  final VoidCallback onRetry;

  const _InfoTab({
    required this.appInfo,
    required this.loading,
    required this.error,
    required this.storeDetail,
    required this.storeDetailError,
    required this.services,
    required this.servicesError,
    required this.updateVersions,
    required this.onShowConnInfo,
    required this.onUpgrade,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final spec = AdaptiveLayoutSpec.of(context);

    return PartialErrorToastListener(
      errorMessage: storeDetailError ?? servicesError,
      hasCachedData: appInfo != null,
      child: AsyncStatePageBodyWidget(
        isLoading: loading && appInfo == null,
        isEmpty: !loading && error == null && appInfo == null,
        errorMessage: appInfo == null ? error : null,
        onRetry: onRetry,
        loadingWidget: AdaptiveWidthContainer(
          maxWidth: spec.contentMaxWidth,
          child: AppSkeletonList(
            itemCount: 3,
            linesPerCard: 3,
            padding: spec.pagePadding,
          ),
        ),
        child: appInfo == null
            ? const SizedBox.shrink()
            : SingleChildScrollView(
                padding: spec.pagePadding,
                child: AdaptiveWidthContainer(
                  maxWidth: spec.contentMaxWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeroCard(context, theme, scheme, l10n),
                      const SizedBox(height: AppDesignTokens.spacingLg),
                      _buildRuntimeSection(l10n),
                      if (services.isNotEmpty) ...[
                        const SizedBox(height: AppDesignTokens.spacingLg),
                        SectionEntryList(
                          title: l10n.appServiceList,
                          items: [
                            for (final service in services)
                              SectionEntryItem(
                                icon: Icons.hub_outlined,
                                iconColor: AppDesignTokens.accentBlue,
                                title: service.label,
                                subtitle: service.value,
                                trailing: StatusLabelWidget(
                                  label: service.status,
                                  color: service.status.toLowerCase() ==
                                          'running'
                                      ? AppDesignTokens.success
                                      : scheme.onSurfaceVariant,
                                  radius: 999,
                                ),
                              ),
                          ],
                        ),
                      ],
                      if (storeDetail?.readMe != null &&
                          storeDetail!.readMe!.trim().isNotEmpty) ...[
                        const SizedBox(height: AppDesignTokens.spacingLg),
                        SectionCard(
                          title: l10n.appDescription,
                          padding: AppDesignTokens.cardPadding,
                          child: MarkdownBody(
                            data: storeDetail!.readMe!,
                            selectable: true,
                            styleSheet: MarkdownStyleSheet.fromTheme(theme)
                                .copyWith(
                              p: theme.textTheme.bodyMedium?.copyWith(
                                height: 1.55,
                              ),
                              code: TextStyle(
                                backgroundColor: scheme.surfaceContainerHigh,
                                fontFamily: 'monospace',
                                fontSize: 13,
                              ),
                              codeblockDecoration: BoxDecoration(
                                color: scheme.surfaceContainerHigh,
                                borderRadius: BorderRadius.circular(
                                  AppDesignTokens.radiusSm,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildHeroCard(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
    AppLocalizations l10n,
  ) {
    final info = appInfo!;
    final isRunning = info.status?.toLowerCase() == 'running';
    final statusColor =
        isRunning ? AppDesignTokens.success : scheme.onSurfaceVariant;
    final statusText =
        isRunning ? l10n.appStatusRunning : l10n.appStatusStopped;

    return SectionCard(
      padding: AppDesignTokens.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIcon(
                appKey: info.appKey,
                appId: info.appId,
                iconUrl: info.icon,
                size: 64,
                borderRadius: AppDesignTokens.radiusMd,
              ),
              const SizedBox(width: AppDesignTokens.spacingLg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      info.appName ?? info.name ?? '-',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (info.name != null && info.name != info.appName) ...[
                      const SizedBox(height: 2),
                      Text(
                        info.name!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppDesignTokens.spacingSm),
                    Wrap(
                      spacing: AppDesignTokens.spacingSm,
                      runSpacing: AppDesignTokens.spacingXs,
                      children: [
                        StatusLabelWidget(
                          label: statusText,
                          color: statusColor,
                          backgroundColor: statusColor.withValues(alpha: 0.12),
                          radius: 999,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          textStyle: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (info.version != null && info.version!.isNotEmpty)
                          StatusLabelWidget(
                            label: info.version!,
                            color: scheme.onSecondaryContainer,
                            backgroundColor: scheme.secondaryContainer,
                            radius: AppDesignTokens.radiusSm,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            textStyle: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDesignTokens.spacingMd),
          Wrap(
            spacing: AppDesignTokens.spacingSm,
            runSpacing: AppDesignTokens.spacingSm,
            children: [
              FilledButton.tonalIcon(
                onPressed: onShowConnInfo,
                icon: const Icon(Icons.link_rounded, size: 18),
                label: Text(l10n.appConnInfo),
              ),
              if (updateVersions.isNotEmpty)
                FilledButton.icon(
                  onPressed: onUpgrade,
                  icon: const Icon(Icons.system_update_alt_rounded, size: 18),
                  label: Text(l10n.appUpdate),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRuntimeSection(AppLocalizations l10n) {
    final info = appInfo!;
    final ports = <String>[
      if (info.httpPort != null && info.httpPort != 0)
        '${info.httpPort} (${l10n.commonHttp})',
      if (info.httpsPort != null && info.httpsPort != 0)
        '${info.httpsPort} (${l10n.commonHttps})',
    ];

    return SectionPropertyList(
      title: l10n.appBaseInfo,
      properties: [
        SectionProperty(label: l10n.appInfoName, value: info.name),
        SectionProperty(label: l10n.appInfoVersion, value: info.version),
        if (info.container != null && info.container!.isNotEmpty)
          SectionProperty(
            label: l10n.appInstallContainerName,
            value: info.container,
          ),
        if (ports.isNotEmpty)
          SectionProperty(
            label: l10n.appInstallPorts,
            value: ports.join(', '),
          ),
        if (info.createdAt != null && info.createdAt!.isNotEmpty)
          SectionProperty(
            label: l10n.appInfoCreated,
            value: info.createdAt,
          ),
      ],
    );
  }
}

class _ConfigTab extends StatelessWidget {
  final AppInstallInfo? appInfo;
  final AppConfig? appConfig;
  final bool loading;
  final String? error;
  final String? configError;
  final Future<void> Function(AppConfig config, AppInstallInfo appInfo) onEdit;
  final VoidCallback onRetry;

  const _ConfigTab({
    required this.appInfo,
    required this.appConfig,
    required this.loading,
    required this.error,
    required this.configError,
    required this.onEdit,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);

    return PartialErrorToastListener(
      errorMessage: configError,
      hasCachedData: appConfig != null,
      onRetry: onRetry,
      child: AsyncStatePageBodyWidget(
        isLoading: loading && appConfig == null,
        isEmpty: !loading &&
            error == null &&
            configError == null &&
            (appInfo == null || appConfig == null),
        errorMessage: appConfig == null ? (error ?? configError) : null,
        onRetry: onRetry,
        loadingWidget: AdaptiveWidthContainer(
          maxWidth: spec.contentMaxWidth,
          child: AppSkeletonList(
            itemCount: 2,
            linesPerCard: 3,
            padding: spec.pagePadding,
          ),
        ),
        child: (appInfo == null || appConfig == null)
            ? const SizedBox.shrink()
            : SingleChildScrollView(
                padding: spec.pagePadding,
                child: AdaptiveWidthContainer(
                  maxWidth: spec.contentMaxWidth,
                  child: SectionPropertyList(
                    title: l10n.appTabConfig,
                    actions: [
                      FilledButton.tonalIcon(
                        onPressed: () => onEdit(appConfig!, appInfo!),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: Text(l10n.commonEdit),
                      ),
                    ],
                    properties: [
                      SectionProperty(
                        label: l10n.commonPort,
                        value:
                            '${appInfo!.httpPort ?? '-'} / ${appInfo!.httpsPort ?? '-'}',
                      ),
                      SectionProperty(
                        label: l10n.appInstallContainerName,
                        value: appConfig!.containerName,
                      ),
                      SectionProperty(
                        label: l10n.env,
                        value: '${appInfo!.env?.length ?? 0}',
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
