import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:onepanel_client/config/app_router.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/app_config_models.dart';
import 'package:onepanel_client/data/models/app_models.dart';
import 'package:onepanel_client/features/apps/app_service.dart';
import 'package:onepanel_client/features/apps/dialogs/edit_app_config_dialog.dart';
import 'package:onepanel_client/features/apps/providers/installed_app_detail_provider.dart';
import 'package:onepanel_client/features/apps/providers/installed_apps_provider.dart';
import 'package:onepanel_client/features/apps/widgets/app_icon.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

class InstalledAppDetailArgs {
  const InstalledAppDetailArgs({
    required this.appInfo,
    this.installedAppsProvider,
  });

  final AppInstallInfo appInfo;
  final InstalledAppsProvider? installedAppsProvider;
}

class InstalledAppDetailPage extends StatelessWidget {
  final AppInstallInfo? appInfo;
  final String? appId;
  final InstalledAppsProvider? installedAppsProvider;

  const InstalledAppDetailPage({
    super.key,
    this.appInfo,
    this.appId,
    this.installedAppsProvider,
  }) : assert(appInfo != null || appId != null);

  @override
  Widget build(BuildContext context) {
    final appService = context.read<AppService>();
    final installedApps =
        installedAppsProvider ?? context.read<InstalledAppsProvider?>();
    return MultiProvider(
      providers: [
        if (installedApps == null)
          ChangeNotifierProvider(
            create: (_) => InstalledAppsProvider(appService: appService),
          )
        else
          ChangeNotifierProvider.value(value: installedApps),
        ChangeNotifierProvider(
          create: (_) =>
              InstalledAppDetailProvider(appService: appService)
                ..initialize(appInfo: appInfo, appId: appId),
        ),
      ],
      child: const _InstalledAppDetailView(),
    );
  }
}

class _InstalledAppDetailView extends StatefulWidget {
  const _InstalledAppDetailView();

  @override
  State<_InstalledAppDetailView> createState() =>
      _InstalledAppDetailViewState();
}

class _InstalledAppDetailViewState extends State<_InstalledAppDetailView> {
  Future<void> _refresh() {
    return context.read<InstalledAppDetailProvider>().refresh();
  }

