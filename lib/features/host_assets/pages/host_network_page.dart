import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/host_network_models.dart';
import 'package:onepanel_client/features/host_assets/providers/host_network_provider.dart';
import 'package:onepanel_client/shared/shell/widgets/server_aware_page_scaffold.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

/// 主机网络管理页（1Panel v2.6.1 `/hosts/network`）。
///
/// 展示网卡地址与路由表，支持新增/移除地址与路由以及单条/批量可达性检测。
class HostNetworkPage extends StatefulWidget {
  const HostNetworkPage({super.key});

  @override
  State<HostNetworkPage> createState() => _HostNetworkPageState();
}

class _HostNetworkPageState extends State<HostNetworkPage> {
  bool _showTopology = true;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<HostNetworkProvider>().load();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<HostNetworkInterface> _filteredInterfaces(HostNetworkProvider provider) {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return provider.interfaces;
    return provider.interfaces.where((iface) {
      if (iface.name.toLowerCase().contains(query) ||
          iface.mac.toLowerCase().contains(query) ||
          iface.backend.toLowerCase().contains(query)) {
        return true;
      }
      if (iface.addresses
          .any((addr) => addr.address.toLowerCase().contains(query))) {
        return true;
      }
      return provider.routes.any(
        (route) =>
            route.interfaceName == iface.name &&
            (route.destination.toLowerCase().contains(query) ||
                route.gateway.toLowerCase().contains(query)),
      );
    }).toList(growable: false);
  }

  List<HostNetworkRoute> _filteredRoutes(HostNetworkProvider provider) {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return provider.routes;
    return provider.routes.where((route) {
      return route.destination.toLowerCase().contains(query) ||
          route.gateway.toLowerCase().contains(query) ||
          route.interfaceName.toLowerCase().contains(query) ||
          route.family.toLowerCase().contains(query);
    }).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);

