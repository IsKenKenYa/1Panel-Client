import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/services/files/file_transfer_service.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

/// File share management page.
/// Mirrors frontend's file share list: create/delete/search shared links.
class FileSharePage extends StatefulWidget {
  const FileSharePage({super.key, this.service});

  /// 可选服务注入，用于固定数据与错误状态回归。
  final FileTransferService? service;

  @override
  State<FileSharePage> createState() => _FileSharePageState();
}

class _FileSharePageState extends State<FileSharePage> {
  late final FileTransferService _service;
  List<Map<String, dynamic>> _shares = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? FileTransferService();
    _loadShares();
  }

  Future<void> _loadShares() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final result = await _service.searchShares();
      if (mounted) setState(() { _shares = result; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = ErrorMessageUtils.userFacingMessage(e); _isLoading = false; });
    }
  }

  Future<void> _deleteShare(String path) async {
    try {
      await _service.deleteShare(path);
      if (!mounted) return;
      SnackBarUtils.showSuccess(context, context.l10n.commonDeleted);
      await _loadShares();
    } catch (e, stackTrace) {
      appLogger.eWithPackage(
        'features.files.file_share',
        'delete share failed',
        error: e,
        stackTrace: stackTrace,
      );
      if (mounted) SnackBarUtils.showError(context, context.l10n.commonDeleteFailed);
    }
  }

  Future<void> _showShareDetail(String path) async {
    final detail = await _service.getShareDetail(path);
    if (!mounted) {
      return;
    }
    final rows = detail.entries
        .map(
          (entry) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    entry.key,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                Expanded(
                  child: Text(entry.value?.toString() ?? ''),
                ),
              ],
            ),
          ),
        )
        .toList(growable: false);
    await showAppFormSheet<void>(
      context,
      title: context.l10n.fileShareTitle,
      builder: (_) => SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: rows,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title:  Text(context.l10n.fileShareTitle),
        actions: [
          IconButton(tooltip: context.l10n.commonRefresh, icon: const Icon(Icons.refresh_outlined), onPressed: _loadShares),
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
      return ModuleErrorStateWidget(message: _error, onRetry: _loadShares);
    }
    if (_shares.isEmpty) {
      return ModuleEmptyStateWidget(
        icon: Icons.share_outlined,
        title: context.l10n.fileShareEmpty,
      );
    }
    return ListView.separated(
      padding: AppDesignTokens.pagePadding,
      itemCount: _shares.length,
      separatorBuilder: (_, _) =>
          const SizedBox(height: AppDesignTokens.listCardGap),
      itemBuilder: (context, index) {
        final share = _shares[index];
        return AppCard(
          leading: const SectionEntryIconBadge(
            icon: Icons.share_outlined,
            color: AppDesignTokens.accentBlue,
          ),
          title: share['name']?.toString() ?? '',
          subtitle: Text(share['path']?.toString() ?? ''),
          onTap: () => _showShareDetail(share['path'] as String),
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: context.l10n.commonDelete,
            onPressed: () => _deleteShare(share['path'] as String),
          ),
        );
      },
    );
  }
}
