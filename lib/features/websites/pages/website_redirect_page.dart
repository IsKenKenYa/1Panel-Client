import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/repositories/website_config_repository.dart';
import 'package:onepanel_client/shared/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

enum _RedirectRowAction { delete }

/// Website redirect rules configuration page.
/// Mirrors frontend's website redirect tab.
class WebsiteRedirectPage extends StatefulWidget {
  const WebsiteRedirectPage({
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
  State<WebsiteRedirectPage> createState() => _WebsiteRedirectPageState();
}

class _WebsiteRedirectPageState extends State<WebsiteRedirectPage> {
  late final WebsiteConfigRepository _repo;
  List<Map<String, dynamic>> _rules = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? WebsiteConfigRepository();
    _loadRules();
  }

  Future<void> _loadRules() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final result = await _repo.getRedirectRules(widget.websiteId);
      if (mounted) {
        setState(() {
          _rules = result;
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

  Future<void> _deleteRule(int ruleId) async {
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: context.l10n.deleteConfirmTitle,
      message: context.l10n.deleteCannotUndoMessage,
      confirmLabel: context.l10n.commonDelete,
      isDestructive: true,
    );
    if (!confirmed || !mounted) {
      return;
    }
    try {
      await _repo.deleteRedirectRule(
        websiteId: widget.websiteId,
        ruleId: ruleId,
      );
      if (mounted) {
        await _loadRules();
      }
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
        title: Text('${widget.displayName} - ${l10n.websiteRedirectTitle}'),
      ),
      body: AdaptiveWidthContainer(
        maxWidth: AdaptiveLayoutSpec.of(context).contentMaxWidth,
        child: AsyncStatePageBodyWidget(
          isLoading: _isLoading,
          errorMessage: _error,
          onRetry: _loadRules,
          child: _rules.isEmpty
              ? ModuleEmptyStateWidget(
                  icon: Icons.alt_route_outlined,
                  title: l10n.websiteRedirectEmpty,
                )
              : ListView.separated(
                  padding: AppDesignTokens.pagePadding +
                      shellListBottomPadding(context),
                  itemCount: _rules.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppDesignTokens.listCardGap),
                  itemBuilder: (context, index) =>
                      _buildRuleCard(context, _rules[index]),
                ),
        ),
      ),
    );
  }

  Widget _buildRuleCard(BuildContext context, Map<String, dynamic> rule) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final source = rule['source']?.toString() ?? '';
    return AppCard(
      leading: const SectionEntryIconBadge(
        icon: Icons.alt_route_outlined,
        color: AppDesignTokens.accentCyan,
      ),
      title: source,
      subtitle: Text('-> ${rule['target'] ?? ''} (${rule['type'] ?? '301'})'),
      trailing: PopupMenuButton<_RedirectRowAction>(
        tooltip: l10n.commonActionsMenu(source),
        onSelected: (_) => _deleteRule(rule['id'] as int),
        itemBuilder: (context) => [
          PopupMenuItem(
            value: _RedirectRowAction.delete,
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
