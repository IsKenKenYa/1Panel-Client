import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/core/services/ai/mcp_server_service.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

/// MCP Server detail page.
/// Mirrors frontend's mcp/server/config page: shows server config, connection test, status sync.
class McpServerDetailPage extends StatefulWidget {
  const McpServerDetailPage({
    super.key,
    required this.serverId,
    required this.serverName,
  });

  final int serverId;
  final String serverName;

  @override
  State<McpServerDetailPage> createState() => _McpServerDetailPageState();
}

class _McpServerDetailPageState extends State<McpServerDetailPage> {
  final McpServerService _service = McpServerService();
  Map<String, dynamic>? _detail;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final result = await _service.getServerDetail(widget.serverId);
      if (mounted) setState(() { _detail = result; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = ErrorMessageUtils.userFacingMessage(e); _isLoading = false; });
    }
  }

  Future<void> _testConnection() async {
    try {
      final result = await _service.testConnection(widget.serverId);
      final success = result['success'] == true;
      if (mounted) {
        SnackBarUtils.showSuccess(
          context,
          success ? 'Connection OK' : 'Connection failed',
        );
      }
    } catch (e) {
      if (mounted) SnackBarUtils.showError(context, context.l10n.mcpServerDetailTestFailed);
    }
  }

  Future<void> _syncStatus() async {
    try {
      await _service.syncStatus(widget.serverId);
      if (mounted) SnackBarUtils.showSuccess(context, context.l10n.mcpServerDetailSynced);
      _loadDetail();
    } catch (e) {
      if (mounted) SnackBarUtils.showError(context, context.l10n.mcpServerDetailSyncFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);
    final status = _detail?['status']?.toString() ?? 'unknown';
    final isRunning = status.toLowerCase() == 'running';
    final statusColor =
        isRunning ? AppDesignTokens.success : AppDesignTokens.warning;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(widget.serverName),
        actions: [
          IconButton(
            icon: const Icon(Icons.wifi_protected_setup),
            tooltip: l10n.mcpServerDetailSyncStatus,
            onPressed: _syncStatus,
          ),
          IconButton(
            icon: const Icon(Icons.plagiarism_outlined),
            tooltip: l10n.commonTestConnection,
            onPressed: _testConnection,
          ),
          IconButton(
            tooltip: l10n.commonRefresh,
            icon: const Icon(Icons.refresh_outlined),
            onPressed: _loadDetail,
          ),
        ],
      ),
      body: AsyncStatePageBodyWidget(
        isLoading: _isLoading,
        isEmpty: _detail == null,
        errorMessage: _error,
        onRetry: _loadDetail,
        child: RefreshIndicator(
          onRefresh: _loadDetail,
          child: AdaptiveWidthContainer(
            maxWidth: spec.contentMaxWidth,
            child: ListView(
              padding: AppDesignTokens.scrollPagePadding(context),
              children: [
                SectionPropertyList(
                  title: _detail?['name']?.toString() ?? widget.serverName,
                  actions: [
                    StatusLabelWidget(
                      label: status,
                      color: statusColor,
                      backgroundColor: statusColor.withValues(alpha: 0.12),
                      radius: 999,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                    ),
                  ],
                  properties: [
                    SectionProperty(
                      label: l10n.mcpServerDetailServerName,
                      value: _detail?['name']?.toString() ?? '-',
                    ),
                    SectionProperty(
                      label: l10n.commonUrl,
                      value: _detail?['url']?.toString() ?? '-',
                    ),
                    SectionProperty(
                      label: l10n.aiMcpTransportLabel,
                      value: _detail?['transport']?.toString() ?? '-',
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
