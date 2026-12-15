import 'dart:math';

import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/repositories/website_config_repository.dart';
import 'package:onepanel_client/features/websites/widgets/website_auth_path_form_dialog.dart';
import 'package:onepanel_client/shared/shell/widgets/shell_list_bottom_padding.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

enum _AuthBasicRowAction { edit, delete }

/// Website HTTP basic authentication page.
///
/// Mirrors upstream `website/config/basic/auth-basic`: the list response is
/// `{enable, items: [{username, remark}]}`, deletion matches by `username`,
/// and the global switch enables or disables basic authentication.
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

class _WebsiteAuthBasicPageState extends State<WebsiteAuthBasicPage>
    with SingleTickerProviderStateMixin {
  late final WebsiteConfigRepository _repository;
  late final TabController _tabController;
  int _tabIndex = 0;
  List<Map<String, dynamic>> _users = [];
  bool _enabled = false;
  bool _isLoading = true;
  bool _isOperating = false;
  String? _error;
  List<Map<String, dynamic>> _pathUsers = [];
  bool _isPathLoading = true;
  bool _isPathOperating = false;
  String? _pathError;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? WebsiteConfigRepository();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);
    _load();
    _loadPath();
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (!mounted || _tabIndex == _tabController.index) {
      return;
    }
    setState(() => _tabIndex = _tabController.index);
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final result = await _repository.getWebsiteAuthConfig({
        'websiteID': widget.websiteId,
      });
      if (mounted) {
        final items = result['items'];
        setState(() {
          _enabled = result['enable'] == true;
          _users = items is List
              ? items
                  .whereType<Map>()
                  .map((entry) => Map<String, dynamic>.from(entry))
                  .toList()
              : <Map<String, dynamic>>[];
          _isLoading = false;
        });
      }
    } catch (e, stackTrace) {
      appLogger.eWithPackage(
        'features.websites.auth_basic',
        'load auth config failed',
        error: e,
        stackTrace: stackTrace,
      );
      if (mounted) {
        setState(() {
          _error = ErrorMessageUtils.userFacingMessage(e);
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _toggleEnable(bool enable) async {
    final l10n = context.l10n;
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.hostAuthEnableSwitch,
      message: enable
          ? l10n.hostAuthEnableConfirm.replaceAll('{0}', widget.displayName)
          : l10n.hostAuthDisableConfirm,
      confirmLabel: l10n.commonConfirm,
    );
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() => _isOperating = true);
    try {
      await _repository.updateWebsiteAuthConfig(<String, dynamic>{
        'websiteID': widget.websiteId,
        'operate': enable ? 'enable' : 'disable',
        'scope': 'root',
        'username': '',
        'password': '',
        'remark': '',
      });
      if (!mounted) {
        return;
      }
      SnackBarUtils.showSuccess(context, l10n.hostAuthSaved);
      await _load();
    } catch (e, stackTrace) {
      appLogger.eWithPackage(
        'features.websites.auth_basic',
        'toggle auth switch failed',
        error: e,
        stackTrace: stackTrace,
      );
      if (mounted) {
        SnackBarUtils.showError(context, l10n.hostAuthEnableFailed);
      }
    } finally {
      if (mounted) {
        setState(() => _isOperating = false);
      }
    }
  }

  Future<void> _openForm({Map<String, dynamic>? user}) async {
    if (_isOperating) {
      return;
    }
    final request = await showAppDialog<Map<String, dynamic>>(
      context,
      builder: (_) => _AuthUserFormDialog(
        websiteId: widget.websiteId,
        user: user,
      ),
    );
    if (request == null || !mounted) {
      return;
    }
    await _submit(request);
  }

  Future<void> _submit(Map<String, dynamic> request) async {
    final l10n = context.l10n;
    final isEdit = request['operate'] == 'edit';
    setState(() => _isOperating = true);
    try {
      await _repository.updateWebsiteAuthConfig(request);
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
        'features.websites.auth_basic',
        'save auth user failed',
        error: e,
        stackTrace: stackTrace,
      );
      if (mounted) {
        SnackBarUtils.showError(context, l10n.hostAuthSaveFailed);
      }
    } finally {
      if (mounted) {
        setState(() => _isOperating = false);
      }
    }
  }

  Future<void> _deleteUser(Map<String, dynamic> user) async {
    final l10n = context.l10n;
    final username = user['username']?.toString() ?? '';
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.commonDelete,
      message: l10n.hostAuthDeleteConfirm,
      confirmLabel: l10n.commonDelete,
      isDestructive: true,
    );
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() => _isOperating = true);
    try {
      await _repository.updateWebsiteAuthConfig(<String, dynamic>{
        'websiteID': widget.websiteId,
        'operate': 'delete',
        'scope': 'root',
        'username': username,
        'password': '',
        'remark': user['remark']?.toString() ?? '',
      });
      if (!mounted) {
        return;
      }
      SnackBarUtils.showSuccess(context, l10n.hostAuthSaved);
      await _load();
    } catch (e, stackTrace) {
      appLogger.eWithPackage(
        'features.websites.auth_basic',
        'delete auth user failed',
        error: e,
        stackTrace: stackTrace,
      );
      if (mounted) {
        SnackBarUtils.showError(context, l10n.hostAuthDeleteFailed);
      }
    } finally {
      if (mounted) {
        setState(() => _isOperating = false);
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
        bottom: TabBar(
          controller: _tabController,
          tabs: <Widget>[
            Tab(text: l10n.hostAuthScopeGlobal),
            Tab(text: l10n.hostAuthPathSectionTitle),
          ],
        ),
        actions: [
          IconButton(
            tooltip: l10n.commonRefresh,
            icon: const Icon(Icons.refresh_outlined),
            onPressed: _isOperating || _isPathOperating
                ? null
                : () {
                    _load();
                    _loadPath();
                  },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'website_auth_basic_create_fab',
        onPressed: _tabIndex == 0
            ? (_isOperating || _isLoading ? null : () => _openForm())
            : (_isPathOperating || _isPathLoading
                  ? null
                  : () => _openPathForm()),
        icon: const Icon(Icons.add_outlined),
        label: Text(_tabIndex == 0 ? l10n.hostAuthAddUser : l10n.hostAuthAddPath),
      ),
      body: AdaptiveWidthContainer(
        maxWidth: AdaptiveLayoutSpec.of(context).contentMaxWidth,
        child: TabBarView(
          controller: _tabController,
          children: <Widget>[
            _buildGlobalTab(context, l10n),
            _buildPathTab(context, l10n),
          ],
        ),
      ),
    );
  }

  Widget _buildGlobalTab(BuildContext context, AppLocalizations l10n) {
    return Column(
      children: <Widget>[
        if (_error == null && !_isLoading)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDesignTokens.spacingLg,
              AppDesignTokens.spacingSm,
              AppDesignTokens.spacingLg,
              0,
            ),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.hostAuthEnableSwitch),
              value: _enabled,
              onChanged: _isOperating || _users.isEmpty ? null : _toggleEnable,
            ),
          ),
        Expanded(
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
                    padding:
                        AppDesignTokens.pagePadding + shellListBottomPadding(context),
                    itemCount: _users.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppDesignTokens.listCardGap),
                    itemBuilder: (context, index) =>
                        _buildUserCard(context, _users[index]),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildPathTab(BuildContext context, AppLocalizations l10n) {
    return AsyncStatePageBodyWidget(
      isLoading: _isPathLoading,
      errorMessage: _pathError,
      onRetry: _loadPath,
      child: _pathUsers.isEmpty
          ? ModuleEmptyStateWidget(
              icon: Icons.lock_outline,
              title: l10n.hostAuthPathEmpty,
            )
          : ListView.separated(
              padding: AppDesignTokens.pagePadding + shellListBottomPadding(context),
              itemCount: _pathUsers.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: AppDesignTokens.listCardGap),
              itemBuilder: (context, index) =>
                  _buildPathCard(context, _pathUsers[index]),
            ),
    );
  }

  Future<void> _loadPath() async {
    setState(() {
      _isPathLoading = true;
      _pathError = null;
    });
    try {
      final result = await _repository.getPathAuthConfig({
        'websiteID': widget.websiteId,
      });
      if (mounted) {
        setState(() {
          _pathUsers = result
              .whereType<Map>()
              .map((entry) => Map<String, dynamic>.from(entry))
              .toList();
          _isPathLoading = false;
        });
      }
    } catch (e, stackTrace) {
      appLogger.eWithPackage(
        'features.websites.auth_basic',
        'load path auth config failed',
        error: e,
        stackTrace: stackTrace,
      );
      if (mounted) {
        setState(() {
          _pathError = ErrorMessageUtils.userFacingMessage(e);
          _isPathLoading = false;
        });
      }
    }
  }

  Future<void> _openPathForm({Map<String, dynamic>? existing}) async {
    if (_isPathOperating) {
      return;
    }
    final request = await showWebsiteAuthPathFormDialog(
      context,
      websiteId: widget.websiteId,
      existing: existing,
    );
    if (request == null || !mounted) {
      return;
    }
    final l10n = context.l10n;
    final isEdit = request['operate'] == 'edit';
    setState(() => _isPathOperating = true);
    try {
      await _repository.updatePathAuthConfig(request);
      if (!mounted) {
        return;
      }
      SnackBarUtils.showSuccess(
        context,
        isEdit ? l10n.commonSaveSuccess : l10n.commonCreateSuccess,
      );
      await _loadPath();
    } catch (e, stackTrace) {
      appLogger.eWithPackage(
        'features.websites.auth_basic',
        'save path auth rule failed',
        error: e,
        stackTrace: stackTrace,
      );
      if (mounted) {
        SnackBarUtils.showError(context, l10n.hostAuthSaveFailed);
      }
    } finally {
      if (mounted) {
        setState(() => _isPathOperating = false);
      }
    }
  }

  Future<void> _deletePath(Map<String, dynamic> rule) async {
    final l10n = context.l10n;
    final name = rule['name']?.toString() ?? '';
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: l10n.commonDelete,
      message: l10n.hostAuthPathDeleteConfirm.replaceAll('{0}', name),
      confirmLabel: l10n.commonDelete,
      isDestructive: true,
    );
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() => _isPathOperating = true);
    try {
      await _repository.updatePathAuthConfig(<String, dynamic>{
        'websiteID': widget.websiteId,
        'operate': 'delete',
        'name': name,
        'path': rule['path']?.toString() ?? '',
        'username': rule['username']?.toString() ?? '',
        'password': '',
        'remark': rule['remark']?.toString() ?? '',
      });
      if (!mounted) {
        return;
      }
      SnackBarUtils.showSuccess(context, l10n.hostAuthSaved);
      await _loadPath();
    } catch (e, stackTrace) {
      appLogger.eWithPackage(
        'features.websites.auth_basic',
        'delete path auth rule failed',
        error: e,
        stackTrace: stackTrace,
      );
      if (mounted) {
        SnackBarUtils.showError(context, l10n.hostAuthDeleteFailed);
      }
    } finally {
      if (mounted) {
        setState(() => _isPathOperating = false);
      }
    }
  }

  Widget _buildPathCard(BuildContext context, Map<String, dynamic> rule) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final name = rule['name']?.toString() ?? '';
    final path = rule['path']?.toString() ?? '';
    final username = rule['username']?.toString() ?? '';
    final remark = rule['remark']?.toString() ?? '';
    final subtitle = remark.isEmpty
        ? '$path · $username'
        : '$path · $username · $remark';
    return AppCard(
      leading: const SectionEntryIconBadge(
        icon: Icons.lock_outline,
        color: AppDesignTokens.accentOrange,
      ),
      title: name,
      subtitle: Text(subtitle),
      trailing: PopupMenuButton<_AuthBasicRowAction>(
        tooltip: l10n.commonActionsMenu(name),
        onSelected: (action) {
          switch (action) {
            case _AuthBasicRowAction.edit:
              _openPathForm(existing: rule);
            case _AuthBasicRowAction.delete:
              _deletePath(rule);
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem(
            value: _AuthBasicRowAction.edit,
            child: Text(l10n.commonEdit),
          ),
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
        onSelected: (action) {
          switch (action) {
            case _AuthBasicRowAction.edit:
              _openForm(user: user);
            case _AuthBasicRowAction.delete:
              _deleteUser(user);
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem(
            value: _AuthBasicRowAction.edit,
            child: Text(l10n.commonEdit),
          ),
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

/// 基础认证用户表单：用户名在编辑时固定，密码在编辑时也需要重新填写，
/// 可使用随机密码按钮生成长度 16 的密码。
class _AuthUserFormDialog extends StatefulWidget {
  const _AuthUserFormDialog({required this.websiteId, this.user});

  final int websiteId;
  final Map<String, dynamic>? user;

  @override
  State<_AuthUserFormDialog> createState() => _AuthUserFormDialogState();
}

class _AuthUserFormDialogState extends State<_AuthUserFormDialog> {
  static const String _randomChars =
      'ABCDEFGHJKMNPQRSTWXYZabcdefhijkmnprstwxyz2345678';
  static final RegExp _passwordPattern =
      RegExp(r'^[a-zA-Z0-9_\-\.@$!%*?&]{1,72}$');

  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _remarkController = TextEditingController();

  String? _usernameError;
  String? _passwordError;
  bool _obscurePassword = true;

  bool get _isEdit => widget.user != null;

  @override
  void initState() {
    super.initState();
    final user = widget.user;
    if (user != null) {
      _usernameController.text = user['username']?.toString() ?? '';
      _remarkController.text = user['remark']?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _remarkController.dispose();
    super.dispose();
  }

  String _randomPassword([int length = 16]) {
    final random = Random.secure();
    return List<String>.generate(
      length,
      (_) => _randomChars[random.nextInt(_randomChars.length)],
    ).join();
  }

  void _submit(AppLocalizations l10n) {
    final username = _usernameController.text.trim();
    final password = _passwordController.text;
    final remark = _remarkController.text.trim();
    setState(() {
      _usernameError = username.isEmpty ? l10n.hostAuthUsernameRequired : null;
      _passwordError = password.isEmpty
          ? l10n.hostAuthPasswordRequired
          : (!_passwordPattern.hasMatch(password)
              ? l10n.hostAuthPasswordInvalid
              : null);
    });
    if (_usernameError != null || _passwordError != null) {
      return;
    }
    Navigator.of(context).pop(<String, dynamic>{
      'websiteID': widget.websiteId,
      'operate': _isEdit ? 'edit' : 'create',
      'scope': 'root',
      'username': username,
      'password': password,
      'remark': remark,
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppFormDialog(
      title: _isEdit ? l10n.commonEdit : l10n.hostAuthAddUser,
      onConfirm: () async => _submit(l10n),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (_isEdit) ...<Widget>[
            Text(
              l10n.hostAuthEditHelper,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: AppDesignTokens.spacingMd),
          ],
              TextField(
                controller: _usernameController,
                enabled: !_isEdit,
                decoration: InputDecoration(
                  labelText: l10n.commonUsername,
                  errorText: _usernameError,
                ),
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  labelText: l10n.commonPassword,
                  errorText: _passwordError,
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      IconButton(
                        tooltip: l10n.hostAuthRandom,
                        icon: const Icon(Icons.casino_outlined),
                        onPressed: () => setState(() {
                          _passwordController.text = _randomPassword();
                          _passwordError = null;
                        }),
                      ),
                      IconButton(
                        tooltip: _obscurePassword
                            ? l10n.commonShow
                            : l10n.commonHide,
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDesignTokens.spacingMd),
              TextField(
                controller: _remarkController,
                decoration: InputDecoration(labelText: l10n.hostAuthRemark),
              ),
        ],
      ),
    );
  }
}
