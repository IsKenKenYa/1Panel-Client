import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/services/files/file_transfer_service.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

/// File history & version restore page.
/// Mirrors frontend's file history tab: view/restore/delete file versions.
class FileHistoryPage extends StatefulWidget {
  const FileHistoryPage({
    super.key,
    required this.path,
    this.service,
  });

  final String path;

  /// 可选服务注入，用于固定数据与错误状态回归。
  final FileTransferService? service;

  @override
  State<FileHistoryPage> createState() => _FileHistoryPageState();
}

class _FileHistoryPageState extends State<FileHistoryPage> {
  late final FileTransferService _service;
  List<Map<String, dynamic>> _history = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? FileTransferService();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final history = await _service.searchHistoryByRequest({
        'path': widget.path,
      });
      if (mounted) {
        setState(() {
          _history = history
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _error = ErrorMessageUtils.userFacingMessage(e); _isLoading = false; });
    }
  }

  Future<void> _restore(Map<String, dynamic> entry) async {
    try {
      await _service.restoreHistoryByRequest(entry);
      if (mounted) SnackBarUtils.showSuccess(context, context.l10n.fileHistoryRestored);
    } catch (e) {
      if (mounted) SnackBarUtils.showError(context, context.l10n.fileHistoryRestoreFailed);
    }
  }

  Future<void> _delete(Map<String, dynamic> entry) async {
    try {
      await _service.deleteHistoryByRequest(entry);
      if (!mounted) return;
      SnackBarUtils.showSuccess(context, context.l10n.commonDeleted);
      await _load();
    } catch (e, stackTrace) {
      appLogger.eWithPackage(
        'features.files.file_history',
        'delete history failed',
        error: e,
        stackTrace: stackTrace,
      );
      if (mounted) SnackBarUtils.showError(context, context.l10n.commonDeleteFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(context.l10n.fileHistoryTitleWith(widget.path)),
        actions: [
          IconButton(tooltip: context.l10n.commonRefresh, icon: const Icon(Icons.refresh_outlined), onPressed: _load),
        ],
      ),
      body: AdaptiveWidthContainer(
        maxWidth: AdaptiveLayoutSpec.of(context).contentMaxWidth,
        child: _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading) {
      return const AppSkeletonList();
    }
    if (_error != null) {
      return ModuleErrorStateWidget(message: _error, onRetry: _load);
    }
    if (_history.isEmpty) {
      return ModuleEmptyStateWidget(
        icon: Icons.history,
        title: context.l10n.fileHistoryEmpty,
      );
    }
    return ListView.separated(
      padding: AppDesignTokens.pagePadding,
      itemCount: _history.length,
      separatorBuilder: (_, _) =>
          const SizedBox(height: AppDesignTokens.listCardGap),
      itemBuilder: (context, index) {
        final entry = _history[index];
        return AppCard(
          leading: const SectionEntryIconBadge(
            icon: Icons.history,
            color: AppDesignTokens.accentIndigo,
          ),
          title: entry['time']?.toString() ?? '',
          subtitle: Text(entry['size']?.toString() ?? ''),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.restore),
                tooltip: context.l10n.fileHistoryRestore,
                onPressed: () => _restore(entry),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: context.l10n.commonDelete,
                onPressed: () => _delete(entry),
              ),
            ],
          ),
        );
      },
    );
  }
}
