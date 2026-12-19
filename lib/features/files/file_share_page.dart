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

  Future<void> _showCreateShareDialog() async {
    final l10n = context.l10n;
    final pathController = TextEditingController();
    final passwordController = TextEditingController();
    final expireController = TextEditingController(text: '60');
    String? resolvedTarget;
    String? resolveError;
    var resolving = false;
    try {
      final result = await showAdaptiveFormPanel<
          ({
            String path,
            int expireMinutes,
            String password,
            String? confirmedTargetPath,
          })>(
        context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setModalState) => AppFormPanel(
            title: l10n.fileShareCreateAction,
            confirmLabel: l10n.commonConfirm,
            onConfirm: () async {
              final path = pathController.text.trim();
              if (path.isEmpty) return;
              final minutes = int.tryParse(expireController.text.trim()) ?? 60;
              Navigator.of(dialogContext).pop((
                path: path,
                expireMinutes: minutes > 0 ? minutes : 60,
                password: passwordController.text,
                confirmedTargetPath: resolvedTarget,
              ));
            },
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: pathController,
                  onChanged: (_) => setModalState(() {
                    resolvedTarget = null;
                    resolveError = null;
                  }),
                  decoration: InputDecoration(
                    labelText: l10n.fileSharePathLabel,
                  ),
                ),
                const SizedBox(height: AppDesignTokens.spacingXs),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: resolving
                        ? null
                        : () async {
                            final path = pathController.text.trim();
                            if (path.isEmpty) return;
                            setModalState(() {
                              resolving = true;
                              resolveError = null;
                            });
                            try {
                              final target =
                                  await _service.resolveShareTarget(path);
                              if (!dialogContext.mounted) return;
                              setModalState(() {
                                resolvedTarget = target;
                                resolving = false;
                              });
                            } catch (e) {
                              if (!dialogContext.mounted) return;
                              setModalState(() {
                                resolveError =
                                    ErrorMessageUtils.userFacingMessage(e);
                                resolving = false;
                              });
                            }
                          },
                    icon: resolving
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.link_outlined, size: 18),
                    label: Text(l10n.fileShareResolveAction),
                  ),
                ),
                if (resolvedTarget != null && resolvedTarget!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(
                      bottom: AppDesignTokens.spacingXs,
                    ),
                    child: Text(
                      l10n.fileShareResolvedTarget(resolvedTarget!),
                      style: Theme.of(dialogContext)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: AppDesignTokens.success),
                    ),
                  ),
                if (resolveError != null)
                  Padding(
                    padding: const EdgeInsets.only(
                      bottom: AppDesignTokens.spacingXs,
                    ),
                    child: Text(
                      '${l10n.fileShareResolveFailed}: $resolveError',
                      style: Theme.of(dialogContext)
                          .textTheme
                          .bodySmall
                          ?.copyWith(
                            color: Theme.of(dialogContext).colorScheme.error,
                          ),
                    ),
                  ),
                const SizedBox(height: AppDesignTokens.spacingSm),
                TextField(
                  controller: expireController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Expire (minutes)',
                  ),
                ),
                const SizedBox(height: AppDesignTokens.spacingSm),
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: l10n.databasePasswordLabel,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      if (result == null || !mounted) return;
      await _service.createShare(
        path: result.path,
        expireMinutes: result.expireMinutes,
        password: result.password,
        confirmedTargetPath: result.confirmedTargetPath,
      );
      if (!mounted) return;
      SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
      await _loadShares();
    } catch (e, stackTrace) {
      appLogger.eWithPackage(
        'features.files.file_share',
        'create share failed',
        error: e,
        stackTrace: stackTrace,
      );
      if (mounted) {
        SnackBarUtils.showError(context, ErrorMessageUtils.userFacingMessage(e));
      }
    } finally {
      pathController.dispose();
      passwordController.dispose();
      expireController.dispose();
    }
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
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'file_share_create_fab',
        onPressed: _showCreateShareDialog,
        icon: const Icon(Icons.add_outlined),
        label: Text(context.l10n.fileShareCreateAction),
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
