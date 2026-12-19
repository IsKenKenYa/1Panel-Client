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
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);

    return Consumer<HostNetworkProvider>(
      builder: (context, provider, _) {
        return ServerAwarePageScaffold(
          title: l10n.hostNetworkTitle,
          onServerChanged: () => provider.load(),
          actions: <Widget>[
            IconButton(
              tooltip: l10n.hostNetworkBatchCheck,
              onPressed: provider.isCheckingRoutes || provider.routes.isEmpty
                  ? null
                  : () => _checkAllRoutes(provider),
              icon: const Icon(Icons.network_check_outlined),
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
                    const SizedBox(height: AppDesignTokens.spacingLg),
                    _buildInterfacesSection(context, provider),
                    const SizedBox(height: AppDesignTokens.spacingLg),
                    _buildRoutesSection(context, provider),
                  ],
                ),
              ),
            ),
          ),
        );
      },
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
  ) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return SectionCard(
      title: l10n.hostNetworkInterfacesTitle(provider.interfaces.length),
      padding: AppDesignTokens.cardPadding,
      child: provider.interfaces.isEmpty
          ? Text(l10n.commonEmpty)
          : Column(
              children: <Widget>[
                for (var i = 0; i < provider.interfaces.length; i++) ...<Widget>[
                  if (i > 0) const Divider(height: 24),
                  _buildInterfaceItem(
                    context,
                    provider,
                    provider.interfaces[i],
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
  ) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return SectionCard(
      title: l10n.hostNetworkRoutesTitle(provider.routes.length),
      padding: AppDesignTokens.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.tonalIcon(
              onPressed: provider.isMutating
                  ? null
                  : () => _showAddRouteDialog(provider),
              icon: const Icon(Icons.add_outlined, size: 18),
              label: Text(l10n.hostNetworkAddRoute),
            ),
          ),
          const SizedBox(height: AppDesignTokens.spacingSm),
          if (provider.routes.isEmpty)
            Text(l10n.commonEmpty)
          else
            for (var i = 0; i < provider.routes.length; i++) ...<Widget>[
              if (i > 0) const Divider(height: 16),
              _buildRouteTile(
                context,
                provider,
                provider.routes[i],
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
    final confirmController = TextEditingController(text: interfaceName);
    try {
      final result = await showAdaptiveFormPanel<HostNetworkAddressChange>(
        context,
        builder: (dialogContext) => AppFormPanel(
          title: l10n.hostNetworkAddAddressTitle(interfaceName),
          confirmLabel: l10n.commonSave,
          onConfirm: () async {
            final address = addressController.text.trim();
            final confirmation = confirmController.text.trim();
            if (address.isEmpty || confirmation.isEmpty) {
              SnackBarUtils.showInfo(
                dialogContext,
                l10n.hostNetworkAddressRequired,
              );
              return;
            }
            Navigator.of(dialogContext).pop(
              HostNetworkAddressChange(
                interfaceName: interfaceName,
                address: address,
                confirmation: confirmation,
              ),
            );
          },
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: addressController,
                decoration: InputDecoration(
                  labelText: l10n.hostNetworkCidrLabel,
                ),
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              TextField(
                controller: confirmController,
                decoration: InputDecoration(
                  labelText:
                      l10n.hostNetworkConfirmInterfaceLabel(interfaceName),
                ),
              ),
            ],
          ),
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
    final confirmController = TextEditingController(text: defaultIface);
    var family = 'IPv4';
    try {
      final result = await showAdaptiveFormPanel<HostNetworkRouteChange>(
        context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setModalState) => AppFormPanel(
            title: l10n.hostNetworkAddRoute,
            confirmLabel: l10n.commonSave,
            onConfirm: () async {
              final destination = destController.text.trim();
              final ifaceName = ifaceController.text.trim();
              final confirmation = confirmController.text.trim();
              if (destination.isEmpty ||
                  ifaceName.isEmpty ||
                  confirmation.isEmpty) {
                SnackBarUtils.showInfo(
                  dialogContext,
                  l10n.hostNetworkRouteRequired,
                );
                return;
              }
              if (confirmation != ifaceName) {
                SnackBarUtils.showInfo(
                  dialogContext,
                  l10n.hostNetworkRouteConfirmMismatch(ifaceName),
                );
                return;
              }
              Navigator.of(dialogContext).pop(
                HostNetworkRouteChange(
                  route: HostNetworkRoute(
                    destination: destination,
                    gateway: gatewayController.text.trim(),
                    interfaceName: ifaceName,
                    metric: int.tryParse(metricController.text.trim()) ?? 0,
                    family: family,
                  ),
                  confirmation: confirmation,
                ),
              );
            },
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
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
                TextField(
                  controller: confirmController,
                  decoration: InputDecoration(
                    labelText: ifaceController.text.trim().isNotEmpty
                        ? l10n.hostNetworkConfirmInterfaceLabel(
                            ifaceController.text.trim(),
                          )
                        : l10n.hostNetworkConfirmInterfaceGenericLabel,
                  ),
                ),
              ],
            ),
          ),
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