  Future<void> _handleUpgrade() async {
    final l10n = context.l10n;
    final detailProvider = context.read<InstalledAppDetailProvider>();
    final installedProvider = context.read<InstalledAppsProvider>();
    final app = detailProvider.appInfo;
    if (app?.id == null) return;

    final targetVersion = detailProvider.updateVersions.isNotEmpty
        ? detailProvider.updateVersions.first.version
        : 'latest';

    var ignoreUpdate = false;
    final confirmed = await showAppFormDialog(
      context,
      title: l10n.appUpdateTitle,
      confirmLabel: l10n.appUpdate,
      content: Builder(
        builder: (dialogContext) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.appUpdateConfirm(app?.name ?? '', targetVersion)),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () {
                ignoreUpdate = true;
                Navigator.of(dialogContext).pop(false);
              },
              child: Text(l10n.appIgnoreUpdate),
            ),
          ],
        ),
      ),
      onConfirm: () async {},
    );

    if (!mounted) return;
    if (ignoreUpdate) {
      await _handleIgnoreUpdate();
      return;
    }
    if (!confirmed) return;

    try {
      await installedProvider.updateApp(app!.id.toString());
      if (mounted) {
        SnackBarUtils.showSuccess(context, l10n.appUpdateSuccess);
      }
      await detailProvider.refresh();
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(
          context,
          l10n.appUpdateFailed(ErrorMessageUtils.userFacingMessage(e)),
        );
      }
    }
  }

  Future<void> _handleIgnoreUpdate() async {
    final l10n = context.l10n;
    final detailProvider = context.read<InstalledAppDetailProvider>();
    final installedProvider = context.read<InstalledAppsProvider>();
    final app = detailProvider.appInfo;
    if (app?.id == null) return;

    final reason = await showAppTextInputDialog(
      context,
      title: l10n.appIgnoreUpdate,
      labelText: l10n.appIgnoreUpdateReason,
      autofocus: false,
      trim: false,
      allowEmpty: true,
    );

    if (!mounted || reason == null || reason.isEmpty) return;

    try {
      await installedProvider.ignoreUpdate(app!.id!, reason);
      if (mounted) {
        SnackBarUtils.showSuccess(context, l10n.appIgnoreUpdateSuccess);
      }
      await detailProvider.refresh();
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(
          context,
          l10n.appIgnoreUpdateFailed(ErrorMessageUtils.userFacingMessage(e)),
        );
      }
    }
  }

  Future<void> _handleEditConfig(
    AppConfig config,
    AppInstallInfo appInfo,
  ) async {
    final installedApps = context.read<InstalledAppsProvider>();
    final changed = await showAdaptiveFormPanel<bool>(
      context,
      builder: (_) => ChangeNotifierProvider.value(
        value: installedApps,
        child: EditAppConfigDialog(
          appInstallId: appInfo.id!,
          appConfig: config,
          appKey: appInfo.appKey ?? '',
          appName: appInfo.name ?? appInfo.appName ?? '',
          httpPort: appInfo.httpPort,
          httpsPort: appInfo.httpsPort,
        ),
      ),
    );

    if (changed == true && mounted) {
      await _refresh();
    }
  }

  Future<void> _showConnectionInfo() async {
    final l10n = context.l10n;
    try {
      final info = await context
          .read<InstalledAppDetailProvider>()
          .getConnectionInfo();
      if (!mounted) return;
      final jsonText = const JsonEncoder.withIndent('  ').convert(info);
      await TextPreviewSheet.show(
        context,
        title: l10n.appConnInfo,
        content: jsonText,
      );
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(
          context,
          '${l10n.appConnInfoFailed}: ${ErrorMessageUtils.userFacingMessage(e)}',
        );
      }
    }
  }

  Future<void> _openWeb(String urlString) async {
    final l10n = context.l10n;
    final url = Uri.tryParse(urlString);
    if (url == null) return;

    try {
      final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        SnackBarUtils.showError(
          context,
          l10n.appOperateFailed(l10n.commonUnknownError),
        );
      }
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(
          context,
          l10n.appOperateFailed(ErrorMessageUtils.userFacingMessage(e)),
        );
      }
    }
  }

  Future<void> _openContainer() async {
    final l10n = context.l10n;
    final rootNavigator = Navigator.of(context, rootNavigator: true);
    final progress = DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: Center(child: CircularProgressIndicator()),
      ),
    );
    rootNavigator.push(progress);

    try {
      final container = await context
          .read<InstalledAppDetailProvider>()
          .findInstalledContainer();
      if (!mounted) return;
      if (container == null) {
        SnackBarUtils.showError(context, l10n.notFoundDesc);
        return;
      }

      Navigator.pushNamed(
        context,
        AppRoutes.containerDetail,
        arguments: container,
      );
    } catch (e) {
      if (!mounted) return;
      SnackBarUtils.showError(
        context,
        '${l10n.commonLoadFailedTitle}: ${ErrorMessageUtils.userFacingMessage(e)}',
      );
    } finally {
      if (progress.isActive) rootNavigator.removeRoute(progress);
    }
  }

  Future<void> _handleOperate(String operation) async {
    final l10n = context.l10n;
    final detailProvider = context.read<InstalledAppDetailProvider>();
    final installedProvider = context.read<InstalledAppsProvider>();
    final app = detailProvider.appInfo;
    if (app?.id == null) return;

    try {
      await installedProvider.operateApp(app!.id.toString(), operation);
      if (mounted) {
        SnackBarUtils.showSuccess(context, l10n.appOperateSuccess);
      }
      await detailProvider.syncInstallInfo();
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(
          context,
          l10n.appOperateFailed(ErrorMessageUtils.userFacingMessage(e)),
        );
      }
    }
  }

  Future<void> _handleUninstall() async {
    final l10n = context.l10n;
    final detailProvider = context.read<InstalledAppDetailProvider>();
    final installedProvider = context.read<InstalledAppsProvider>();
    final app = detailProvider.appInfo;
    if (app?.id == null) return;

    Map<String, dynamic> uninstallCheck = const {};
    try {
      uninstallCheck = await installedProvider.checkUninstall(
        app!.id.toString(),
      );
    } catch (_) {
      uninstallCheck = const {};
    }

    final String checkText = uninstallCheck.isEmpty
        ? ''
        : '\n\n${const JsonEncoder.withIndent('  ').convert(uninstallCheck)}';

    if (!mounted) return;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.appActionUninstall,
      message: '${l10n.appUninstallConfirm}$checkText',
      confirmLabel: l10n.commonConfirm,
      isDestructive: true,
    );

    if (!mounted || confirmed != true) return;

    try {
      await installedProvider.uninstallApp(app!.id.toString());
      if (!mounted) return;
      Navigator.pop(context);
      SnackBarUtils.showSuccess(context, l10n.appOperateSuccess);
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(
          context,
          l10n.appOperateFailed(ErrorMessageUtils.userFacingMessage(e)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    return Consumer<InstalledAppDetailProvider>(
      builder: (context, provider, _) {
        final appInfo = provider.appInfo;
        final config = provider.appConfig;

        return DefaultTabController(
          length: 2,
          child: Scaffold(
            backgroundColor: scheme.surface,
            appBar: AppBar(
              title: Text(
                appInfo?.appName ?? appInfo?.name ?? l10n.appDetailTitle,
              ),
              bottom: TabBar(
                indicatorPadding: const EdgeInsets.symmetric(
                  horizontal: 3,
                  vertical: 6,
                ),
                tabs: [
                  Tab(text: l10n.appTabInfo),
                  Tab(text: l10n.appTabConfig),
                ],
              ),
              actions: [
                IconButton(
                  onPressed: _refresh,
                  icon: const Icon(Icons.refresh_outlined),
                  tooltip: l10n.commonRefresh,
                ),
              ],
            ),
            body: PartialErrorToastListener(
              errorMessage: provider.error,
              hasCachedData: appInfo != null || config != null,
              onRetry: _refresh,
              child: TabBarView(
                children: [
                  _InfoTab(
                    appInfo: appInfo,
                    loading: provider.loading,
                    error: provider.error,
                    storeDetail: provider.storeDetail,
                    storeDetailError: provider.storeDetailError,
                    services: provider.services,
                    servicesError: provider.servicesError,
                    updateVersions: provider.updateVersions,
                    onShowConnInfo: _showConnectionInfo,
                    onUpgrade: _handleUpgrade,
                    onRetry: _refresh,
                  ),
                  _ConfigTab(
                    appInfo: appInfo,
                    appConfig: config,
                    loading: provider.loading,
                    error: provider.error,
                    configError: provider.configError,
                    onEdit: (cfg, info) => _handleEditConfig(cfg, info),
                    onRetry: _refresh,
                  ),
                ],
              ),
            ),
            bottomNavigationBar: _BottomBar(
              appInfo: appInfo,
              loading: provider.loading,
              onOpenWeb: _openWeb,
              onOpenContainer: _openContainer,
              onStart: () => _handleOperate('start'),
              onStop: () => _handleOperate('stop'),
              onRestart: () => _handleOperate('restart'),
              onUninstall: _handleUninstall,
            ),
          ),
        );
      },
    );
  }
}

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
