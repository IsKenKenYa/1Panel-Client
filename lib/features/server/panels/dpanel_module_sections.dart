import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/panels/dpanel_adapter.dart';
import 'package:onepanel_client/data/panels/panel_adapter.dart';
import 'package:onepanel_client/data/panels/panel_registry.dart';
import 'package:onepanel_client/features/server/widgets/server_bento_metrics.dart';
import 'package:onepanel_client/features/shell/widgets/server_aware_page_scaffold.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

enum _DPanelTab { containers, images, networks, volumes, compose }

enum _ContainerFilter { all, running, stopped }

/// DPanel 壳层独立容器工作区页面（底部导航与侧栏「容器」入口）。
class DPanelContainersPage extends StatelessWidget {
  const DPanelContainersPage({super.key, required this.server});

  final ApiConfig server;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ServerAwarePageScaffold(
      title: l10n.containerManagement,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: AppDesignTokens.scrollPagePadding(context),
          child: DPanelModuleSections(
            server: server,
            capabilities: const {'containers': PanelAccess.write},
          ),
        ),
      ),
    );
  }
}

class DPanelModuleSections extends StatefulWidget {
  const DPanelModuleSections({
    super.key,
    required this.server,
    required this.capabilities,
  });

  final ApiConfig server;
  final Map<String, PanelAccess> capabilities;

  @override
  State<DPanelModuleSections> createState() => _DPanelModuleSectionsState();
}

class _DPanelModuleSectionsState extends State<DPanelModuleSections> {
  final _searchController = TextEditingController();
  DPanelOverview? _overview;
  List<DPanelContainerSummary> _containers = const [];
  List<DPanelImageSummary> _images = const [];
  List<DPanelNetworkSummary> _networks = const [];
  List<DPanelVolumeSummary> _volumes = const [];
  List<DPanelComposeSummary> _compose = const [];
  _DPanelTab _activeTab = _DPanelTab.containers;
  _ContainerFilter _containerFilter = _ContainerFilter.all;
  String _query = '';
  bool _loading = true;
  String? _error;
  final Set<String> _operatingIds = <String>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<DPanelSession> _resolveSession() async {
    final session = await PanelRegistry.instance.savedSessionFor(widget.server);
    if (session is! DPanelSession) {
      throw StateError('DPanel session unavailable');
    }
    return session;
  }

  Future<T> _safeLoad<T>(Future<T> Function() loader, T fallback) async {
    try {
      return await loader();
    } catch (_) {
      return fallback;
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final session = await _resolveSession();
      final (overview, containers, images, networks, volumes, compose) = await (
        session.loadOverview(),
        session.listContainers(),
        _safeLoad(session.listImages, const <DPanelImageSummary>[]),
        _safeLoad(session.listNetworks, const <DPanelNetworkSummary>[]),
        _safeLoad(session.listVolumes, const <DPanelVolumeSummary>[]),
        _safeLoad(session.listComposeProjects, const <DPanelComposeSummary>[]),
      ).wait;
      if (!mounted) return;
      setState(() {
        _overview = overview;
        _containers = containers;
        _images = images;
        _networks = networks;
        _volumes = volumes;
        _compose = compose;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = ErrorMessageUtils.userFacingMessage(error);
        _loading = false;
      });
    }
  }

  Future<void> _operateContainer(
    DPanelContainerSummary container,
    String operate,
  ) async {
    if (_operatingIds.contains(container.id)) return;
    final l10n = context.l10n;
    if (operate == 'stop' || operate == 'restart') {
      final confirmed = await ConfirmActionSheetWidget.show(
        context,
        title: operate == 'stop' ? l10n.commonStop : l10n.commonRestart,
        message: '${container.name} (${container.image})',
        confirmLabel: operate == 'stop' ? l10n.commonStop : l10n.commonRestart,
        isDestructive: operate == 'stop',
      );
      if (!confirmed || !mounted) return;
    }

    setState(() => _operatingIds.add(container.id));
    try {
      final session = await _resolveSession();
      await session.operateContainer(container.id, operate);
      if (!mounted) return;
      SnackBarUtils.showSuccess(context, l10n.containerOperateSuccess);
      await _load();
    } catch (error) {
      if (!mounted) return;
      SnackBarUtils.showError(
        context,
        l10n.containerOperateFailed(ErrorMessageUtils.userFacingMessage(error)),
      );
    } finally {
      if (mounted) {
        setState(() => _operatingIds.remove(container.id));
      }
    }
  }