    return Consumer<HostNetworkProvider>(
      builder: (context, provider, _) {
        final filteredIfaces = _filteredInterfaces(provider);
        final filteredRoutes = _filteredRoutes(provider);
        return ServerAwarePageScaffold(
          title: l10n.hostNetworkTitle,
          onServerChanged: () => provider.load(),
          actions: <Widget>[
            IconButton(
              tooltip: l10n.hostNetworkBatchCheck,
              onPressed: provider.isCheckingRoutes || provider.routes.isEmpty
                  ? null
                  : () => _checkAllRoutes(provider),
              icon: provider.isCheckingRoutes
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.network_check_outlined),
            ),
            IconButton(
              tooltip: l10n.commonRefresh,
              onPressed: provider.isLoading ? null : () => provider.load(),
              icon: const Icon(Icons.refresh_outlined),
            ),
          ],
          body: AsyncStatePageBodyWidget(
            isLoading: provider.isLoading,
            isEmpty: provider.isEmpty,
            errorMessage: provider.errorMessage,
            onRetry: () => provider.load(),
            emptyIcon: Icons.lan_outlined,
            emptyTitle: l10n.commonEmpty,
            child: RefreshIndicator(
              onRefresh: () => provider.load(),
              child: AdaptiveWidthContainer(
                maxWidth: spec.contentMaxWidth,
                child: ListView(
                  padding: AppDesignTokens.scrollPagePadding(context),
                  children: <Widget>[
                    _buildPersistenceBanner(context, provider.persistence),
                    const SizedBox(height: AppDesignTokens.spacingMd),
                    _buildViewControls(context, provider),
                    if (_hasAnyRouteCheck(provider)) ...<Widget>[
                      const SizedBox(height: AppDesignTokens.spacingSm),
                      _buildRouteCheckSummary(context, provider),
                    ],
                    const SizedBox(height: AppDesignTokens.spacingLg),
                    if (_showTopology)
                      _buildTopologySection(
                        context,
                        provider,
                        filteredIfaces,
                        filteredRoutes,
                      )
                    else ...<Widget>[
                      _buildInterfacesSection(
                        context,
                        provider,
                        filteredIfaces,
                      ),
                      const SizedBox(height: AppDesignTokens.spacingLg),
                      _buildRoutesSection(context, provider, filteredRoutes),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  bool _hasAnyRouteCheck(HostNetworkProvider provider) {
    return provider.routes.any((route) => provider.checkResultFor(route) != null);
  }

  Widget _buildViewControls(
    BuildContext context,
    HostNetworkProvider provider,
  ) {
    final l10n = context.l10n;
    return Wrap(
      spacing: AppDesignTokens.spacingSm,
      runSpacing: AppDesignTokens.spacingSm,
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.spaceBetween,
      children: <Widget>[
        SegmentedButton<bool>(
          segments: <ButtonSegment<bool>>[
            ButtonSegment<bool>(
              value: true,
              icon: const Icon(Icons.account_tree_outlined, size: 18),
              label: Text(l10n.hostNetworkTopologyView),
            ),
            ButtonSegment<bool>(
              value: false,
              icon: const Icon(Icons.view_list_outlined, size: 18),
              label: Text(l10n.hostNetworkListView),
            ),
          ],
          selected: <bool>{_showTopology},
          onSelectionChanged: (selection) {
            setState(() => _showTopology = selection.first);
          },
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 200, maxWidth: 320),
          child: TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _searchQuery = value),
            decoration: InputDecoration(
              isDense: true,
              prefixIcon: const Icon(Icons.search_outlined, size: 20),
              hintText: l10n.hostNetworkTopologySearchHint,
              suffixIcon: _searchQuery.isEmpty
                  ? null
                  : IconButton(
                      tooltip: l10n.commonClear,
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
            ),
          ),
        ),
        FilledButton.tonalIcon(
          onPressed: provider.isMutating
              ? null
              : () => _showAddRouteDialog(provider),
          icon: const Icon(Icons.add_outlined, size: 18),
          label: Text(l10n.hostNetworkAddRoute),
        ),
      ],
    );
  }

  Widget _buildRouteCheckSummary(
    BuildContext context,
    HostNetworkProvider provider,
  ) {
    var reachable = 0;
    var unreachable = 0;
    var skipped = 0;
    var failed = 0;
    for (final route in provider.routes) {
      final result = provider.checkResultFor(route);
      if (result == null) continue;
      if (result.skipped) {
        skipped++;
      } else if (result.failed) {
        failed++;
      } else if (result.reachable) {
        reachable++;
      } else {
        unreachable++;
      }
    }
    return Wrap(
      spacing: AppDesignTokens.spacingXs,
      runSpacing: AppDesignTokens.spacingXs,
      children: <Widget>[
        Chip(
          avatar: const Icon(
            Icons.network_check_outlined,
            size: 16,
            color: AppDesignTokens.success,
          ),
          label: Text(
            context.l10n.hostNetworkBatchCheckSummary(
              reachable,
              unreachable,
              skipped,
              failed,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStateBadges(
    BuildContext context, {
    required bool managed,
    required bool applied,
    required bool editable,
    required bool readOnly,
  }) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final managedLabel = managed
        ? (applied
            ? l10n.hostNetworkStatusManagedApplied
            : l10n.hostNetworkStatusManagedPending)
        : l10n.hostNetworkStatusReadOnly;
    final managedColor = managed
        ? (applied ? AppDesignTokens.success : AppDesignTokens.warning)
        : scheme.outline;
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: <Widget>[
        StatusLabelWidget(
          label: managedLabel,
          color: managedColor,
          backgroundColor: managedColor.withValues(alpha: 0.12),
          radius: 999,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        ),
        if (editable && !readOnly)
          StatusLabelWidget(
            label: l10n.hostNetworkStatusEditable,
            color: AppDesignTokens.accentBlue,
            backgroundColor: AppDesignTokens.accentBlue.withValues(alpha: 0.12),
            radius: 999,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          ),
      ],
    );
  }

  Widget _buildTopologySection(
    BuildContext context,
    HostNetworkProvider provider,
    List<HostNetworkInterface> interfaces,
    List<HostNetworkRoute> routes,
  ) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    if (interfaces.isEmpty && routes.isEmpty) {
      return SectionCard(
        title: l10n.hostNetworkTopologyView,
        padding: AppDesignTokens.cardPadding,
        child: Text(l10n.hostNetworkTopologyEmpty),
      );
    }

    final orphanRoutes = routes
        .where(
          (r) => !interfaces.any((iface) => iface.name == r.interfaceName),
        )
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final iface in interfaces) ...<Widget>[
          _TopologyChainCard(
            iface: iface,
            routes: routes
                .where((r) => r.interfaceName == iface.name)
                .toList(growable: false),
            provider: provider,
            buildBadges: ({
              required bool managed,
              required bool applied,
              required bool editable,
              required bool readOnly,
            }) =>
                _buildStateBadges(
              context,
              managed: managed,
              applied: applied,
              editable: editable,
              readOnly: readOnly,
            ),
            onAddAddress: () => _showAddAddressDialog(provider, iface.name),
            onDeleteAddress: (addr) => _confirmDeleteAddress(
              provider,
              iface.name,
              addr.address,
            ),
            onCheckRoute: (route) => _checkSingleRoute(provider, route),
            onDeleteRoute: (route) => _confirmDeleteRoute(provider, route),
          ),
          const SizedBox(height: AppDesignTokens.spacingMd),
        ],
        if (orphanRoutes.isNotEmpty)
          SectionCard(
            title: l10n.hostNetworkRoutesTitle(orphanRoutes.length),
            padding: AppDesignTokens.cardPadding,
            child: Column(
              children: <Widget>[
                for (var i = 0; i < orphanRoutes.length; i++) ...<Widget>[
                  if (i > 0) const Divider(height: 16),
                  _buildRouteTile(context, provider, orphanRoutes[i], scheme),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildPersistenceBanner(
    BuildContext context,
    HostNetworkPersistence persistence,
  ) {
    final l10n = context.l10n;
    final color = persistence.supported
        ? AppDesignTokens.success
        : AppDesignTokens.warning;
    final title = persistence.supported
        ? (persistence.os.isNotEmpty
            ? l10n.hostNetworkPersistenceSupported(persistence.os)
            : l10n.hostNetworkPersistenceSupportedGeneric)
        : l10n.hostNetworkPersistenceLimited;
    final detail = persistence.reason.isNotEmpty
        ? persistence.reason
        : (persistence.supported
            ? l10n.hostNetworkPersistenceDetailSupported
            : l10n.hostNetworkPersistenceDetailLimited);
    return SectionCard(
      title: l10n.hostNetworkPersistenceTitle,
      padding: AppDesignTokens.cardPadding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            persistence.supported
                ? Icons.verified_outlined
                : Icons.info_outline,
            color: color,
          ),
          const SizedBox(width: AppDesignTokens.spacingSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 4),
                Text(detail, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInterfacesSection(
    BuildContext context,
    HostNetworkProvider provider,
    List<HostNetworkInterface> interfaces,
  ) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return SectionCard(
      title: l10n.hostNetworkInterfacesTitle(interfaces.length),
      padding: AppDesignTokens.cardPadding,
      child: interfaces.isEmpty
          ? Text(l10n.commonEmpty)
          : Column(
              children: <Widget>[
                for (var i = 0; i < interfaces.length; i++) ...<Widget>[
                  if (i > 0) const Divider(height: 24),
                  _buildInterfaceItem(
                    context,
                    provider,
                    interfaces[i],
                    scheme,
                  ),
                ],
              ],
            ),
    );
  }

  Widget _buildInterfaceItem(
    BuildContext context,
    HostNetworkProvider provider,
    HostNetworkInterface iface,
    ColorScheme scheme,
  ) {
    final l10n = context.l10n;
    final isUp = iface.state.toLowerCase() == 'up' ||
        iface.linkState.toLowerCase() == 'up';
    final stateColor = isUp ? AppDesignTokens.success : AppDesignTokens.warning;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                iface.name,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            StatusLabelWidget(
              label: iface.state.isNotEmpty ? iface.state : iface.linkState,
              color: stateColor,
              backgroundColor: stateColor.withValues(alpha: 0.12),
              radius: 999,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            ),
            const SizedBox(width: 4),
            IconButton(
              tooltip: l10n.hostNetworkAddAddress(iface.name),
              onPressed: provider.isMutating
                  ? null
                  : () => _showAddAddressDialog(provider, iface.name),
              icon: const Icon(Icons.add_circle_outline),
            ),
          ],
        ),
        Text(
          'MAC: ${iface.mac.isEmpty ? '-' : iface.mac} · MTU: ${iface.mtu}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (iface.addresses.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppDesignTokens.spacingSm),
          for (final addr in iface.addresses)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          addr.address,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        Text(
                          '${addr.family} · ${addr.scope}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 4),
                        _buildStateBadges(
                          context,
                          managed: addr.managed,
                          applied: addr.applied,
                          editable: addr.editable,
                          readOnly: !addr.editable,
                        ),
                      ],
                    ),
                  ),
                  if (addr.editable)
                    IconButton(
                      tooltip: '${l10n.commonDelete} ${addr.address}',
                      onPressed: provider.isMutating
                          ? null
                          : () => _confirmDeleteAddress(
                                provider,
                                iface.name,
                                addr.address,
                              ),
                      icon: Icon(Icons.delete_outline, color: scheme.error),
                    ),
                ],
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildRoutesSection(
    BuildContext context,
    HostNetworkProvider provider,
    List<HostNetworkRoute> routes,
  ) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return SectionCard(
      title: l10n.hostNetworkRoutesTitle(routes.length),
      padding: AppDesignTokens.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (routes.isEmpty)
            Text(l10n.commonEmpty)
          else
            for (var i = 0; i < routes.length; i++) ...<Widget>[
              if (i > 0) const Divider(height: 16),
              _buildRouteTile(
                context,
                provider,
                routes[i],
                scheme,
              ),
            ],
        ],
      ),
    );
  }

  Widget _buildRouteTile(
    BuildContext context,
    HostNetworkProvider provider,
    HostNetworkRoute route,
    ColorScheme scheme,
  ) {
    final l10n = context.l10n;
    final check = provider.checkResultFor(route);
    final checkLabel = check == null
        ? null
        : check.skipped
            ? l10n.hostNetworkSkipped
            : check.failed
                ? l10n.hostNetworkCheckFailed
                : check.reachable
                    ? l10n.hostNetworkReachable
                    : l10n.hostNetworkUnreachable;
    final checkColor = check == null
        ? scheme.outline
        : check.reachable
            ? AppDesignTokens.success
            : check.skipped
                ? AppDesignTokens.warning
                : scheme.error;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${route.destination} (${route.family})',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                Text(
                  '${l10n.hostNetworkGatewayLabel}: ${route.gateway.isEmpty ? '-' : route.gateway}'
                  ' · ${l10n.hostNetworkInterfaceLabel}: ${route.interfaceName.isEmpty ? '-' : route.interfaceName}'
                  ' · Metric: ${route.metric}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 4),
                _buildStateBadges(
                  context,
                  managed: route.managed,
                  applied: route.applied,
                  editable: route.editable,
                  readOnly: route.readOnly,
                ),
                if (checkLabel != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: StatusLabelWidget(
                      label: check!.message.isNotEmpty
                          ? '$checkLabel · ${check.message}'
                          : checkLabel,
                      color: checkColor,
                      backgroundColor: checkColor.withValues(alpha: 0.12),
                      radius: 999,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              IconButton(
                tooltip: l10n.hostNetworkCheckRoute(route.destination),
                onPressed: provider.isCheckingRoutes
                    ? null
                    : () => _checkSingleRoute(provider, route),
                icon: const Icon(Icons.network_check_outlined),
              ),
              if (route.editable &&
                  !route.readOnly &&
                  route.interfaceName.trim().isNotEmpty)
                IconButton(
                  tooltip: '${l10n.commonDelete} ${route.destination}',
                  onPressed: provider.isMutating
                      ? null
                      : () => _confirmDeleteRoute(provider, route),
                  icon: Icon(Icons.delete_outline, color: scheme.error),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _checkSingleRoute(
    HostNetworkProvider provider,
    HostNetworkRoute route,
  ) async {
    final result = await provider.checkRoute(route);
    if (!mounted) return;
    final l10n = context.l10n;
    if (result == null) {
      SnackBarUtils.showError(
        context,
        provider.errorMessage ?? l10n.hostNetworkCheckFailed,
      );
      return;
    }
    final text = result.reachable
        ? l10n.hostNetworkReachable
        : l10n.hostNetworkUnreachable;
    if (result.reachable) {
      SnackBarUtils.showSuccess(
        context,
        result.message.isNotEmpty ? '$text: ${result.message}' : text,
      );
    } else {
      SnackBarUtils.showInfo(
        context,
        result.message.isNotEmpty ? '$text: ${result.message}' : text,
      );
    }
  }

  Future<void> _checkAllRoutes(HostNetworkProvider provider) async {
    final ok = await provider.checkAllRoutes();
    if (!mounted) return;
    final l10n = context.l10n;
    if (ok) {
      SnackBarUtils.showSuccess(context, l10n.hostNetworkBatchCheckDone);
    } else {
      SnackBarUtils.showError(
        context,
        provider.errorMessage ?? l10n.hostNetworkBatchCheckFailed,
      );
    }
  }

  Future<void> _showAddAddressDialog(
    HostNetworkProvider provider,
    String interfaceName,
  ) async {
    final l10n = context.l10n;
    final addressController = TextEditingController();
    final confirmController = TextEditingController();
    try {
      final result = await showAdaptiveFormPanel<HostNetworkAddressChange>(
        context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setModalState) {
            final matches = confirmController.text.trim() == interfaceName;
            final addressReady = addressController.text.trim().isNotEmpty;
            return AppFormPanel(
              title: l10n.hostNetworkAddAddressTitle(interfaceName),
              confirmLabel: l10n.commonSave,
              onConfirm: () async {
                if (!addressReady) {
                  SnackBarUtils.showInfo(
                    dialogContext,
                    l10n.hostNetworkAddressRequired,
                  );
                  return;
                }
                if (!matches) {
                  SnackBarUtils.showInfo(
                    dialogContext,
                    l10n.hostNetworkRouteConfirmMismatch(interfaceName),
                  );
                  return;
                }
                Navigator.of(dialogContext).pop(
                  HostNetworkAddressChange(
                    interfaceName: interfaceName,
                    address: addressController.text.trim(),
                    confirmation: confirmController.text.trim(),
                  ),
                );
              },
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _buildRiskWarningBox(dialogContext, provider.persistence),
                  const SizedBox(height: AppDesignTokens.spacingMd),
                  TextField(
                    controller: addressController,
                    onChanged: (_) => setModalState(() {}),
                    decoration: InputDecoration(
                      labelText: l10n.hostNetworkCidrLabel,
                    ),
                  ),
                  const SizedBox(height: AppDesignTokens.spacingMd),
                  _buildConfirmationField(
                    dialogContext,
                    controller: confirmController,
                    expectedName: interfaceName,
                    onChanged: () => setModalState(() {}),
                  ),
                ],
              ),
            );
          },
        ),
      );
      if (result == null || !mounted) return;
      final ok = await provider.addAddress(result);
      if (!mounted) return;
      if (ok) {
        SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
      } else {
        SnackBarUtils.showError(
          context,
          provider.errorMessage ?? l10n.commonSaveFailed,
        );
      }
    } finally {
      addressController.dispose();
      confirmController.dispose();
    }
  }

  Widget _buildRiskWarningBox(
    BuildContext context,
    HostNetworkPersistence persistence,
  ) {
    final l10n = context.l10n;
    final osText = persistence.supported
        ? (persistence.os.isNotEmpty
            ? l10n.hostNetworkPersistenceSupported(persistence.os)
            : l10n.hostNetworkPersistenceSupportedGeneric)
        : l10n.hostNetworkPersistenceLimited;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppDesignTokens.warning.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusMd),
        border: Border.all(
          color: AppDesignTokens.warning.withValues(alpha: 0.4),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDesignTokens.spacingSm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Icon(
              Icons.warning_amber_rounded,
              color: AppDesignTokens.warning,
              size: 20,
            ),
            const SizedBox(width: AppDesignTokens.spacingSm),
            Expanded(
              child: Text(
                '${l10n.hostNetworkRiskWarning}\n$osText',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConfirmationField(
    BuildContext context, {
    required TextEditingController controller,
    required String expectedName,
    required VoidCallback onChanged,
  }) {
    final l10n = context.l10n;
    return TextField(
      controller: controller,
      onChanged: (_) => onChanged(),
      autocorrect: false,
      enableSuggestions: false,
      decoration: InputDecoration(
        labelText: expectedName.isNotEmpty
            ? l10n.hostNetworkConfirmInterfaceLabel(expectedName)
            : l10n.hostNetworkConfirmInterfaceGenericLabel,
        suffixIcon: expectedName.isEmpty
            ? null
            : TextButton(
                onPressed: () {
                  controller.text = expectedName;
                  controller.selection = TextSelection.collapsed(
                    offset: expectedName.length,
                  );
                  onChanged();
                },
                child: Text(l10n.hostNetworkAutoFill),
              ),
      ),
    );
  }

  Future<void> _confirmDeleteAddress(
    HostNetworkProvider provider,
    String interfaceName,
    String address,
  ) async {
    final l10n = context.l10n;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.commonDelete,
      message: l10n.hostNetworkDeleteAddressConfirm(address, interfaceName),
      confirmLabel: l10n.commonDelete,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    final ok = await provider.deleteAddress(
      HostNetworkAddressChange(
        interfaceName: interfaceName,
        address: address,
        confirmation: interfaceName,
      ),
    );
    if (!mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, l10n.commonDeleted);
    } else {
      SnackBarUtils.showError(
        context,
        provider.errorMessage ?? l10n.commonDeleteFailed,
      );
    }
  }

  Future<void> _showAddRouteDialog(HostNetworkProvider provider) async {
    final l10n = context.l10n;
    final destController = TextEditingController();
    final gatewayController = TextEditingController();
    final defaultIface =
        provider.interfaces.isNotEmpty ? provider.interfaces.first.name : '';
    final ifaceController = TextEditingController(text: defaultIface);
    final metricController = TextEditingController(text: '0');
    final confirmController = TextEditingController();
    var family = 'IPv4';
    try {
      final result = await showAdaptiveFormPanel<HostNetworkRouteChange>(
        context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setModalState) {
            final ifaceName = ifaceController.text.trim();
            final destReady = destController.text.trim().isNotEmpty;
            final matches =
                ifaceName.isNotEmpty && confirmController.text.trim() == ifaceName;
            return AppFormPanel(
              title: l10n.hostNetworkAddRoute,
              confirmLabel: l10n.commonSave,
              onConfirm: () async {
                if (!destReady || ifaceName.isEmpty) {
                  SnackBarUtils.showInfo(
                    dialogContext,
                    l10n.hostNetworkRouteRequired,
                  );
                  return;
                }
                if (!matches) {
                  SnackBarUtils.showInfo(
                    dialogContext,
                    l10n.hostNetworkRouteConfirmMismatch(ifaceName),
                  );
                  return;
                }
                Navigator.of(dialogContext).pop(
                  HostNetworkRouteChange(
                    route: HostNetworkRoute(
                      destination: destController.text.trim(),
                      gateway: gatewayController.text.trim(),
                      interfaceName: ifaceName,
                      metric:
                          int.tryParse(metricController.text.trim()) ?? 0,
                      family: family,
                    ),
                    confirmation: confirmController.text.trim(),
                  ),
                );
              },
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _buildRiskWarningBox(dialogContext, provider.persistence),
                  const SizedBox(height: AppDesignTokens.spacingMd),
                  SegmentedButton<String>(
                    segments: const <ButtonSegment<String>>[
                      ButtonSegment<String>(value: 'IPv4', label: Text('IPv4')),
                      ButtonSegment<String>(value: 'IPv6', label: Text('IPv6')),
                    ],
                    selected: <String>{family},
                    onSelectionChanged: (selection) {
                      setModalState(() => family = selection.first);
                    },
                  ),
                  const SizedBox(height: AppDesignTokens.spacingMd),
                  TextField(
                    controller: destController,
                    onChanged: (_) => setModalState(() {}),
                    decoration: InputDecoration(
                      labelText: l10n.hostNetworkDestinationLabel,
                    ),
                  ),
                  const SizedBox(height: AppDesignTokens.spacingMd),
                  TextField(
                    controller: gatewayController,
                    decoration: InputDecoration(
                      labelText: l10n.hostNetworkGatewayLabel,
                    ),
                  ),
                  const SizedBox(height: AppDesignTokens.spacingMd),
                  TextField(
                    controller: ifaceController,
                    decoration: InputDecoration(
                      labelText: l10n.hostNetworkInterfaceLabel,
                    ),
                    onChanged: (_) => setModalState(() {}),
                  ),
                  const SizedBox(height: AppDesignTokens.spacingMd),
                  TextField(
                    controller: metricController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Metric',
                    ),
                  ),
                  const SizedBox(height: AppDesignTokens.spacingMd),
                  _buildConfirmationField(
                    dialogContext,
                    controller: confirmController,
                    expectedName: ifaceName,
                    onChanged: () => setModalState(() {}),
                  ),
                ],
              ),
            );
          },
        ),
      );
      if (result == null || !mounted) return;
      final ok = await provider.addRoute(result);
      if (!mounted) return;
      if (ok) {
        SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
      } else {
        SnackBarUtils.showError(
          context,
          provider.errorMessage ?? l10n.commonSaveFailed,
        );
      }
    } finally {
      destController.dispose();
      gatewayController.dispose();
      ifaceController.dispose();
      metricController.dispose();
      confirmController.dispose();
    }
  }

  Future<void> _confirmDeleteRoute(
    HostNetworkProvider provider,
    HostNetworkRoute route,
  ) async {
    final l10n = context.l10n;
    final ifaceName = route.interfaceName.trim();
    if (ifaceName.isEmpty) {
      SnackBarUtils.showError(
        context,
        l10n.hostNetworkDeleteRouteMissingIface,
      );
      return;
    }
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.commonDelete,
      message: l10n.hostNetworkDeleteRouteConfirm(route.destination, ifaceName),
      confirmLabel: l10n.commonDelete,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    final ok = await provider.deleteRoute(
      HostNetworkRouteChange(
        route: route,
        confirmation: ifaceName,
      ),
    );
    if (!mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, l10n.commonDeleted);
    } else {
      SnackBarUtils.showError(
        context,
        provider.errorMessage ?? l10n.commonDeleteFailed,
      );
    }
  }
}

typedef _StateBadgeBuilder = Widget Function({
  required bool managed,
  required bool applied,
  required bool editable,
  required bool readOnly,
});

/// 网卡 -> IP/子网 -> 网关/路由 的响应拓扑链路卡片，使用 CustomPaint 绘制连线。
class _TopologyChainCard extends StatelessWidget {
  const _TopologyChainCard({
    required this.iface,
    required this.routes,
    required this.provider,
    required this.buildBadges,
    required this.onAddAddress,
    required this.onDeleteAddress,
    required this.onCheckRoute,
    required this.onDeleteRoute,
  });

  final HostNetworkInterface iface;
  final List<HostNetworkRoute> routes;
  final HostNetworkProvider provider;
  final _StateBadgeBuilder buildBadges;
  final VoidCallback onAddAddress;
  final ValueChanged<HostNetworkAddress> onDeleteAddress;
  final ValueChanged<HostNetworkRoute> onCheckRoute;
  final ValueChanged<HostNetworkRoute> onDeleteRoute;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final isUp = iface.state.toLowerCase() == 'up' ||
        iface.linkState.toLowerCase() == 'up';
    final stateColor = isUp ? AppDesignTokens.success : AppDesignTokens.warning;

    return SectionCard(
      padding: AppDesignTokens.cardPadding,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 680;
          final nicNode = _TopologyNodeBox(
            borderColor: stateColor.withValues(alpha: 0.55),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(Icons.lan_outlined, size: 18, color: stateColor),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        iface.name,
                        style: Theme.of(context).textTheme.titleSmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    StatusLabelWidget(
                      label: iface.state.isNotEmpty
                          ? iface.state
                          : iface.linkState,
                      color: stateColor,
                      backgroundColor: stateColor.withValues(alpha: 0.12),
                      radius: 999,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'MAC: ${iface.mac.isEmpty ? '-' : iface.mac} · MTU: ${iface.mtu}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (iface.backend.isNotEmpty)
                  Text(
                    iface.backend,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                  ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    tooltip: l10n.hostNetworkAddAddress(iface.name),
                    onPressed: provider.isMutating ? null : onAddAddress,
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ),
              ],
            ),
          );

          final ipNode = _TopologyNodeBox(
            borderColor: scheme.outlineVariant,
            child: iface.addresses.isEmpty
                ? Text(l10n.commonEmpty)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      for (var i = 0; i < iface.addresses.length; i++) ...<Widget>[
                        if (i > 0) const Divider(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    iface.addresses[i].address,
                                    style:
                                        Theme.of(context).textTheme.bodyMedium,
                                  ),
                                  Text(
                                    '${iface.addresses[i].family} · ${iface.addresses[i].scope}',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 4),
                                  buildBadges(
                                    managed: iface.addresses[i].managed,
                                    applied: iface.addresses[i].applied,
                                    editable: iface.addresses[i].editable,
                                    readOnly: !iface.addresses[i].editable,
                                  ),
                                ],
                              ),
                            ),
                            if (iface.addresses[i].editable)
                              IconButton(
                                tooltip:
                                    '${l10n.commonDelete} ${iface.addresses[i].address}',
                                onPressed: provider.isMutating
                                    ? null
                                    : () => onDeleteAddress(iface.addresses[i]),
                                icon: Icon(
                                  Icons.delete_outline,
                                  color: scheme.error,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
          );

          final routeNode = _TopologyNodeBox(
            borderColor: scheme.outlineVariant,
            child: routes.isEmpty
                ? Text(l10n.commonEmpty)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      for (var i = 0; i < routes.length; i++) ...<Widget>[
                        if (i > 0) const Divider(height: 12),
                        _TopologyRouteEntry(
                          route: routes[i],
                          check: provider.checkResultFor(routes[i]),
                          isBusy: provider.isCheckingRoutes,
                          isMutating: provider.isMutating,
                          buildBadges: buildBadges,
                          onCheck: () => onCheckRoute(routes[i]),
                          onDelete: () => onDeleteRoute(routes[i]),
                        ),
                      ],
                    ],
                  ),
          );

          if (!isWide) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                nicNode,
                _TopologyLink(horizontal: false, color: stateColor),
                ipNode,
                _TopologyLink(horizontal: false, color: scheme.primary),
                routeNode,
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(flex: 3, child: nicNode),
              _TopologyLink(horizontal: true, color: stateColor),
              Expanded(flex: 4, child: ipNode),
              _TopologyLink(horizontal: true, color: scheme.primary),
              Expanded(flex: 5, child: routeNode),
            ],
          );
        },
      ),
    );
  }
}

