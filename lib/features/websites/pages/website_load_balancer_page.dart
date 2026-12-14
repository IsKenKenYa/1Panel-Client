import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/repositories/website_config_repository.dart';
import 'package:onepanel_client/shared/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

enum _LoadBalancerRowAction { delete }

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

  Future<void> _deleteBalancer(int id) async {
    try {
      await _repository.deleteWebsiteLoadBalancer({'id': id});
      if (!mounted) {
        return;
      }
      SnackBarUtils.showSuccess(context, context.l10n.commonDeleted);
      await _load();
    } catch (e) {
      if (mounted) {
        SnackBarUtils.showError(context, context.l10n.commonDeleteFailed);
      }
    }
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
            onPressed: _load,
          ),
        ],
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
    final server = lb['server']?.toString() ?? '';
    final summary =
        '${l10n.websitesLoadBalanceWeightLabel}: ${lb['weight'] ?? 1} · '
        '${l10n.websitesLoadBalanceMaxFailsLabel}: ${lb['maxFails'] ?? 0} · '
        '${l10n.websitesLoadBalanceFailTimeoutLabel}: ${lb['failTimeout'] ?? '10s'}';
    return AppCard(
      leading: const SectionEntryIconBadge(
        icon: Icons.balance_outlined,
        color: AppDesignTokens.accentBlue,
      ),
      title: server,
      subtitle: Text(
        summary,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: PopupMenuButton<_LoadBalancerRowAction>(
        tooltip: l10n.commonActionsMenu(server),
        onSelected: (_) => _deleteBalancer(lb['id'] as int),
        itemBuilder: (context) => [
          PopupMenuItem(
            value: _LoadBalancerRowAction.delete,
            child: Text(
              l10n.commonDelete,
              style: TextStyle(color: colorScheme.error),
            ),
          ),
        ],
      ),
    );
  }
}
