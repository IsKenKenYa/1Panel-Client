import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/repositories/website_config_repository.dart';
import 'package:onepanel_client/shared/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

enum _AuthBasicRowAction { delete }

/// Website HTTP basic authentication page.
/// Mirrors frontend's website auth-basic tab.
class WebsiteAuthBasicPage extends StatefulWidget {
  const WebsiteAuthBasicPage({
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
  State<WebsiteAuthBasicPage> createState() => _WebsiteAuthBasicPageState();
}

class _WebsiteAuthBasicPageState extends State<WebsiteAuthBasicPage> {
  late final WebsiteConfigRepository _repository;
  List<Map<String, dynamic>> _users = [];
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
      final result = await _repository.getWebsiteAuthConfig({
        'websiteId': widget.websiteId,
      });
      if (mounted) {
        final list = result['data'] as List? ?? [];
        setState(() {
          _users = list
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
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

  Future<void> _deleteUser(int userId) async {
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
    try {
      await _repository.updateWebsiteAuthConfig({
        'websiteId': widget.websiteId,
        'id': userId,
        'operate': 'delete',
      });
      if (!mounted) {
        return;
      }
      SnackBarUtils.showSuccess(context, l10n.commonDeleted);
      await _load();
    } catch (e, stackTrace) {
      appLogger.eWithPackage(
        'features.websites.auth_basic',
        'delete auth user failed',
        error: e,
        stackTrace: stackTrace,
      );
      if (mounted) {
        SnackBarUtils.showError(context, l10n.commonDeleteFailed);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text('${widget.displayName} - ${l10n.websiteAuthBasicTitle}'),
      ),
      body: AdaptiveWidthContainer(
        maxWidth: AdaptiveLayoutSpec.of(context).contentMaxWidth,
        child: AsyncStatePageBodyWidget(
          isLoading: _isLoading,
          errorMessage: _error,
          onRetry: _load,
          child: _users.isEmpty
              ? ModuleEmptyStateWidget(
                  icon: Icons.person_outline,
                  title: l10n.websiteAuthBasicEmpty,
                )
              : ListView.separated(
                  padding: AppDesignTokens.pagePadding +
                      shellListBottomPadding(context),
                  itemCount: _users.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppDesignTokens.listCardGap),
                  itemBuilder: (context, index) =>
                      _buildUserCard(context, _users[index]),
                ),
        ),
      ),
    );
  }

  Widget _buildUserCard(BuildContext context, Map<String, dynamic> user) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final username = user['username']?.toString() ?? '';
    return AppCard(
      leading: const SectionEntryIconBadge(
        icon: Icons.person_outline,
        color: AppDesignTokens.accentPurple,
      ),
      title: username,
      subtitle: Text(user['remark']?.toString() ?? ''),
      trailing: PopupMenuButton<_AuthBasicRowAction>(
        tooltip: l10n.commonActionsMenu(username),
        onSelected: (_) => _deleteUser(user['id'] as int),
        itemBuilder: (context) => [
          PopupMenuItem(
            value: _AuthBasicRowAction.delete,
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