  Future<void> _inspectContainer(DPanelContainerSummary container) async {
    try {
      final session = await _resolveSession();
      final detail = await session.getContainerDetail(container.id);
      if (!mounted) return;
      final formatted = const JsonEncoder.withIndent('  ').convert(detail);
      await TextPreviewSheet.show(
        context,
        title: container.name,
        content: formatted,
      );
    } catch (error) {
      if (!mounted) return;
      SnackBarUtils.showError(context, ErrorMessageUtils.userFacingMessage(error));
    }
  }

  List<DPanelContainerSummary> get _filteredContainers {
    final keyword = _query.trim().toLowerCase();
    return _containers.where((c) {
      final statusMatch = switch (_containerFilter) {
        _ContainerFilter.all => true,
        _ContainerFilter.running => c.isRunning,
        _ContainerFilter.stopped => !c.isRunning,
      };
      if (!statusMatch) return false;
      if (keyword.isEmpty) return true;
      return c.name.toLowerCase().contains(keyword) ||
          c.image.toLowerCase().contains(keyword) ||
          c.status.toLowerCase().contains(keyword);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isZh = Localizations.localeOf(context).languageCode == 'zh';
    if (_loading && _overview == null && _containers.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(AppDesignTokens.spacingXl),
          child: CircularProgressIndicator(),
        ),
      );
    }
    if (_error != null && _overview == null && _containers.isEmpty) {
      return ModuleErrorStateWidget(message: _error!, onRetry: _load);
    }

    final overview = _overview;
    final canWriteContainers =
        widget.capabilities['containers'] == PanelAccess.write;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (overview != null) ...[
          SectionPropertyList(
            title: 'DPanel',
            actions: [
              TextButton.icon(
                onPressed: _loading ? null : _load,
                icon: const Icon(Icons.refresh),
                label: Text(l10n.commonRefresh),
              ),
            ],
            properties: [
              SectionProperty(
                label: l10n.commonVersion,
                value: overview.panelVersion == null
                    ? null
                    : '${overview.panelVersion} (${overview.isLite ? 'Lite' : 'Standard'})',
              ),
              SectionProperty(
                label: 'Docker',
                value: overview.dockerVersion,
              ),
              if (overview.operatingSystem != null)
                SectionProperty(
                  label: 'OS',
                  value: overview.operatingSystem,
                ),
              SectionProperty(
                label: l10n.serverModuleContainers,
                value: overview.containerCount == null
                    ? '${_containers.length}'
                    : '${overview.runningCount ?? 0} / ${overview.containerCount}',
              ),
              SectionProperty(
                label: isZh ? '镜像 / 网络 / 卷' : 'Images / Nets / Vols',
                value:
                    '${overview.imagesCount ?? _images.length} / ${_networks.length} / ${_volumes.length}',
              ),
            ],
          ),
          const SizedBox(height: AppDesignTokens.spacingLg),
        ],
        Wrap(
          spacing: AppDesignTokens.spacingSm,
          runSpacing: AppDesignTokens.spacingXs,
          children: [
            ChoiceChip(
              label: Text('${l10n.serverModuleContainers} (${_containers.length})'),
              selected: _activeTab == _DPanelTab.containers,
              onSelected: (_) => setState(() => _activeTab = _DPanelTab.containers),
            ),
            ChoiceChip(
              label: Text('${isZh ? '镜像' : 'Images'} (${_images.length})'),
              selected: _activeTab == _DPanelTab.images,
              onSelected: (_) => setState(() => _activeTab = _DPanelTab.images),
            ),
            ChoiceChip(
              label: Text('${isZh ? '网络' : 'Networks'} (${_networks.length})'),
              selected: _activeTab == _DPanelTab.networks,
              onSelected: (_) => setState(() => _activeTab = _DPanelTab.networks),
            ),
            ChoiceChip(
              label: Text('${isZh ? '存储卷' : 'Volumes'} (${_volumes.length})'),
              selected: _activeTab == _DPanelTab.volumes,
              onSelected: (_) => setState(() => _activeTab = _DPanelTab.volumes),
            ),
            ChoiceChip(
              label: Text('Compose (${_compose.length})'),
              selected: _activeTab == _DPanelTab.compose,
              onSelected: (_) => setState(() => _activeTab = _DPanelTab.compose),
            ),
          ],
        ),
        const SizedBox(height: AppDesignTokens.spacingMd),
        switch (_activeTab) {
          _DPanelTab.containers => _buildContainersSection(
            context,
            canWriteContainers: canWriteContainers,
            isZh: isZh,
          ),
          _DPanelTab.images => _buildImagesSection(context, isZh: isZh),
          _DPanelTab.networks => _buildNetworksSection(context, isZh: isZh),
          _DPanelTab.volumes => _buildVolumesSection(context, isZh: isZh),
          _DPanelTab.compose => _buildComposeSection(context),
        },
      ],
    );
  }

  Widget _buildContainersSection(
    BuildContext context, {
    required bool canWriteContainers,
    required bool isZh,
  }) {
    final l10n = context.l10n;
    final filtered = _filteredContainers;
    return SectionCard(
      title: l10n.serverModuleContainers,
      isBusy: _loading,
      action: _overview == null
          ? TextButton.icon(
              onPressed: _loading ? null : _load,
              icon: const Icon(Icons.refresh),
              label: Text(l10n.commonRefresh),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDesignTokens.spacingLg,
              AppDesignTokens.spacingSm,
              AppDesignTokens.spacingLg,
              AppDesignTokens.spacingSm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: isZh ? '搜索容器名称或镜像' : 'Search container or image',
                    isDense: true,
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: l10n.commonClear,
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          ),
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
                const SizedBox(height: AppDesignTokens.spacingSm),
                Wrap(
                  spacing: AppDesignTokens.spacingSm,
                  children: [
                    FilterChip(
                      label: Text(isZh ? '全部' : 'All'),
                      selected: _containerFilter == _ContainerFilter.all,
                      onSelected: (_) =>
                          setState(() => _containerFilter = _ContainerFilter.all),
                    ),
                    FilterChip(
                      label: Text(isZh ? '运行中' : 'Running'),
                      selected: _containerFilter == _ContainerFilter.running,
                      onSelected: (_) => setState(
                        () => _containerFilter = _ContainerFilter.running,
                      ),
                    ),
                    FilterChip(
                      label: Text(isZh ? '已停止' : 'Stopped'),
                      selected: _containerFilter == _ContainerFilter.stopped,
                      onSelected: (_) => setState(
                        () => _containerFilter = _ContainerFilter.stopped,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (filtered.isEmpty)
            ExpressiveHint(message: l10n.commonEmpty)
          else
            Column(
              children: [
                for (final (index, container) in filtered.indexed) ...[
                  ExpressiveRow(
                    title: container.name,
                    subtitle: container.image,
                    meta: [
                      if (container.state.isNotEmpty) container.state,
                      if (container.status.isNotEmpty) container.status,
                    ],
                    leadingIcon: container.isRunning
                        ? Icons.play_circle_outline
                        : Icons.stop_circle_outlined,
                    onTap: () => _inspectContainer(container),
                    trailing: canWriteContainers
                        ? _buildActions(context, container, isZh: isZh)
                        : null,
                  ),
                  if (index < filtered.length - 1) _rowDivider(context),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildImagesSection(BuildContext context, {required bool isZh}) {
    final l10n = context.l10n;
    return SectionCard(
      title: isZh ? '镜像' : 'Images',
      isBusy: _loading,
      child: _images.isEmpty
          ? ExpressiveHint(message: l10n.commonEmpty)
          : Column(
              children: [
                for (final (index, image) in _images.indexed) ...[
                  ExpressiveRow(
                    title: image.displayName,
                    subtitle: image.id.replaceFirst('sha256:', '').substring(
                      0,
                      image.id.replaceFirst('sha256:', '').length.clamp(0, 12),
                    ),
                    meta: [
                      formatCompactBytes(image.sizeBytes),
                      if (image.containers > 0)
                        isZh
                            ? '${image.containers} 个容器'
                            : '${image.containers} containers',
                    ],
                    leadingIcon: Icons.layers_outlined,
                  ),
                  if (index < _images.length - 1) _rowDivider(context),
                ],
              ],
            ),
    );
  }

  Widget _buildNetworksSection(BuildContext context, {required bool isZh}) {
    final l10n = context.l10n;
    return SectionCard(
      title: isZh ? '网络' : 'Networks',
      isBusy: _loading,
      child: _networks.isEmpty
          ? ExpressiveHint(message: l10n.commonEmpty)
          : Column(
              children: [
                for (final (index, net) in _networks.indexed) ...[
                  ExpressiveRow(
                    title: net.name,
                    subtitle: net.subnet ?? net.scope,
                    meta: [
                      if (net.driver.isNotEmpty) net.driver,
                      if (net.internal) isZh ? '内部网络' : 'internal',
                    ],
                    leadingIcon: Icons.hub_outlined,
                  ),
                  if (index < _networks.length - 1) _rowDivider(context),
                ],
              ],
            ),
    );
  }

  Widget _buildVolumesSection(BuildContext context, {required bool isZh}) {
    final l10n = context.l10n;
    return SectionCard(
      title: isZh ? '存储卷' : 'Volumes',
      isBusy: _loading,
      child: _volumes.isEmpty
          ? ExpressiveHint(message: l10n.commonEmpty)
          : Column(
              children: [
                for (final (index, vol) in _volumes.indexed) ...[
                  ExpressiveRow(
                    title: vol.name,
                    subtitle: vol.mountpoint,
                    meta: [
                      if (vol.driver.isNotEmpty) vol.driver,
                      if (vol.inUse) isZh ? '使用中' : 'in use',
                    ],
                    leadingIcon: Icons.storage_outlined,
                  ),
                  if (index < _volumes.length - 1) _rowDivider(context),
                ],
              ],
            ),
    );
  }

  Widget _buildComposeSection(BuildContext context) {
    final l10n = context.l10n;
    return SectionCard(
      title: 'Compose',
      isBusy: _loading,
      child: _compose.isEmpty
          ? ExpressiveHint(message: l10n.commonEmpty)
          : Column(
              children: [
                for (final (index, item) in _compose.indexed) ...[
                  ExpressiveRow(
                    title: item.displayName,
                    subtitle: item.uris.isNotEmpty ? item.uris.first : item.type,
                    meta: [if (item.status.isNotEmpty) item.status],
                    leadingIcon: Icons.widgets_outlined,
                  ),
                  if (index < _compose.length - 1) _rowDivider(context),
                ],
              ],
            ),
    );
  }

  Widget _rowDivider(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: AppDesignTokens.spacingLg,
      endIndent: AppDesignTokens.spacingLg,
      color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.5),
    );
  }

  Widget _buildActions(
    BuildContext context,
    DPanelContainerSummary container, {
    required bool isZh,
  }) {
    final l10n = context.l10n;
    if (_operatingIds.contains(container.id)) {
      return const SizedBox.square(
        dimension: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }
    return PopupMenuButton<String>(
      tooltip: l10n.commonMore,
      onSelected: (action) {
        if (action == 'inspect') {
          _inspectContainer(container);
        } else {
          _operateContainer(container, action);
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          value: 'inspect',
          child: Text(isZh ? '查看详情' : 'Inspect'),
        ),
        if (!container.isRunning)
          PopupMenuItem(value: 'start', child: Text(l10n.commonStart)),
        if (container.isRunning)
          PopupMenuItem(value: 'stop', child: Text(l10n.commonStop)),
        if (container.isRunning)
          PopupMenuItem(
            value: 'pause',
            child: Text(isZh ? '暂停' : 'Pause'),
          ),
        if (container.isPaused)
          PopupMenuItem(
            value: 'unpause',
            child: Text(isZh ? '恢复' : 'Unpause'),
          ),
        PopupMenuItem(value: 'restart', child: Text(l10n.commonRestart)),
      ],
    );
  }
}
