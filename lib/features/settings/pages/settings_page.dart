import 'dart:io';

import 'package:flutter/material.dart';
import 'package:onepanel_client/config/app_router.dart' show AppRouter;
import 'package:onepanel_client/config/app_route_constants.dart';
import 'package:onepanel_client/core/config/release_channel_config.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/services/app_settings_controller.dart';
import 'package:onepanel_client/core/services/app_preferences_service.dart';
import 'package:onepanel_client/core/services/app_update/app_update_controller.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:onepanel_client/core/services/native_host_launcher.dart';
import 'package:onepanel_client/core/services/onboarding_service.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/theme/app_text_scale.dart';
import 'package:onepanel_client/core/theme/theme_controller.dart';
import 'package:onepanel_client/core/theme/ui_render_mode.dart';
import 'package:onepanel_client/core/theme/ui_render_policy.dart';
import 'package:onepanel_client/core/utils/platform_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/app_update_models.dart';
import 'package:onepanel_client/core/security/app_lock_controller.dart';
import 'package:onepanel_client/features/settings/widgets/app_log_level_dialog.dart';
import 'package:onepanel_client/features/settings/widgets/settings_save_action.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/shared/shell/shell_navigation.dart';
import 'package:onepanel_client/shared/shell/widgets/shell_drawer_scope.dart';
import 'package:onepanel_client/shared/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    this.nativeHostLauncher,
    this.onNativeHostLaunched,
    this.isWindowsHost,
  });

  final NativeHostLauncher? nativeHostLauncher;
  final VoidCallback? onNativeHostLaunched;
  final bool? isWindowsHost;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _choosingRenderMode = false;
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _chooseRenderMode() async {
    if (_choosingRenderMode) return;
    setState(() => _choosingRenderMode = true);
    final settings = context.read<AppSettingsController>();
    final l10n = context.l10n;
    final windows = widget.isWindowsHost ?? PlatformUtils.isWindows;
    final supportsNative =
        widget.isWindowsHost == true || UIRenderPolicy.canSelectNativeMode();
    try {
      final selected = await showAppSelectionDialog<UIRenderMode>(
        context,
        title: l10n.settingsUIRenderMode,
        builder: (dialogContext) => RadioGroup<UIRenderMode>(
          groupValue:
              settings.nativeHostMissing ? null : settings.uiRenderMode,
          onChanged: (mode) => Navigator.pop(dialogContext, mode),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (supportsNative)
                RadioListTile<UIRenderMode>(
                  title: Text(l10n.settingsUIRenderModeNative),
                  subtitle: UIRenderPolicy.isAppleHost
                      ? Text(l10n.settingsUIRenderModeAppleGlassDesc)
                      : null,
                  value: UIRenderMode.native,
                ),
              RadioListTile<UIRenderMode>(
                title: Text(l10n.settingsUIRenderModeLiquidGlass),
                subtitle: Text(l10n.settingsUIRenderModeLiquidGlassDesc),
                value: UIRenderMode.liquidGlass,
              ),
              RadioListTile<UIRenderMode>(
                title: Text(l10n.settingsUIRenderModeMD3),
                value: UIRenderMode.md3,
              ),
            ],
          ),
        ),
      );
      if (!mounted || selected == null) return;
      if (selected == settings.uiRenderMode && !settings.nativeHostMissing) {
        return;
      }
      final saved = await saveAppPreference(
        context,
        () => settings.updateUIRenderMode(selected),
      );
      if (!saved || !mounted) return;
      if (selected != UIRenderMode.native || !windows) {
        SnackBarUtils.showSuccess(
          context,
          l10n.settingsUIRenderModeSwitchApplied,
        );
        return;
      }
      final handover = widget.onNativeHostLaunched;
      final launcher = widget.nativeHostLauncher ?? NativeHostLauncher();
      final launched = await launcher.launch();
      if (!launched) {
        settings.markNativeHostMissing();
        if (mounted) {
          SnackBarUtils.showError(
              context, l10n.settingsUIRenderModeHostMissing);
        }
        return;
      }
      if (handover != null) {
        handover();
      } else {
        await Future<void>.delayed(const Duration(milliseconds: 600));
        exit(0);
      }
    } catch (error, stackTrace) {
      appLogger.eWithPackage(
        'settings.appearance',
        '切换界面风格失败',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        SnackBarUtils.showErrorWithDebugDetails(
          context,
          l10n.commonOperationFailed,
          error: error,
          stackTrace: stackTrace,
        );
      }
    } finally {
      if (mounted) setState(() => _choosingRenderMode = false);
    }
  }

  Future<void> _resetOnboarding() async {
    final saved =
        await saveAppPreference(context, OnboardingService().resetAll);
    if (saved && mounted) {
      SnackBarUtils.showSuccess(
        context,
        context.l10n.settingsResetOnboardingDone,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);
    final inShell = ShellDrawerScope.maybeOf(context) != null;
    final canPop = !inShell && Navigator.canPop(context);
    final (renderMode, hostMissing, languageCode, cacheStrategy,
        cacheMaxSizeMB) = context.select(
      (AppSettingsController settings) => (
        settings.uiRenderMode,
        settings.nativeHostMissing,
        settings.locale?.languageCode,
        settings.cacheStrategy,
        settings.cacheMaxSizeMB,
      ),
    );
    final (themeMode, textScale) = context.select(
      (ThemeController? theme) => (theme?.themeMode, theme?.textScale),
    );
    final (appLockEnabled, appLockMinutes) = context.select(
      (AppLockController? controller) => (
        controller?.isEnabled ?? false,
        controller?.settings.relockAfterMinutes ?? 0,
      ),
    );
    final (updateStatus, updateVersion, appVersion) = context.select(
      (AppUpdateController? controller) => (
        controller?.status,
        controller?.release?.version?.toString(),
        controller?.currentVersion,
      ),
    );
    final panelName = context.select((CurrentServerController? controller) {
      final server = controller?.currentServer;
      if (server == null || server.panelType != ApiConfig.onePanelType) {
        return null;
      }
      return server.name;
    });

    final channelLabel = switch (AppReleaseChannelConfig.current) {
      AppReleaseChannel.preview => l10n.releaseChannelPreview,
      AppReleaseChannel.alpha => l10n.releaseChannelAlpha,
      AppReleaseChannel.beta => l10n.releaseChannelBeta,
      AppReleaseChannel.preRelease => l10n.releaseChannelPreRelease,
      AppReleaseChannel.release => l10n.releaseChannelRelease,
    };

    final textScaleLabel = switch (textScale) {
      AppTextScale.large => l10n.settingsTextScaleLarge,
      AppTextScale.extraLarge => l10n.settingsTextScaleExtraLarge,
      AppTextScale.system || null => null,
    };
    final themeSubtitle = [
      switch (themeMode) {
        ThemeMode.light => l10n.themeLight,
        ThemeMode.dark => l10n.themeDark,
        ThemeMode.system || null => l10n.themeSystem,
      },
      ?textScaleLabel,
    ].join(' · ');

    final appLockSubtitle = appLockEnabled
        ? [
            l10n.settingsAppLockOn,
            if (appLockMinutes > 0)
              l10n.settingsAppLockRelockMinutes(appLockMinutes),
          ].join(' · ')
        : l10n.settingsAppLockOff;

    final cacheStrategyLabel = switch (cacheStrategy) {
      CacheStrategy.hybrid => l10n.settingsCacheStrategyHybrid,
      CacheStrategy.memoryOnly => l10n.settingsCacheStrategyMemoryOnly,
      CacheStrategy.diskOnly => l10n.settingsCacheStrategyDiskOnly,
    };
    final cacheSubtitle = '$cacheStrategyLabel · $cacheMaxSizeMB MB';

    final updateSubtitle = switch (updateStatus) {
      AppUpdateStatus.checking => l10n.settingsUpdateSubtitleChecking,
      AppUpdateStatus.updateAvailable ||
      AppUpdateStatus.downloading ||
      AppUpdateStatus.ready ||
      AppUpdateStatus.installerHandoff =>
        l10n.settingsUpdateSubtitleAvailable(updateVersion ?? ''),
      AppUpdateStatus.upToDate => l10n.settingsUpdateSubtitleLatest,
      AppUpdateStatus.error => l10n.settingsUpdateSubtitleError,
      AppUpdateStatus.idle || null => l10n.settingsUpdateSubtitleIdle,
    };

    final aboutSubtitle =
        appVersion == null || appVersion.isEmpty
            ? null
            : '$appVersion · $channelLabel';

    SectionEntryItem destination(
      IconData icon,
      String title,
      String route, {
      String? subtitle,
      Color? iconColor,
    }) {
      return SectionEntryItem(
        icon: icon,
        iconColor: iconColor,
        title: title,
        subtitle: subtitle,
        onTap: () => openRouteRespectingShell(context, route),
      );
    }

    final sections = <_SettingsSection>[
      _SettingsSection(
        title: l10n.settingsAppearanceLanguage,
        items: [
          destination(
            Icons.color_lens_outlined,
            l10n.settingsThemeDisplay,
            AppRoutes.settingsTheme,
            iconColor: AppDesignTokens.accentPurple,
            subtitle: themeSubtitle,
          ),
          SectionEntryItem(
            icon: Icons.design_services_outlined,
            iconColor: AppDesignTokens.accentIndigo,
            title: l10n.settingsUIRenderMode,
            subtitle: hostMissing
                ? l10n.settingsUIRenderModeHostMissingStatus
                : switch (renderMode) {
                    UIRenderMode.native => l10n.settingsUIRenderModeNative,
                    UIRenderMode.liquidGlass =>
                      l10n.settingsUIRenderModeLiquidGlass,
                    UIRenderMode.md3 => l10n.settingsUIRenderModeMD3,
                  },
            onTap: _choosingRenderMode ? null : _chooseRenderMode,
          ),
          destination(
            Icons.language_outlined,
            l10n.settingsLanguage,
            AppRoutes.settingsLanguage,
            iconColor: AppDesignTokens.accentBlue,
            subtitle: switch (languageCode) {
              'zh' => l10n.languageZh,
              'en' => l10n.languageEn,
              _ => l10n.languageSystem,
            },
          ),
        ],
      ),
      _SettingsSection(
        title: l10n.settingsSecurityStorage,
        items: [
          destination(
            Icons.lock_person_outlined,
            l10n.settingsAppLock,
            AppRoutes.settingsAppLock,
            iconColor: AppDesignTokens.success,
            subtitle: appLockSubtitle,
          ),
          destination(
            Icons.folder_outlined,
            l10n.settingsCacheTitle,
            AppRoutes.settingsStorage,
            iconColor: AppDesignTokens.accentOrange,
            subtitle: cacheSubtitle,
          ),
        ],
      ),
      _SettingsSection(
        title: l10n.settingsConnections,
        items: [
          destination(
            Icons.dns_outlined,
            l10n.settingsServerManagement,
            AppRoutes.server,
            iconColor: AppDesignTokens.accentTeal,
            subtitle: l10n.settingsServerManagementSubtitle,
          ),
          if (panelName != null)
            destination(
              Icons.tune_outlined,
              l10n.settingsCurrentPanel,
              AppRoutes.systemSettings,
              iconColor: AppDesignTokens.accentCyan,
              subtitle: panelName,
            ),
          if (panelName != null)
            destination(
              Icons.api_outlined,
              l10n.settingsApiTestTitle,
              AppRouter.settingsApiTestRoute,
              iconColor: AppDesignTokens.accentBlue,
              subtitle: l10n.settingsApiTestSubtitle,
            ),
        ],
      ),
      _SettingsSection(
        title: l10n.settingsHelpAbout,
        items: [
          destination(
            Icons.system_update_outlined,
            l10n.settingsUpdateTitle,
            AppRoutes.settingsUpdate,
            iconColor: AppDesignTokens.accentIndigo,
            subtitle: updateSubtitle,
          ),
          destination(
            Icons.feedback_outlined,
            l10n.settingsFeedbackCenterTitle,
            AppRoutes.settingsFeedbackCenter,
            iconColor: AppDesignTokens.accentPink,
            subtitle: appLogLevelLabel(l10n, appLogger.minLogLevel),
          ),
          SectionEntryItem(
            icon: Icons.slideshow_outlined,
            iconColor: AppDesignTokens.accentIndigo,
            title: l10n.settingsResetOnboarding,
            onTap: _resetOnboarding,
          ),
          destination(
            Icons.policy_outlined,
            l10n.settingsLegalCenterTitle,
            AppRoutes.settingsLegalCenter,
            iconColor: AppDesignTokens.accentTeal,
          ),
          destination(
            Icons.info_outlined,
            l10n.settingsAbout,
            AppRoutes.settingsAbout,
            iconColor: AppDesignTokens.accentBlue,
            subtitle: aboutSubtitle,
          ),
        ],
      ),
    ];

    final normalizedQuery = _query.trim().toLowerCase();
    final visibleSections = normalizedQuery.isEmpty
        ? sections
        : [
            for (final section in sections)
              if (section.items.any((item) => _matches(item, normalizedQuery)))
                _SettingsSection(
                  title: section.title,
                  items: section.items
                      .where((item) => _matches(item, normalizedQuery))
                      .toList(growable: false),
                ),
          ];

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: spec.isPhone || canPop
          ? AppBar(
              automaticallyImplyLeading: false,
              leading: buildShellOrBackLeading(
                context,
                drawerKey: const Key('shell-drawer-menu-button'),
              ),
              title: Text(l10n.settingsPageTitle),
            )
          : null,
      body: AdaptiveWidthContainer(
        maxWidth: spec.settingsBodyMaxWidth,
        child: ListView(
          padding: spec.pagePadding + shellListBottomPadding(context),
          children: [
            Semantics(
              // 提示文案只在输入框为空时进入语义树，输入后读屏需要额外的名称。
              label: _query.isEmpty ? null : l10n.settingsSearchHint,
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: l10n.settingsSearchHint,
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: l10n.commonClear,
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                        ),
                  filled: true,
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusMd),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppDesignTokens.spacingLg),
            if (visibleSections.isEmpty)
              SectionCard(
                child: Padding(
                  padding: const EdgeInsets.all(AppDesignTokens.spacingLg),
                  child: Center(
                    child: Text(
                      l10n.settingsSearchEmpty,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ),
              ),
            for (final (index, section) in visibleSections.indexed) ...[
              SectionEntryList(
                title: section.title,
                items: section.items,
              ),
              if (index < visibleSections.length - 1)
                const SizedBox(height: AppDesignTokens.spacingLg),
            ],
          ],
        ),
      ),
    );
  }

  bool _matches(SectionEntryItem item, String query) {
    return item.title.toLowerCase().contains(query) ||
        (item.subtitle?.toLowerCase().contains(query) ?? false);
  }
}

class _SettingsSection {
  const _SettingsSection({required this.title, required this.items});

  final String title;
  final List<SectionEntryItem> items;
}