class _TopologyNodeBox extends StatelessWidget {
  const _TopologyNodeBox({
    required this.borderColor,
    required this.child,
  });

  final Color borderColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusMd),
        border: Border.all(color: borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDesignTokens.spacingSm),
        child: child,
      ),
    );
  }
}

class _TopologyLink extends StatelessWidget {
  const _TopologyLink({
    required this.horizontal,
    required this.color,
  });

  final bool horizontal;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: horizontal ? 28 : double.infinity,
      height: horizontal ? 24 : 20,
      child: CustomPaint(
        painter: _TopologyConnectorPainter(
          horizontal: horizontal,
          color: color.withValues(alpha: 0.7),
        ),
      ),
    );
  }
}

class _TopologyConnectorPainter extends CustomPainter {
  const _TopologyConnectorPainter({
    required this.horizontal,
    required this.color,
  });

  final bool horizontal;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final dotPaint = Paint()..color = color;
    if (horizontal) {
      final y = size.height / 2;
      canvas.drawLine(Offset(0, y), Offset(size.width - 4, y), linePaint);
      canvas.drawCircle(Offset(size.width - 4, y), 3, dotPaint);
    } else {
      final x = size.width / 2;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height - 4), linePaint);
      canvas.drawCircle(Offset(x, size.height - 4), 3, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _TopologyConnectorPainter oldDelegate) {
    return oldDelegate.horizontal != horizontal || oldDelegate.color != color;
  }
}

