import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:onepanel_client/config/app_router.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/app_config_models.dart';
import 'package:onepanel_client/data/models/app_models.dart';
import 'package:onepanel_client/core/services/apps/app_service.dart';
import 'package:onepanel_client/features/apps/dialogs/edit_app_config_dialog.dart';
import 'package:onepanel_client/features/apps/providers/installed_app_detail_provider.dart';
import 'package:onepanel_client/features/apps/providers/installed_apps_provider.dart';
import 'package:onepanel_client/features/apps/widgets/app_icon.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

part 'installed_app_detail_page_tabs_part.dart';
part 'installed_app_detail_page_bottom_bar_part.dart';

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
