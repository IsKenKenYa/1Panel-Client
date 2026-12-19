import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/data/models/mcp_models.dart';
import 'package:onepanel_client/features/ai/providers/mcp_server_provider.dart';
import 'package:onepanel_client/shared/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

class AIMcpTabWidget extends StatefulWidget {
  const AIMcpTabWidget({super.key});

  @override
  State<AIMcpTabWidget> createState() => _AIMcpTabWidgetState();
}

class _AIMcpTabWidgetState extends State<AIMcpTabWidget> {
  final TextEditingController _searchController = TextEditingController();
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) {
      return;
    }
    _loaded = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      context.read<McpServerProvider>().load();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _triggerSearch(McpServerProvider provider) {
    provider.updateSearchQuery(_searchController.text.trim());
    provider.load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);
    final bottomPad = shellListBottomPadding(context);

    return Selector<
        McpServerProvider,
        (List<McpServerDTO>, String?, String?, bool, bool, String?)>(
      selector: (_, p) => (
        p.servers,
        p.binding.domain,
        p.binding.connUrl,
        p.isLoading,
        p.isMutating,
        p.error,
      ),
      builder: (context, slice, _) {
        final provider = context.read<McpServerProvider>();
        final hasBinding = (slice.$2 ?? '').trim().isNotEmpty;
        return PartialErrorToastListener(
          errorMessage: provider.error,
          hasCachedData: provider.servers.isNotEmpty || hasBinding,
          onRetry: provider.load,
          child: RefreshIndicator(
            onRefresh: provider.load,
            child: AdaptiveWidthContainer(
              maxWidth: spec.contentMaxWidth,
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      spec.pagePadding.left,
                      AppDesignTokens.spacingMd,
                      spec.pagePadding.right,
                      AppDesignTokens.spacingSm,
                    ),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide = constraints.maxWidth >= 680;
                        final searchField = ModuleSearchField(
                          controller: _searchController,
                          hintText: l10n.aiMcpSearchHint,
                          textInputAction: TextInputAction.search,
                          onChanged: (_) => setState(() {}),
                          onSubmitted: (_) => _triggerSearch(provider),
                          suffixIcon: _searchController.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: l10n.commonClear,
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {});
                                    _triggerSearch(provider);
                                  },
                                  icon: const Icon(Icons.close_rounded, size: 18),
                                ),
                        );
                        final actions = Wrap(
                          spacing: AppDesignTokens.spacingSm,
                          runSpacing: AppDesignTokens.spacingSm,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            FilledButton.icon(
                              onPressed: provider.isMutating
                                  ? null
                                  : () => _showServerDialog(context),
                              icon: const Icon(Icons.add_outlined, size: 18),
                              label: Text(l10n.aiMcpCreate),
                            ),
                            OutlinedButton.icon(
                              onPressed: provider.isMutating
                                  ? null
                                  : () => _showDomainDialog(context),
                              icon: const Icon(Icons.public_outlined, size: 18),
                              label: Text(l10n.aiMcpBindDomain),
                            ),
                            IconButton.filledTonal(
                              tooltip: l10n.commonRefresh,
                              onPressed: provider.isLoading ? null : provider.load,
                              icon: const Icon(Icons.refresh_outlined),
                            ),
                          ],
                        );
                        if (isWide) {
                          return Row(
                            children: [
                              Expanded(child: searchField),
                              const SizedBox(width: AppDesignTokens.spacingSm),
                              actions,
                            ],
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            searchField,
                            const SizedBox(height: AppDesignTokens.spacingSm),
                            actions,
                          ],
                        );
                      },
                    ),
                  ),
                  Expanded(
                    child: _buildBody(
                      context,
                      provider,
                      spec,
                      bottomPad,
                      l10n,
                      hasBinding,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    McpServerProvider provider,
    AdaptiveLayoutSpec spec,
    EdgeInsets bottomPad,
    AppLocalizations l10n,
    bool hasBinding,
  ) {
    if (provider.isLoading && provider.servers.isEmpty) {
      return AppSkeletonList(
        itemCount: 4,
        linesPerCard: 3,
        padding: spec.pagePadding + bottomPad,
      );
    }

    final bindingCard = SectionCard(
      padding: AppDesignTokens.cardPadding,
      child: ExpressiveRow(
        leadingIcon: Icons.public_outlined,
        title: l10n.aiMcpBindingTitle,
        subtitle: !hasBinding
            ? l10n.commonEmpty
            : '${provider.binding.domain}\n${provider.binding.connUrl ?? ''}'
                  .trim(),
        trailing: OutlinedButton(
          onPressed: provider.isMutating ? null : () => _showDomainDialog(context),
          child: Text(l10n.commonEdit),
        ),
      ),
    );

    if (provider.servers.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          spec.pagePadding.left,
          AppDesignTokens.spacingXs,
          spec.pagePadding.right,
          AppDesignTokens.spacingXl + bottomPad.bottom,
        ),
        children: [
          bindingCard,
          const SizedBox(height: AppDesignTokens.spacingLg),
          ModuleEmptyStateWidget(
            title: l10n.aiMcpNoServers,
            description: l10n.aiMcpNoServersDesc,
            icon: Icons.dns_outlined,
            actions: [
              FilledButton.icon(
                onPressed: provider.isMutating
                    ? null
                    : () => _showServerDialog(context),
                icon: const Icon(Icons.add_outlined),
                label: Text(l10n.aiMcpCreate),
              ),
            ],
          ),
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 720 ? 2 : 1;
        final servers = provider.servers;
        final rowCount = (servers.length + columns - 1) ~/ columns;
        const gap = AppDesignTokens.spacingMd;

        return ListView.builder(
          scrollCacheExtent: const ScrollCacheExtent.pixels(600),
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            spec.pagePadding.left,
            AppDesignTokens.spacingXs,
            spec.pagePadding.right,
            AppDesignTokens.spacingXl + bottomPad.bottom,
          ),
          itemCount: rowCount + 1,
          itemBuilder: (context, rowIndex) {
            if (rowIndex == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: gap),
                child: bindingCard,
              );
            }
            final start = (rowIndex - 1) * columns;
            return Padding(
              padding: const EdgeInsets.only(bottom: gap),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var col = 0; col < columns; col++) ...[
                    if (col > 0) const SizedBox(width: gap),
                    Expanded(
                      child: start + col < servers.length
                          ? RepaintBoundary(
                              child: _buildServerCard(
                                context,
                                provider,
                                servers[start + col],
                                l10n,
                              ),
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
    );
  }

  Widget _buildServerCard(
    BuildContext context,
    McpServerProvider provider,
    McpServerDTO server,
    AppLocalizations l10n,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final statusText = (server.status ?? '-').trim();
    final isRunning = statusText.toLowerCase() == 'running';
    final statusColor =
        isRunning ? AppDesignTokens.success : scheme.onSurfaceVariant;
    final externalUrl = provider.buildExternalUrl(server);

    return AppCard(
      leading: const SectionEntryIconBadge(
        icon: Icons.hub_outlined,
        color: AppDesignTokens.accentTeal,
      ),
      title: server.name ?? '-',
      subtitle: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          StatusLabelWidget(
            label: statusText,
            color: statusColor,
            backgroundColor: statusColor.withValues(alpha: 0.12),
            radius: 999,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          ),
          if (server.port != null)
            StatusLabelWidget(
              label: '${l10n.aiMcpPortLabel}: ${server.port}',
              color: scheme.onSecondaryContainer,
              backgroundColor: scheme.secondaryContainer,
              radius: AppDesignTokens.radiusSm,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            ),
        ],
      ),
      trailing: PopupMenuButton<String>(
        tooltip: l10n.commonActionsMenu(server.name ?? '-'),
        onSelected: (String value) =>
            _handleAction(context, provider, server, value),
        itemBuilder: (_) => <PopupMenuEntry<String>>[
          PopupMenuItem<String>(
            value: 'config',
            child: Text(l10n.aiMcpConfigPreviewTitle),
          ),
          PopupMenuItem<String>(
            value: 'edit',
            child: Text(l10n.aiMcpEdit),
          ),
          PopupMenuItem<String>(
            value: 'start',
            child: Text(l10n.commonStart),
          ),
          PopupMenuItem<String>(
            value: 'stop',
            child: Text(l10n.commonStop),
          ),
          PopupMenuItem<String>(
            value: 'restart',
            child: Text(l10n.commonRestart),
          ),
          PopupMenuItem<String>(
            value: 'delete',
            child: Text(
              l10n.commonDelete,
              style: TextStyle(color: scheme.error),
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LabelValueRow(
            label: l10n.aiMcpTransportLabel,
            value: server.outputTransport ?? '-',
            labelWidth: 88,
            padding: const EdgeInsets.only(bottom: AppDesignTokens.spacingXs),
          ),
          LabelValueRow(
            label: l10n.aiMcpExternalUrl,
            value: externalUrl.isEmpty ? '-' : externalUrl,
            labelWidth: 88,
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }

  Future<void> _handleAction(
    BuildContext context,
    McpServerProvider provider,
    McpServerDTO server,
    String action,
  ) async {
    final l10n = context.l10n;
    if (action == 'config') {
      final preview = const JsonEncoder.withIndent(
        '  ',
      ).convert(provider.buildConfigPreview(server));
      await TextPreviewSheet.show(
        context,
        title: l10n.aiMcpConfigPreviewTitle,
        content: preview,
      );
      return;
    }
    if (action == 'edit') {
      await _showServerDialog(context, initialValue: server);
      return;
    }
    if (action == 'delete') {
      final confirmed = await ConfirmActionSheetWidget.show(
        context,
        title: l10n.commonDelete,
        message: l10n.aiMcpDeleteConfirm(server.name ?? '-'),
        confirmLabel: l10n.commonDelete,
        isDestructive: true,
      );
      if (confirmed == true) {
        await provider.deleteServer(server.id ?? 0);
      }
      return;
    }
    await provider.operateServer(id: server.id ?? 0, operate: action);
  }

  Future<void> _showServerDialog(
    BuildContext context, {
    McpServerDTO? initialValue,
  }) async {
    final provider = context.read<McpServerProvider>();
    await showAdaptiveFormPanel<void>(
      context,
      builder: (_) =>
          _McpServerForm(provider: provider, initialValue: initialValue),
    );
  }

  Future<void> _showDomainDialog(BuildContext context) async {
    final provider = context.read<McpServerProvider>();
    await showAdaptiveFormPanel<void>(
      context,
      builder: (_) => _McpDomainForm(provider: provider),
    );
  }
}

class _McpServerForm extends StatefulWidget {
  const _McpServerForm({required this.provider, this.initialValue});

  final McpServerProvider provider;
  final McpServerDTO? initialValue;

  @override
  State<_McpServerForm> createState() => _McpServerFormState();
}

class _McpServerFormState extends State<_McpServerForm> {
  final formKey = GlobalKey<FormState>();
  late final nameController = TextEditingController(
    text: widget.initialValue?.name ?? '',
  );
  late final commandController = TextEditingController(
    text: widget.initialValue?.command ?? '',
  );
  late final typeController = TextEditingController(
    text: widget.initialValue?.type ?? 'stdio',
  );
  late final transportController = TextEditingController(
    text: widget.initialValue?.outputTransport ?? 'streamable_http',
  );
  late final portController = TextEditingController(
    text: widget.initialValue?.port?.toString() ?? '8000',
  );
  late final baseUrlController = TextEditingController(
    text: widget.initialValue?.baseUrl ?? '',
  );
  late final hostIpController = TextEditingController(
    text: widget.initialValue?.hostIP ?? '',
  );
  late final containerController = TextEditingController(
    text: widget.initialValue?.containerName ?? '',
  );
  late final ssePathController = TextEditingController(
    text: widget.initialValue?.ssePath ?? '',
  );
  late final streamablePathController = TextEditingController(
    text: widget.initialValue?.streamableHttpPath ?? '',
  );

  @override
  void dispose() {
    nameController.dispose();
    commandController.dispose();
    typeController.dispose();
    transportController.dispose();
    portController.dispose();
    baseUrlController.dispose();
    hostIpController.dispose();
    containerController.dispose();
    ssePathController.dispose();
    streamablePathController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final initialValue = widget.initialValue;
    return AppFormPanel(
      title: initialValue == null
          ? l10n.aiMcpDialogCreateTitle
          : l10n.aiMcpDialogEditTitle,
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _FormField(
              controller: nameController,
              label: l10n.commonName,
              validator: (String? value) =>
                  (value ?? '').trim().isEmpty ? l10n.aiMcpNameRequired : null,
            ),
            _FormField(
              controller: commandController,
              label: l10n.aiMcpCommandLabel,
              validator: (String? value) => (value ?? '').trim().isEmpty
                  ? l10n.aiMcpCommandRequired
                  : null,
            ),
            _FormField(
              controller: typeController,
              label: l10n.aiMcpTypeLabel,
              validator: (String? value) =>
                  (value ?? '').trim().isEmpty ? l10n.aiMcpTypeRequired : null,
            ),
            _FormField(
              controller: transportController,
              label: l10n.aiMcpTransportLabel,
              validator: (String? value) => (value ?? '').trim().isEmpty
                  ? l10n.aiMcpTransportRequired
                  : null,
            ),
            _FormField(
              controller: portController,
              label: l10n.aiMcpPortLabel,
              keyboardType: TextInputType.number,
              validator: (String? value) =>
                  int.tryParse((value ?? '').trim()) == null
                  ? l10n.aiMcpPortRequired
                  : null,
            ),
            _FormField(
              controller: baseUrlController,
              label: l10n.aiMcpBaseUrlLabel,
            ),
            _FormField(
              controller: hostIpController,
              label: l10n.aiMcpHostIpLabel,
            ),
            _FormField(
              controller: containerController,
              label: l10n.aiMcpContainerLabel,
            ),
            _FormField(
              controller: ssePathController,
              label: l10n.aiMcpSsePathLabel,
            ),
            _FormField(
              controller: streamablePathController,
              label: l10n.aiMcpStreamablePathLabel,
            ),
          ],
        ),
      ),
      confirmLabel: l10n.commonSave,
      onConfirm: () async {
        if (!(formKey.currentState?.validate() ?? false)) {
          return;
        }
        final success = await widget.provider.saveServer(
          id: initialValue?.id,
          name: nameController.text.trim(),
          command: commandController.text.trim(),
          type: typeController.text.trim(),
          outputTransport: transportController.text.trim(),
          port: int.parse(portController.text.trim()),
          baseUrl: baseUrlController.text,
          hostIP: hostIpController.text,
          containerName: containerController.text,
          ssePath: ssePathController.text,
          streamableHttpPath: streamablePathController.text,
        );
        if (!context.mounted || !success) {
          return;
        }
        Navigator.of(context).pop();
      },
    );
  }
}

class _McpDomainForm extends StatefulWidget {
  const _McpDomainForm({required this.provider});

  final McpServerProvider provider;

  @override
  State<_McpDomainForm> createState() => _McpDomainFormState();
}

class _McpDomainFormState extends State<_McpDomainForm> {
  final formKey = GlobalKey<FormState>();
  late final domainController = TextEditingController(
    text: widget.provider.binding.domain ?? '',
  );
  late final ipListController = TextEditingController(
    text: (widget.provider.binding.allowIPs ?? const <String>[]).join('\n'),
  );
  late final sslController = TextEditingController(
    text: widget.provider.binding.sslID?.toString() ?? '',
  );
  late final websiteController = TextEditingController(
    text: widget.provider.binding.websiteID?.toString() ?? '',
  );

  @override
  void dispose() {
    domainController.dispose();
    ipListController.dispose();
    sslController.dispose();
    websiteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppFormPanel(
      title: l10n.aiMcpDomainDialogTitle,
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _FormField(
              controller: domainController,
              label: l10n.websitesDomainLabel,
              validator: (String? value) => (value ?? '').trim().isEmpty
                  ? l10n.aiMcpDomainRequired
                  : null,
            ),
            _FormField(
              controller: ipListController,
              label: l10n.aiIpAllowListLabel,
              maxLines: 4,
            ),
            _FormField(
              controller: sslController,
              label: l10n.aiSslIdOptionalLabel,
              keyboardType: TextInputType.number,
            ),
            _FormField(
              controller: websiteController,
              label: l10n.aiWebsiteIdOptionalLabel,
              keyboardType: TextInputType.number,
            ),
          ],
        ),
      ),
      confirmLabel: l10n.commonSave,
      onConfirm: () async {
        if (!(formKey.currentState?.validate() ?? false)) {
          return;
        }
        final success = await widget.provider.saveDomainBinding(
          domain: domainController.text.trim(),
          ipList: ipListController.text.trim(),
          sslId: int.tryParse(sslController.text.trim()),
          websiteId: int.tryParse(websiteController.text.trim()),
        );
        if (!context.mounted || !success) {
          return;
        }
        Navigator.of(context).pop();
      },
    );
  }
}

class _FormField extends StatelessWidget {
  const _FormField({
    required this.controller,
    required this.label,
    this.validator,
    this.keyboardType,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }
}
