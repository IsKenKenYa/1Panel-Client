import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/theme/app_theme.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/format_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/app_models.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:onepanel_client/core/services/apps/app_service.dart';
import 'providers/app_store_provider.dart';
import 'widgets/app_icon.dart';
import 'widgets/app_install_dialog.dart';

class AppDetailPage extends StatefulWidget {
  final AppItem app;

  const AppDetailPage({super.key, required this.app});

  @override
  State<AppDetailPage> createState() => _AppDetailPageState();
}

class _AppDetailPageState extends State<AppDetailPage> {
  late AppItem _app;
  bool _isLoading = true;
  String? _error;
  String? _readme;

  @override
  void initState() {
    super.initState();
    _app = widget.app;
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    try {
      final appService = context.read<AppService>();

      try {
        final appByKey = await appService.getAppByKey(_app.key ?? '');
        if (mounted) {
          setState(() {
            _app = appByKey;
            _readme = appByKey.readMe;
          });
        }
      } catch (_) {
        _readme ??= _app.readMe;
      }

      try {
        final version = _app.versions?.first ?? 'latest';
        final type = _app.type ?? 'unknown';

        final detail = await appService.getAppDetail(
          _app.id.toString(),
          version,
          type,
        );

        if (mounted) {
          setState(() {
            final mergedReadMe = (_readme?.isNotEmpty == true)
                ? _readme!
                : detail.readMe;
            _readme = mergedReadMe;
            _app = AppItem(
              description: detail.description ?? _app.description,
              github: detail.github ?? _app.github,
              gpuSupport: detail.gpuSupport ?? _app.gpuSupport,
              icon: detail.icon ?? _app.icon,
              id: detail.id ?? _app.id,
              installed: detail.installed ?? _app.installed,
              key: detail.key ?? _app.key,
              limit: detail.limit ?? _app.limit,
              name: detail.name ?? _app.name,
              readMe: mergedReadMe,
              recommend: detail.recommend ?? _app.recommend,
              resource: detail.resource ?? _app.resource,
              status: detail.status ?? _app.status,
              tags: detail.tags ?? _app.tags,
              type: detail.type ?? _app.type,
              versions: detail.versions ?? _app.versions,
              website: detail.website ?? _app.website,
              architectures: detail.architectures ?? _app.architectures,
              memoryRequired: detail.memoryRequired ?? _app.memoryRequired,
              shortDescZh: detail.shortDescZh ?? _app.shortDescZh,
              shortDescEn: detail.shortDescEn ?? _app.shortDescEn,
            );
          });
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _error = _formatError(e);
          });
        }
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = _formatError(e);
          _isLoading = false;
        });
      }
    }
  }

  String _formatError(Object error) {
    final errorStr = error.toString();
    if (errorStr.contains('docker-compose.yml') &&
        errorStr.contains('unsupported protocol scheme')) {
      return '部分应用配置信息暂时无法获取，但不影响查看应用介绍。这是服务端数据问题，请联系管理员检查应用商店配置。';
    }
    return ErrorMessageUtils.userFacingMessage(error);
  }

  Future<void> _showInstallDialog() async {
    final result = await showAdaptiveFormPanel<bool>(
      context,
      builder: (context) => AppInstallDialog(app: _app),
    );

    if (result == true && mounted) {
      setState(() {
        _app = AppItem(
          description: _app.description,
          github: _app.github,
          gpuSupport: _app.gpuSupport,
          icon: _app.icon,
          id: _app.id,
          installed: true,
          key: _app.key,
          limit: _app.limit,
          name: _app.name,
          readMe: _app.readMe,
          recommend: _app.recommend,
          resource: _app.resource,
          status: _app.status,
          tags: _app.tags,
          type: _app.type,
          versions: _app.versions,
          website: _app.website,
          architectures: _app.architectures,
          memoryRequired: _app.memoryRequired,
          shortDescZh: _app.shortDescZh,
          shortDescEn: _app.shortDescEn,
        );
      });
      context.read<AppStoreProvider?>()?.loadApps(refresh: true);
    }
  }

  Future<void> _launchExternal(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null) return;
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        SnackBarUtils.showError(context, context.l10n.commonError);
      }
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(
          context,
          ErrorMessageUtils.userFacingMessage(e),
        );
      }
    }
  }

  void _retry() {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    _loadDetail();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(title: Text(_app.name ?? l10n.appStoreTitle)),
      body: _buildBody(context, theme, spec, l10n),
      bottomNavigationBar: _isLoading
          ? null
          : Material(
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
                    child: SizedBox(
                      width: double.infinity,
                      child: _app.installed == true
                          ? FilledButton.tonalIcon(
                              onPressed: null,
                              icon: const Icon(Icons.check_circle_outline),
                              label: Text(l10n.appStoreInstalled),
                            )
                          : FilledButton.icon(
                              onPressed: _showInstallDialog,
                              icon: const Icon(Icons.download_rounded),
                              label: Text(l10n.appStoreInstall),
                            ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ThemeData theme,
    AdaptiveLayoutSpec spec,
    AppLocalizations l10n,
  ) {
    final hasReadme = _readme != null && _readme!.trim().isNotEmpty;
    final showBlockingError = _error != null && !hasReadme;

    return PartialErrorToastListener(
      errorMessage: showBlockingError ? null : _error,
      hasCachedData: hasReadme,
      onRetry: _retry,
      child: AsyncStatePageBodyWidget(
        isLoading: _isLoading,
        errorMessage: showBlockingError ? _error : null,
        onRetry: _retry,
        loadingWidget: AdaptiveWidthContainer(
          maxWidth: spec.contentMaxWidth,
          child: AppSkeletonList(
            itemCount: 3,
            linesPerCard: 3,
            padding: spec.pagePadding,
          ),
        ),
        child: SingleChildScrollView(
          padding: spec.pagePadding,
          child: AdaptiveWidthContainer(
            maxWidth: spec.contentMaxWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeroCard(context, theme, l10n),
                const SizedBox(height: AppDesignTokens.spacingLg),
                _buildSpecsSection(context, l10n),
                if (_hasLinks) ...[
                  const SizedBox(height: AppDesignTokens.spacingMd),
                  _buildLinksRow(context, l10n),
                ],
                const SizedBox(height: AppDesignTokens.spacingLg),
                SectionCard(
                  title: l10n.appDescription,
                  padding: AppDesignTokens.cardPadding,
                  child: hasReadme
                      ? MarkdownBody(
                          data: _readme!,
                          selectable: true,
                          styleSheet: _markdownStyle(theme),
                        )
                      : Text(
                          _app.description ?? l10n.commonEmpty,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool get _hasLinks =>
      (_app.website != null && _app.website!.trim().isNotEmpty) ||
      (_app.github != null && _app.github!.trim().isNotEmpty);

  Widget _buildHeroCard(
    BuildContext context,
    ThemeData theme,
    AppLocalizations l10n,
  ) {
    final scheme = theme.colorScheme;
    final tags = _app.tagNames.where((t) => t.trim().isNotEmpty).toList();
    final versionText =
        (_app.versions != null && _app.versions!.isNotEmpty)
            ? _app.versions!.first
            : null;
    final desc = (_app.description ?? '').trim();

    return SectionCard(
      padding: AppDesignTokens.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIcon(
                app: _app,
                iconUrl: _app.icon,
                size: 72,
                borderRadius: AppDesignTokens.radiusMd,
              ),
              const SizedBox(width: AppDesignTokens.spacingLg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _app.name ?? '',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppDesignTokens.spacingXs),
                    Wrap(
                      spacing: AppDesignTokens.spacingSm,
                      runSpacing: AppDesignTokens.spacingXs,
                      children: [
                        if (versionText != null)
                          StatusLabelWidget(
                            label: versionText,
                            color: scheme.onPrimaryContainer,
                            backgroundColor: scheme.primaryContainer,
                            radius: AppDesignTokens.radiusSm,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            textStyle: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        if (_app.installed == true)
                          StatusLabelWidget(
                            label: l10n.appStoreInstalled,
                            color: AppDesignTokens.success,
                            backgroundColor: AppDesignTokens.success.withValues(
                              alpha: 0.12,
                            ),
                            radius: 999,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            textStyle: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        if (_app.type != null && _app.type!.isNotEmpty)
                          StatusLabelWidget(
                            label: _app.type!,
                            color: scheme.onSurfaceVariant,
                            backgroundColor: scheme.surfaceContainerHigh,
                            radius: AppDesignTokens.radiusSm,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                          ),
                      ],
                    ),
                    if (desc.isNotEmpty) ...[
                      const SizedBox(height: AppDesignTokens.spacingSm),
                      Text(
                        desc,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (tags.isNotEmpty) ...[
            const SizedBox(height: AppDesignTokens.spacingMd),
            Wrap(
              spacing: AppDesignTokens.spacingSm,
              runSpacing: AppDesignTokens.spacingXs,
              children: [
                for (final tag in tags)
                  StatusLabelWidget(
                    label: tag,
                    color: scheme.onSecondaryContainer,
                    backgroundColor: scheme.secondaryContainer.withValues(
                      alpha: 0.7,
                    ),
                    radius: AppDesignTokens.radiusSm,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSpecsSection(BuildContext context, AppLocalizations l10n) {
    final latestVersion =
        (_app.versions != null && _app.versions!.isNotEmpty)
            ? _app.versions!.first
            : null;
    final memoryValue =
        (_app.memoryRequired != null && _app.memoryRequired! > 0)
            ? formatBytes(_app.memoryRequired!)
            : null;

    return SectionPropertyList(
      title: l10n.appDetailSpecsTitle,
      properties: [
        SectionProperty(
          label: l10n.appDetailKeyLabel,
          value: _app.key,
        ),
        SectionProperty(
          label: l10n.appDetailLatestVersionLabel,
          value: latestVersion,
        ),
        if (_app.architectures != null && _app.architectures!.isNotEmpty)
          SectionProperty(
            label: l10n.appDetailArchLabel,
            value: _app.architectures,
          ),
        if (memoryValue != null)
          SectionProperty(
            label: l10n.appDetailMemoryLabel,
            value: memoryValue,
          ),
        if (_app.gpuSupport != null)
          SectionProperty(
            label: l10n.appDetailGpuLabel,
            value: _app.gpuSupport!
                ? l10n.appDetailSupported
                : l10n.appDetailUnsupported,
          ),
      ],
    );
  }

  Widget _buildLinksRow(BuildContext context, AppLocalizations l10n) {
    return Wrap(
      spacing: AppDesignTokens.spacingSm,
      runSpacing: AppDesignTokens.spacingSm,
      children: [
        if (_app.website != null && _app.website!.trim().isNotEmpty)
          FilledButton.tonalIcon(
            onPressed: () => _launchExternal(_app.website!),
            icon: const Icon(Icons.public_rounded, size: 18),
            label: Text(l10n.appDetailWebsiteLabel),
          ),
        if (_app.github != null && _app.github!.trim().isNotEmpty)
          FilledButton.tonalIcon(
            onPressed: () => _launchExternal(_app.github!),
            icon: const Icon(Icons.code_rounded, size: 18),
            label: Text(l10n.appDetailGithubLabel),
          ),
      ],
    );
  }

  MarkdownStyleSheet _markdownStyle(ThemeData theme) {
    final scheme = theme.colorScheme;
    return MarkdownStyleSheet.fromTheme(theme).copyWith(
      p: theme.textTheme.bodyMedium?.copyWith(height: 1.55),
      h1: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      h2: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      h3: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      code: TextStyle(
        backgroundColor: scheme.surfaceContainerHigh,
        fontFamily: 'monospace',
        fontSize: 13,
      ),
      codeblockDecoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusSm),
      ),
    );
  }
}
