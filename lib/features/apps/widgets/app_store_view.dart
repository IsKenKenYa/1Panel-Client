import 'package:flutter/material.dart';
import 'package:onepanel_client/config/app_router.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/app_models.dart';
import 'package:onepanel_client/features/apps/providers/app_store_provider.dart';
import 'package:onepanel_client/features/apps/widgets/app_icon.dart';
import 'package:onepanel_client/shared/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

import 'app_install_dialog.dart';

class AppStoreView extends StatefulWidget {
  const AppStoreView({super.key});

  @override
  State<AppStoreView> createState() => _AppStoreViewState();
}

class _AppStoreViewState extends State<AppStoreView> {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _selectedTags = {};
  static const List<String> _fallbackTags = [
    'WebSite',
    'Database',
    'Runtime',
    'Tool',
    'Docker',
    'CI/CD',
    'Monitoring',
  ];

  String _tagLabel(String key, AppLocalizations l10n) {
    switch (key) {
      case 'WebSite':
        return l10n.appStoreTagWebsite;
      case 'Database':
        return l10n.appStoreTagDatabase;
      case 'Runtime':
        return l10n.appStoreTagRuntime;
      case 'Tool':
        return l10n.appStoreTagTool;
      case 'Docker':
        return l10n.appStoreTagDocker;
      case 'CI/CD':
        return l10n.appStoreTagCICD;
      case 'Monitoring':
        return l10n.appStoreTagMonitoring;
      default:
        return key;
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AppStoreProvider>().loadTags();
      _loadApps(refresh: true);
    });
  }

  Future<void> _loadApps({
    bool refresh = false,
    bool forceRefresh = false,
  }) async {
    if (!mounted) return;
    final query = _searchController.text.trim();
    await context.read<AppStoreProvider>().loadApps(
          refresh: refresh,
          forceRefresh: forceRefresh,
          name: query.isEmpty ? null : query,
          tags: _selectedTags.isEmpty ? null : _selectedTags.toList(),
        );
  }

  Future<void> _syncApps() async {
    final l10n = context.l10n;
    final provider = context.read<AppStoreProvider>();
    try {
      await provider.syncApps();
      if (!mounted) return;
      SnackBarUtils.showSuccess(context, l10n.appStoreSyncSuccess);
      await Future.wait([provider.loadTags(), _loadApps(refresh: true)]);
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(
          context,
          '${l10n.appStoreSyncFailed}: ${ErrorMessageUtils.userFacingMessage(e)}',
        );
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int _columnCount(double width) {
    if (width >= 1040) return 3;
    if (width >= 640) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);
    final provider = context.watch<AppStoreProvider>();
    final tagEntries = provider.tags.isNotEmpty
        ? provider.tags.map((t) => (key: t.key, label: t.name)).toList()
        : _fallbackTags
            .map((key) => (key: key, label: _tagLabel(key, l10n)))
            .toList();

    return Column(
      children: [
        AdaptiveWidthContainer(
          maxWidth: spec.contentMaxWidth,
          padding: EdgeInsets.fromLTRB(
            spec.pagePadding.left,
            AppDesignTokens.spacingXs,
            spec.pagePadding.right,
            AppDesignTokens.spacingSm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: ModuleSearchField(
                      controller: _searchController,
                      hintText: l10n.appStoreSearchHint,
                      onSubmitted: (_) => _loadApps(refresh: true),
                      onChanged: (value) {
                        setState(() {});
                        if (value.isEmpty) {
                          _loadApps(refresh: true);
                        }
                      },
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: l10n.commonClear,
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                                _loadApps(refresh: true);
                              },
                            ),
                    ),
                  ),
                  const SizedBox(width: AppDesignTokens.spacingSm),
                  IconButton.filledTonal(
                    tooltip: l10n.appStoreSync,
                    onPressed: provider.isLoading ? null : _syncApps,
                    icon: const Icon(Icons.sync_rounded),
                  ),
                ],
              ),
              const SizedBox(height: AppDesignTokens.spacingSm),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: AppDesignTokens.spacingSm),
                      child: FilterChip(
                        label: Text(l10n.appStoreAllCategories),
                        selected: _selectedTags.isEmpty,
                        onSelected: (_) {
                          if (_selectedTags.isEmpty) return;
                          setState(_selectedTags.clear);
                          _loadApps(refresh: true);
                        },
                      ),
                    ),
                    for (final tag in tagEntries)
                      Padding(
                        padding: const EdgeInsets.only(
                          right: AppDesignTokens.spacingSm,
                        ),
                        child: FilterChip(
                          label: Text(tag.label),
                          selected: _selectedTags.contains(tag.key),
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _selectedTags.add(tag.key);
                              } else {
                                _selectedTags.remove(tag.key);
                              }
                            });
                            _loadApps(refresh: true);
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _buildBody(context, provider, spec, l10n),
        ),
      ],
    );
  }

  Widget _buildBody(
    BuildContext context,
    AppStoreProvider provider,
    AdaptiveLayoutSpec spec,
    AppLocalizations l10n,
  ) {
    if (provider.isLoading && provider.apps.isEmpty) {
      return AdaptiveWidthContainer(
        maxWidth: spec.contentMaxWidth,
        child: AppSkeletonList(
          itemCount: 5,
          linesPerCard: 2,
          padding: spec.pagePadding + shellListBottomPadding(context),
        ),
      );
    }

    if (provider.error != null && provider.apps.isEmpty) {
      return ModuleErrorStateWidget(
        message: provider.error,
        onRetry: () => _loadApps(refresh: true, forceRefresh: true),
      );
    }

    if (provider.apps.isEmpty) {
      return ModuleEmptyStateWidget(
        icon: Icons.storefront_outlined,
        title: l10n.commonEmpty,
        actions: [
          FilledButton.tonalIcon(
            onPressed: () => _loadApps(refresh: true, forceRefresh: true),
            icon: const Icon(Icons.refresh_outlined),
            label: Text(l10n.commonRefresh),
          ),
        ],
      );
    }

    const gap = AppDesignTokens.spacingMd;
    final bottomPadding =
        AppDesignTokens.spacingXl + shellListBottomPadding(context).bottom;

    return PartialErrorToastListener(
      errorMessage: provider.error,
      hasCachedData: provider.apps.isNotEmpty,
      onRetry: () => _loadApps(refresh: true, forceRefresh: true),
      child: NotificationListener<ScrollNotification>(
        onNotification: (scrollInfo) {
          if (scrollInfo.metrics.pixels >=
                  scrollInfo.metrics.maxScrollExtent - 200 &&
              !provider.isLoading &&
              provider.hasMore) {
            _loadApps(refresh: false);
          }
          return false;
        },
        child: RefreshIndicator(
          onRefresh: () => _loadApps(refresh: true, forceRefresh: true),
          child: AdaptiveWidthContainer(
            maxWidth: spec.contentMaxWidth,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final columns = _columnCount(constraints.maxWidth);
                final rowCount = (provider.apps.length + columns - 1) ~/ columns;
                final totalItems = rowCount + (provider.hasMore ? 1 : 0);

                return ListView.builder(
                  padding: EdgeInsets.fromLTRB(
                    spec.pagePadding.left,
                    AppDesignTokens.spacingXs,
                    spec.pagePadding.right,
                    bottomPadding,
                  ),
                  itemCount: totalItems,
                  itemBuilder: (context, rowIndex) {
                    if (rowIndex == rowCount) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: AppDesignTokens.spacingMd,
                        ),
                        child: AppSkeletonCard(lines: 2),
                      );
                    }
                    final start = rowIndex * columns;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: gap),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var col = 0; col < columns; col++) ...[
                            if (col > 0) const SizedBox(width: gap),
                            Expanded(
                              child: start + col < provider.apps.length
                                  ? _buildAppCard(
                                      context,
                                      provider.apps[start + col],
                                      l10n,
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAppCard(
    BuildContext context,
    AppItem app,
    AppLocalizations l10n,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final isInstalled = app.installed == true;
    final tags = app.tagNames.where((t) => t.trim().isNotEmpty).take(3).toList();

    return AppCard(
      title: app.name ?? '',
      leading: AppIcon(
        app: app,
        iconUrl: app.icon,
        size: 46,
        borderRadius: AppDesignTokens.radiusMd,
      ),
      subtitle: (app.description ?? '').trim().isEmpty
          ? null
          : Text(
              app.description!.trim(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
      onTap: () {
        Navigator.pushNamed(context, AppRoutes.appDetail, arguments: app);
      },
      trailing: isInstalled
          ? StatusLabelWidget(
              label: l10n.appStoreInstalled,
              color: AppDesignTokens.success,
              backgroundColor: AppDesignTokens.success.withValues(alpha: 0.12),
              radius: 999,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              textStyle: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            )
          : FilledButton.tonal(
              onPressed: () => _showInstallDialog(context, app),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDesignTokens.spacingMd,
                ),
              ),
              child: Text(l10n.appStoreInstall),
            ),
      child: tags.isEmpty && (app.versions == null || app.versions!.isEmpty)
          ? null
          : Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (app.versions != null && app.versions!.isNotEmpty)
                  _AppMetaPill(
                    label: app.versions!.first,
                    backgroundColor: scheme.primaryContainer.withValues(
                      alpha: 0.6,
                    ),
                    foregroundColor: scheme.onPrimaryContainer,
                  ),
                for (final tag in tags)
                  _AppMetaPill(
                    label: tag,
                    backgroundColor: scheme.surfaceContainerHigh,
                    foregroundColor: scheme.onSurfaceVariant,
                  ),
              ],
            ),
    );
  }

  Future<void> _showInstallDialog(BuildContext context, AppItem app) async {
    final provider = this.context.read<AppStoreProvider>();
    final result = await showAdaptiveFormPanel<bool>(
      context,
      builder: (context) => AppInstallDialog(app: app),
    );

    if (!mounted || !context.mounted) return;

    if (provider.error != null) {
      SnackBarUtils.showError(context, provider.error!);
    }

    if (result == true) {
      _loadApps(refresh: true);
    }
  }
}

class _AppMetaPill extends StatelessWidget {
  const _AppMetaPill({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusSm),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: foregroundColor,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
      ),
    );
  }
}
