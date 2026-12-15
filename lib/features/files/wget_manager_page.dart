import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/services/files/file_transfer_service.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/shared/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/app_card.dart';
import 'package:onepanel_client/shared/widgets/operations/async_state_page_body_widget.dart';
import 'package:onepanel_client/shared/widgets/operations/module_empty_state_widget.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';

/// WGET download manager page.
///
/// Mirrors frontend's wget process list: shows active/completed downloads.
class WgetManagerPage extends StatefulWidget {
  const WgetManagerPage({super.key, this.service});

  /// 供测试注入；生产使用默认传输服务。
  final FileTransferService? service;

  @override
  State<WgetManagerPage> createState() => _WgetManagerPageState();
}

class _WgetManagerPageState extends State<WgetManagerPage> {
  late final FileTransferService _service =
      widget.service ?? FileTransferService();
  Map<String, dynamic>? _processData;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProcess();
  }

  List<Map<String, dynamic>> get _items {
    final data = _processData?['data'];
    if (data is! List) {
      return const <Map<String, dynamic>>[];
    }
    return data
        .whereType<Map>()
        .map((entry) => Map<String, dynamic>.from(entry))
        .toList(growable: false);
  }

  Future<void> _loadProcess() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final result = await _service.getWgetProcess();
      if (mounted) {
        setState(() {
          _processData = result;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = ErrorMessageUtils.userFacingMessage(e);
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _stopWget(String key) async {
    try {
      await _service.stopWget(key);
      if (!mounted) {
        return;
      }
      SnackBarUtils.showSuccess(context, context.l10n.wgetStopped);
      await _loadProcess();
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(context, context.l10n.wgetStopFailed);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(l10n.wgetTitle),
        actions: [
          IconButton(
            tooltip: l10n.commonRefresh,
            icon: const Icon(Icons.refresh_outlined),
            onPressed: _loadProcess,
          ),
        ],
      ),
      body: AdaptiveWidthContainer(
        maxWidth: AdaptiveLayoutSpec.of(context).contentMaxWidth,
        child: AsyncStatePageBodyWidget(
          isLoading: _isLoading,
          errorMessage: _error,
          onRetry: _loadProcess,
          child: _items.isEmpty
              ? ModuleEmptyStateWidget(
                  icon: Icons.download_outlined,
                  title: l10n.wgetEmpty,
                )
              : ListView.separated(
                  padding: AppDesignTokens.pagePadding +
                      shellListBottomPadding(context),
                  itemCount: _items.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppDesignTokens.listCardGap),
                  itemBuilder: (context, index) =>
                      _buildItemCard(context, _items[index]),
                ),
        ),
      ),
    );
  }

  Widget _buildItemCard(BuildContext context, Map<String, dynamic> item) {
    final l10n = context.l10n;
    final name = item['name']?.toString() ?? '';
    final url = item['url']?.toString() ?? '';
    final isRunning = item['status'] == 'running';
    return AppCard(
      leading: SectionEntryIconBadge(
        icon: isRunning
            ? Icons.downloading_outlined
            : Icons.download_done_outlined,
        color: isRunning ? AppDesignTokens.info : AppDesignTokens.success,
      ),
      title: name,
      subtitle: Text(url, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: isRunning
          ? IconButton(
              icon: const Icon(Icons.stop_circle_outlined),
              tooltip: l10n.commonStop,
              onPressed: () => _stopWget(item['key']?.toString() ?? ''),
            )
          : const Icon(
              Icons.check_circle_outline,
              color: AppDesignTokens.success,
            ),
    );
  }
}
