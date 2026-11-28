import 'package:flutter/material.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/features/server/widgets/panel_brand_icon.dart';
import 'package:onepanel_client/features/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/features/shell/models/client_module.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:provider/provider.dart';

/// 打开桌面端快速跳转面板，支持检索并切换功能模块或已保存服务器。
Future<void> showDesktopQuickPalette(
  BuildContext context, {
  required List<ClientModule> modules,
  required ValueChanged<ClientModule> onSelectModule,
}) async {
  final serverController = context.read<CurrentServerController?>();
  await showAppDialog<void>(
    context,
    builder: (dialogContext) => AppFormDialog(
      title: dialogContext.l10n.desktopQuickPaletteTitle,
      constraints: const BoxConstraints(maxWidth: 520, maxHeight: 540),
      content: _DesktopQuickPaletteContent(
        hostContext: context,
        modules: modules,
        serverController: serverController,
        onSelectModule: onSelectModule,
      ),
      onConfirm: null,
    ),
  );
}

class _DesktopQuickPaletteContent extends StatefulWidget {
  const _DesktopQuickPaletteContent({
    required this.hostContext,
    required this.modules,
    required this.serverController,
    required this.onSelectModule,
  });

  final BuildContext hostContext;
  final List<ClientModule> modules;
  final CurrentServerController? serverController;
  final ValueChanged<ClientModule> onSelectModule;

  @override
  State<_DesktopQuickPaletteContent> createState() =>
      _DesktopQuickPaletteContentState();
}

class _DesktopQuickPaletteContentState
    extends State<_DesktopQuickPaletteContent> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';
  bool _switching = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _selectServer(ApiConfig server) async {
    final controller = widget.serverController;
    if (controller == null || _switching) return;
    setState(() => _switching = true);
    try {
      await controller.selectServer(server.id);
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted) setState(() => _switching = false);
      if (widget.hostContext.mounted) {
        SnackBarUtils.showError(
          widget.hostContext,
          ErrorMessageUtils.userFacingMessage(error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final hasServer = widget.serverController?.hasServer ?? false;
    final servers = widget.serverController?.servers ?? const <ApiConfig>[];
    final currentServerId = widget.serverController?.currentServerId;
    final normalized = _query.trim().toLowerCase();

    final matchedModules = widget.modules.where((m) {
      if (m.requiresServer && !hasServer) return false;
      if (normalized.isEmpty) return true;
      return m.label(l10n).toLowerCase().contains(normalized) ||
          m.storageId.toLowerCase().contains(normalized);
    }).toList(growable: false);

    final matchedServers = servers.where((s) {
      if (normalized.isEmpty) return true;
      return s.name.toLowerCase().contains(normalized) ||
          s.url.toLowerCase().contains(normalized);
    }).toList(growable: false);

    Future<void> activateFirst() async {
      if (_switching) return;
      if (matchedModules.isNotEmpty) {
        Navigator.of(context).pop();
        widget.onSelectModule(matchedModules.first);
        return;
      }
      if (matchedServers.isNotEmpty) {
        await _selectServer(matchedServers.first);
      }
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460, maxHeight: 360),
      child: SizedBox(
        width: double.maxFinite,
        height: 360,
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ModuleSearchField(
            controller: _controller,
            hintText: l10n.desktopQuickPaletteHint,
            autofocus: true,
            onChanged: (value) => setState(() => _query = value),
            onSubmitted: (_) => activateFirst(),
          ),
          const SizedBox(height: AppDesignTokens.spacingMd),
          Expanded(
            child: matchedModules.isEmpty && matchedServers.isEmpty
                ? Center(
                    child: Text(
                      l10n.logNoMatches,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : ListView(
                    children: [
                      if (matchedModules.isNotEmpty) ...[
                        SectionTitle(l10n.serverModulesTitle),
                        for (final module in matchedModules)
                          ExpressiveRow(
                            title: module.label(l10n),
                            leadingIcon: module.icon,
                            enabled: !_switching,
                            onTap: () {
                              Navigator.of(context).pop();
                              widget.onSelectModule(module);
                            },
                          ),
                      ],
                      if (matchedServers.isNotEmpty &&
                          widget.serverController != null) ...[
                        if (matchedModules.isNotEmpty)
                          const SizedBox(height: AppDesignTokens.spacingMd),
                        SectionTitle(l10n.serverPageTitle),
                        for (final server in matchedServers)
                          ExpressiveRow(
                            title: server.name,
                            subtitle: server.url,
                            enabled: !_switching,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                PanelBrandIcon(
                                  panelType: server.panelType,
                                  size: 18,
                                ),
                                if (server.id == currentServerId) ...[
                                  const SizedBox(width: 8),
                                  Icon(
                                    Icons.check_rounded,
                                    size: 18,
                                    color: scheme.primary,
                                  ),
                                ],
                              ],
                            ),
                            onTap: () => _selectServer(server),
                          ),
                      ],
                    ],
                  ),
          ),
        ],
        ),
      ),
    );
  }
}