class _TopologyRouteEntry extends StatelessWidget {
  const _TopologyRouteEntry({
    required this.route,
    required this.check,
    required this.isBusy,
    required this.isMutating,
    required this.buildBadges,
    required this.onCheck,
    required this.onDelete,
  });

  final HostNetworkRoute route;
  final HostNetworkRouteCheck? check;
  final bool isBusy;
  final bool isMutating;
  final _StateBadgeBuilder buildBadges;
  final VoidCallback onCheck;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final checkLabel = check == null
        ? null
        : check!.skipped
            ? l10n.hostNetworkSkipped
            : check!.failed
                ? l10n.hostNetworkCheckFailed
                : check!.reachable
                    ? l10n.hostNetworkReachable
                    : l10n.hostNetworkUnreachable;
    final checkColor = check == null
        ? scheme.outline
        : check!.reachable
            ? AppDesignTokens.success
            : check!.skipped
                ? AppDesignTokens.warning
                : scheme.error;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '${route.destination} (${route.family})',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              Text(
                '${l10n.hostNetworkGatewayLabel}: ${route.gateway.isEmpty ? '-' : route.gateway}'
                ' · Metric: ${route.metric}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: <Widget>[
                  buildBadges(
                    managed: route.managed,
                    applied: route.applied,
                    editable: route.editable,
                    readOnly: route.readOnly,
                  ),
                  if (checkLabel != null)
                    StatusLabelWidget(
                      label: checkLabel,
                      color: checkColor,
                      backgroundColor: checkColor.withValues(alpha: 0.12),
                      radius: 999,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: l10n.hostNetworkCheckRoute(route.destination),
          onPressed: isBusy ? null : onCheck,
          icon: const Icon(Icons.network_check_outlined),
        ),
        if (route.editable &&
            !route.readOnly &&
            route.interfaceName.trim().isNotEmpty)
          IconButton(
            tooltip: '${l10n.commonDelete} ${route.destination}',
            onPressed: isMutating ? null : onDelete,
            icon: Icon(Icons.delete_outline, color: scheme.error),
          ),
      ],
    );
  }
}
