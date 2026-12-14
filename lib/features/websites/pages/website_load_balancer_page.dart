import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/repositories/website_config_repository.dart';
import 'package:onepanel_client/features/websites/widgets/website_load_balancer_form_dialog.dart';
import 'package:onepanel_client/shared/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';
import 'package:onepanel_client/shared/widgets/forms/raw_config_form.dart';

enum _LoadBalancerRowAction { edit, sourceFile, delete }

/// Website load balancer detail page.
/// Mirrors frontend's website load-balance tab: upstream management.
class WebsiteLoadBalancerPage extends StatefulWidget {
  const WebsiteLoadBalancerPage({
    super.key,
    required this.websiteId,
    required this.displayName,
    this.repository,
  });

  final int websiteId;
  final String displayName;

  /// 供测试注入；生产使用默认仓库。
  final WebsiteConfigRepository? repository;

  @override
  State<WebsiteLoadBalancerPage> createState() =>
      _WebsiteLoadBalancerPageState();
}

class _WebsiteLoadBalancerPageState extends State<WebsiteLoadBalancerPage> {
  late final WebsiteConfigRepository _repository;
  List<Map<String, dynamic>> _balancers = [];
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? WebsiteConfigRepository();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final result =
          await _repository.getWebsiteLoadBalancers(widget.websiteId);
      if (mounted) {
        setState(() {
          _balancers = result;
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

  Future<void> _deleteBalancer(String name) async {
    final l10n = context.l10n;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.deleteConfirmTitle,
      message: l10n.deleteCannotUndoMessage,
      confirmLabel: l10n.commonDelete,
      isDestructive: true,
    );
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() => _isSaving = true);
    try {
      await _repository.deleteWebsiteLoadBalancer({
        'websiteID': widget.websiteId,
        'name': name,
      });
      if (!mounted) {
        return;
      }
      SnackBarUtils.showSuccess(context, l10n.commonDeleted);
      await _load();
    } catch (e, stackTrace) {
      appLogger.eWithPackage(
        'features.websites.load_balancer',
        'delete load balancer failed',
        error: e,
        stackTrace: stackTrace,
      );
      if (mounted) {
        SnackBarUtils.showError(context, l10n.commonDeleteFailed);
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _openForm({Map<String, dynamic>? existing}) async {
    if (_isSaving) {
      return;
    }
    final request = await showWebsiteLoadBalancerFormDialog(
      context,
      websiteId: widget.websiteId,
      existing: existing,
    );
    if (request == null || !mounted) {
      return;
    }
    await _submit(request, isEdit: existing != null);
  }

  Future<void> _submit(
    Map<String, dynamic> request, {
    required bool isEdit,
  }) async {
    final l10n = context.l10n;
    setState(() => _isSaving = true);
    try {
      if (isEdit) {
        await _repository.updateLoadBalancer(request);
      } else {
        await _repository.createLoadBalancer(request);
      }
      if (!mounted) {
        return;
      }
      SnackBarUtils.showSuccess(
        context,
        isEdit ? l10n.commonSaveSuccess : l10n.commonCreateSuccess,
      );
      await _load();
    } catch (e, stackTrace) {
      appLogger.eWithPackage(
        'features.websites.load_balancer',
        'save load balancer failed',
        error: e,
        stackTrace: stackTrace,
      );
      if (mounted) {
        SnackBarUtils.showError(context, l10n.commonSaveFailed);
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _editSourceFile(Map<String, dynamic> lb) async {
    final l10n = context.l10n;
    final name = (lb['name']?.toString() ?? '').trim();
    final content = lb['content']?.toString() ?? '';
    if (content.trim().isEmpty) {
      SnackBarUtils.showError(context, l10n.websitesLoadBalanceFileEmpty);
      return;
    }
    final result = await showAdaptiveFormPanel<String>(
      context,
      builder: (_) => RawConfigForm(
        title: '${l10n.websiteSourceFileLabel} - $name',
        initial: content,
      ),
    );
    if (result == null || !mounted) {
      return;
    }
    setState(() => _isSaving = true);
    try {
      await _repository.saveLoadBalancerFile(<String, dynamic>{
        'websiteID': widget.websiteId,
        'name': name,
        'content': result,
      });
      if (!mounted) {
        return;
      }
      SnackBarUtils.showSuccess(context, l10n.commonSaveSuccess);
      await _load();
    } catch (e, stackTrace) {
      appLogger.eWithPackage(
        'features.websites.load_balancer',
        'save load balancer source file failed',
        error: e,
        stackTrace: stackTrace,
      );
      if (mounted) {
        SnackBarUtils.showError(context, l10n.commonSaveFailed);
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  /// 上游调度算法名映射为本地化文案；未知值回落默认文案，与前端一致。
  String _algorithmLabel(AppLocalizations l10n, String algorithm) {
    switch (algorithm) {
      case 'ip_hash':
        return l10n.websitesLoadBalanceAlgorithmIpHash;
      case 'least_conn':
        return l10n.websitesLoadBalanceAlgorithmLeastConn;
      case 'default':
      case '':
        return l10n.websitesLoadBalanceAlgorithmDefault;
      default:
        return l10n.websitesLoadBalanceAlgorithmDefault;
    }
  }

  List<Map<String, dynamic>> _serversOf(Map<String, dynamic> lb) {
    final raw = lb['servers'];
    if (raw is! List) {
      return const <Map<String, dynamic>>[];
    }
    return raw
        .whereType<Map>()
        .map((entry) => Map<String, dynamic>.from(entry))
        .toList(growable: false);
  }

  /// 单台上游服务器摘要：地址 + 非零参数，0 值与空策略不展示。
  String _serverLine(AppLocalizations l10n, Map<String, dynamic> server) {
    final parts = <String>[server['server']?.toString() ?? '-'];
    final weight = server['weight'];
    if (weight is num && weight > 0) {
      parts.add('${l10n.websitesLoadBalanceWeightLabel}: $weight');
    }
    final failTimeout = server['failTimeout'];
    if (failTimeout is num && failTimeout > 0) {
      final unit = server['failTimeoutUnit']?.toString() ?? 's';
      parts.add(
        '${l10n.websitesLoadBalanceFailTimeoutLabel}: $failTimeout $unit',
      );
    }
    final maxFails = server['maxFails'];
    if (maxFails is num && maxFails > 0) {
      parts.add('${l10n.websitesLoadBalanceMaxFailsLabel}: $maxFails');
    }
    final maxConns = server['maxConns'];
    if (maxConns is num && maxConns > 0) {
      parts.add('${l10n.websitesLoadBalanceMaxConnsLabel}: $maxConns');
    }
    final flag = server['flag']?.toString() ?? '';
    if (flag == 'backup') {
      parts.add(
        '${l10n.websitesLoadBalanceFlagLabel}: '
        '${l10n.websitesLoadBalanceFlagBackup}',
      );
    } else if (flag == 'down') {
      parts.add(
        '${l10n.websitesLoadBalanceFlagLabel}: '
        '${l10n.websitesLoadBalanceFlagDown}',
      );
    }
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text('${widget.displayName} - ${l10n.websiteLoadBalancerTitle}'),
        actions: [
          IconButton(
            tooltip: l10n.commonRefresh,
            icon: const Icon(Icons.refresh_outlined),
            onPressed: _isSaving ? null : _load,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'website_load_balancer_create_fab',
        onPressed: _isSaving ? null : () => _openForm(),
        icon: const Icon(Icons.add_outlined),
        label: Text(l10n.websitesLoadBalanceCreateTitle),
      ),
      body: AdaptiveWidthContainer(
        maxWidth: AdaptiveLayoutSpec.of(context).contentMaxWidth,
        child: AsyncStatePageBodyWidget(
          isLoading: _isLoading,
          errorMessage: _error,
          onRetry: _load,
          child: _balancers.isEmpty
              ? ModuleEmptyStateWidget(
                  icon: Icons.balance_outlined,
                  title: l10n.websiteLoadBalancerEmpty,
                )
              : ListView.separated(
                  padding: AppDesignTokens.pagePadding +
                      shellListBottomPadding(context),
                  itemCount: _balancers.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppDesignTokens.listCardGap),
                  itemBuilder: (context, index) =>
                      _buildBalancerCard(context, _balancers[index]),
                ),
        ),
      ),
    );
  }

  Widget _buildBalancerCard(BuildContext context, Map<String, dynamic> lb) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final name = (lb['name']?.toString() ?? '').trim();
    final algorithm = (lb['algorithm']?.toString() ?? '').trim();
    final servers = _serversOf(lb);
    return AppCard(
      leading: const SectionEntryIconBadge(
        icon: Icons.balance_outlined,
        color: AppDesignTokens.accentBlue,
      ),
      title: name.isEmpty ? '-' : name,
      subtitle: Text(
        '${l10n.websitesLoadBalanceAlgorithmLabel}: '
        '${_algorithmLabel(l10n, algorithm)}',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: PopupMenuButton<_LoadBalancerRowAction>(
        tooltip: l10n.commonActionsMenu(name.isEmpty ? '-' : name),
        onSelected: (action) {
          switch (action) {
            case _LoadBalancerRowAction.edit:
              _openForm(existing: lb);
            case _LoadBalancerRowAction.sourceFile:
              _editSourceFile(lb);
            case _LoadBalancerRowAction.delete:
              _deleteBalancer(name);
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem(
            value: _LoadBalancerRowAction.edit,
            child: Text(l10n.commonEdit),
          ),
          PopupMenuItem(
            value: _LoadBalancerRowAction.sourceFile,
            child: Text(l10n.websiteSourceFileLabel),
          ),
          PopupMenuItem(
            value: _LoadBalancerRowAction.delete,
            child: Text(
              l10n.commonDelete,
              style: TextStyle(color: colorScheme.error),
            ),
          ),
        ],
      ),
      child: servers.isEmpty
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              spacing: AppDesignTokens.spacingXs,
              children: <Widget>[
                for (final server in servers)
                  Text(
                    _serverLine(l10n, server),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
    );
  }
}
