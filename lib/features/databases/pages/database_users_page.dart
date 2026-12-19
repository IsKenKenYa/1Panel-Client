import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/snackbar_utils.dart';
import 'package:onepanel_client/data/models/database_models.dart';
import 'package:onepanel_client/core/services/databases/database_support.dart';
import 'package:onepanel_client/features/databases/providers/database_users_provider.dart';
import 'package:onepanel_client/core/services/databases/database_user_service.dart';
import 'package:onepanel_client/features/databases/widgets/database_page_feedback_widget.dart';
import 'package:onepanel_client/features/databases/widgets/database_pg_user_cards_widget.dart';
import 'package:onepanel_client/features/databases/widgets/database_summary_card_widget.dart';
import 'package:onepanel_client/features/databases/widgets/database_user_cards_widget.dart';

class DatabaseUsersPage extends StatelessWidget {
  const DatabaseUsersPage({
    super.key,
    required this.item,
    this.service,
  });

  final DatabaseListItem item;
  final DatabaseUserService? service;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => DatabaseUsersProvider(
        item: item,
        service: service,
      )..load(),
      child: _DatabaseUsersPageView(item: item),
    );
  }
}

class _DatabaseUsersPageView extends StatefulWidget {
  const _DatabaseUsersPageView({required this.item});

  final DatabaseListItem item;

  @override
  State<_DatabaseUsersPageView> createState() => _DatabaseUsersPageViewState();
}

class _DatabaseUsersPageViewState extends State<_DatabaseUsersPageView> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _permissionController = TextEditingController(text: '%');
  bool _bindSuperUser = false;
  bool _privilegeSuperUser = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _permissionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DatabaseUsersProvider>();
    final l10n = context.l10n;
    final state = provider.state;
    final userContext = state.context;
    final currentUsername =
        userContext?.currentUsername ?? widget.item.username;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(title: Text(l10n.databaseUsersPageTitle)),
      body: !databaseSupportsUserManagement(widget.item.scope)
          ? DatabasePageUnsupportedWidget(
              message: l10n.databaseUserUnsupported,
            )
          : state.isLoading && userContext == null
              ? const Center(child: CircularProgressIndicator())
              : state.error != null && userContext == null
                  ? ModuleErrorStateWidget(
                      message: state.error,
                      onRetry: provider.load,
                    )
                  : PartialErrorToastListener(
                      errorMessage: state.error,
                      hasCachedData: userContext != null,
                      onRetry: provider.load,
                      child: ListView(
                      padding: AppDesignTokens.scrollPagePadding(context),
                      children: [
                        DatabaseSummaryCardWidget(item: widget.item),
                        const SizedBox(height: AppDesignTokens.spacingMd),
                        DatabaseUserCurrentCardWidget(
                          currentUsername: currentUsername,
                        ),
                        const SizedBox(height: AppDesignTokens.spacingMd),
                        if (widget.item.scope == DatabaseScope.mysql) ...[
                          DatabaseUserListCardWidget(
                            item: widget.item,
                            users: state.users,
                            onCheckPassword: (user) =>
                                _checkMysqlPassword(context, provider, user),
                            onChangePassword: (user) =>
                                _changePassword(context, provider, user),
                            onDelete: (user) =>
                                _deleteUser(context, provider, user),
                          ),
                          const SizedBox(height: AppDesignTokens.spacingMd),
                        ],
                        if (widget.item.scope == DatabaseScope.postgresql) ...[
                          DatabasePgUserListCardWidget(
                            users: state.pgUsers,
                            onCreate: () => _createPgUser(context, provider),
                            onEdit: (user) =>
                                _editPgUser(context, provider, user),
                            onChangePassword: (user) =>
                                _changePgPassword(context, provider, user),
                            onSavePassword: (user) =>
                                _savePgPassword(context, provider, user),
                            onGrant: (user) =>
                                _grantPgUser(context, provider, user),
                            onRevoke: (user, dbName) =>
                                _revokePgUser(context, provider, user, dbName),
                            onDelete: (user) =>
                                _deletePgUser(context, provider, user),
                          ),
                          const SizedBox(height: AppDesignTokens.spacingMd),
                        ],
                        DatabaseBindUserCardWidget(
                          item: widget.item,
                          usernameController: _usernameController,
                          passwordController: _passwordController,
                          permissionController: _permissionController,
                          bindSuperUser: _bindSuperUser,
                          onBindSuperUserChanged: (value) {
                            setState(() => _bindSuperUser = value);
                          },
                          onSubmit: () => _submitBind(context, provider),
                        ),
                        if (databaseSupportsPrivilegeManagement(
                            widget.item.scope)) ...[
                          const SizedBox(height: AppDesignTokens.spacingMd),
                          DatabasePrivilegeCardWidget(
                            currentUsername: currentUsername,
                            privilegeSuperUser: _privilegeSuperUser,
                            onPrivilegeChanged: (value) {
                              setState(() => _privilegeSuperUser = value);
                            },
                            onSubmit: () => _submitPrivileges(
                              context,
                              provider,
                            ),
                          ),
                        ],
                      ],
                    ),
                    ),
    );
  }

  Future<void> _submitBind(
    BuildContext context,
    DatabaseUsersProvider provider,
  ) async {
    final ok = await provider.bindUser(
      username: _usernameController.text.trim(),
      password: _passwordController.text.trim(),
      permission: _permissionController.text.trim(),
      superUser: _bindSuperUser,
    );
    if (ok) {
      _usernameController.clear();
      _passwordController.clear();
      if (widget.item.scope == DatabaseScope.postgresql && mounted) {
        setState(() => _privilegeSuperUser = _bindSuperUser);
      }
    }
  }

  Future<void> _checkMysqlPassword(
    BuildContext context,
    DatabaseUsersProvider provider,
    Map<String, dynamic> user,
  ) async {
    final l10n = context.l10n;
    final isZh = Localizations.localeOf(context).languageCode == 'zh';
    final host = user['host']?.toString() ?? '%';
    final affected = await provider.checkMysqlUserPassword(
      user: user,
      newHost: host,
    );
    if (!context.mounted) return;
    if (provider.state.error != null) {
      SnackBarUtils.showError(context, provider.state.error!);
      return;
    }
    if (affected.isEmpty) {
      SnackBarUtils.showSuccess(context, l10n.databaseMysqlNoAffectedApps);
      return;
    }
    SnackBarUtils.showInfo(
      context,
      isZh
          ? '受影响应用：${affected.join(', ')}'
          : 'Affected apps: ${affected.join(', ')}',
    );
  }

  Future<void> _changePassword(
    BuildContext context,
    DatabaseUsersProvider provider,
    Map<String, dynamic> user,
  ) async {
    final isZh = Localizations.localeOf(context).languageCode == 'zh';
    final host = user['host']?.toString() ?? '%';
    final affected = await provider.checkMysqlUserPassword(
      user: user,
      newHost: host,
    );
    if (!context.mounted) return;
    if (affected.isNotEmpty) {
      final confirmed = await ConfirmActionSheetWidget.show(
        context,
        title: context.l10n.databaseUserChangePassword,
        message: isZh
            ? '以下应用使用此用户，修改密码后将同步更新：${affected.join(', ')}'
            : 'Affected apps will be synced: ${affected.join(', ')}',
        confirmLabel: context.l10n.commonConfirm,
      );
      if (confirmed != true || !context.mounted) return;
    }
    final password = await showAppTextInputDialog(
      context,
      title: context.l10n.databaseUserChangePassword,
      labelText: context.l10n.databaseUserNewPasswordLabel,
      obscureText: true,
      trim: false,
      allowEmpty: true,
    );
    if (password == null || password.isEmpty || !context.mounted) return;
    final ok =
        await provider.changeMysqlUserPassword(user: user, password: password);
    if (!context.mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, context.l10n.commonSaveSuccess);
    } else if (provider.state.error != null) {
      SnackBarUtils.showError(context, provider.state.error!);
    }
  }

  Future<void> _createPgUser(
    BuildContext context,
    DatabaseUsersProvider provider,
  ) async {
    final isZh = Localizations.localeOf(context).languageCode == 'zh';
    final result = await showAdaptiveFormPanel<
        ({
          String username,
          String password,
          String description,
          bool superUser,
        })>(
      context,
      builder: (_) => _PgUserFormDialog(isZh: isZh),
    );
    if (result == null || !context.mounted) return;
    final ok = await provider.createPostgresqlUser(
      username: result.username,
      password: result.password,
      description: result.description,
      superUser: result.superUser,
    );
    if (!context.mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, context.l10n.commonSaveSuccess);
    } else if (provider.state.error != null) {
      SnackBarUtils.showError(context, provider.state.error!);
    }
  }

  Future<void> _editPgUser(
    BuildContext context,
    DatabaseUsersProvider provider,
    PostgresqlUser user,
  ) async {
    final isZh = Localizations.localeOf(context).languageCode == 'zh';
    final result = await showAdaptiveFormPanel<
        ({
          String username,
          String password,
          String description,
          bool superUser,
        })>(
      context,
      builder: (_) => _PgUserFormDialog(isZh: isZh, existing: user),
    );
    if (result == null || !context.mounted) return;
    final ok = await provider.updatePostgresqlUser(
      username: user.username,
      description: result.description,
      superUser: result.superUser,
    );
    if (!context.mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, context.l10n.commonSaveSuccess);
    } else if (provider.state.error != null) {
      SnackBarUtils.showError(context, provider.state.error!);
    }
  }

  Future<void> _changePgPassword(
    BuildContext context,
    DatabaseUsersProvider provider,
    PostgresqlUser user,
  ) async {
    final isZh = Localizations.localeOf(context).languageCode == 'zh';
    final affected =
        await provider.checkPostgresqlUserPassword(user.username);
    if (!context.mounted) return;
    if (affected.isNotEmpty) {
      final confirmed = await ConfirmActionSheetWidget.show(
        context,
        title: context.l10n.databaseUserChangePassword,
        message: isZh
            ? '以下应用使用此用户，修改密码后将同步更新：${affected.join(', ')}'
            : 'Affected apps will be synced: ${affected.join(', ')}',
        confirmLabel: context.l10n.commonConfirm,
      );
      if (confirmed != true || !context.mounted) return;
    }
    final password = await showAppTextInputDialog(
      context,
      title: context.l10n.databaseUserChangePassword,
      labelText: context.l10n.databaseUserNewPasswordLabel,
      obscureText: true,
      trim: false,
      allowEmpty: true,
    );
    if (password == null || password.isEmpty || !context.mounted) return;
    final ok = await provider.changePostgresqlUserPassword(
      username: user.username,
      password: password,
    );
    if (!context.mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, context.l10n.commonSaveSuccess);
    } else if (provider.state.error != null) {
      SnackBarUtils.showError(context, provider.state.error!);
    }
  }

  Future<void> _savePgPassword(
    BuildContext context,
    DatabaseUsersProvider provider,
    PostgresqlUser user,
  ) async {
    final password = await showAppTextInputDialog(
      context,
      title: context.l10n.databasePgUserSavePasswordTitle,
      labelText: context.l10n.databasePasswordLabel,
      obscureText: true,
      trim: false,
      allowEmpty: true,
    );
    if (password == null || password.isEmpty || !context.mounted) return;
    final ok = await provider.savePostgresqlUserPassword(
      username: user.username,
      password: password,
    );
    if (!context.mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, context.l10n.commonSaveSuccess);
    } else if (provider.state.error != null) {
      SnackBarUtils.showError(context, provider.state.error!);
    }
  }

  Future<void> _grantPgUser(
    BuildContext context,
    DatabaseUsersProvider provider,
    PostgresqlUser user,
  ) async {
    final dbName = await showAppTextInputDialog(
      context,
      title: context.l10n.databasePgUserGrantDatabase,
      labelText: context.l10n.databasePgUserDatabaseNameLabel,
      initialValue: widget.item.name,
    );
    if (dbName == null || dbName.trim().isEmpty || !context.mounted) return;
    final ok = await provider.grantPostgresqlUser(
      name: dbName.trim(),
      username: user.username,
    );
    if (!context.mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, context.l10n.commonSaveSuccess);
    } else if (provider.state.error != null) {
      SnackBarUtils.showError(context, provider.state.error!);
    }
  }

  Future<void> _revokePgUser(
    BuildContext context,
    DatabaseUsersProvider provider,
    PostgresqlUser user,
    String dbName,
  ) async {
    final isZh = Localizations.localeOf(context).languageCode == 'zh';
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: context.l10n.databasePgUserRevokeGrantTitle,
      message: isZh
          ? '确认撤销用户 ${user.username} 对数据库 $dbName 的授权吗？'
          : 'Revoke user ${user.username} access to database $dbName?',
      confirmLabel: context.l10n.commonConfirm,
      isDestructive: true,
    );
    if (confirmed != true || !context.mounted) return;
    final ok = await provider.revokePostgresqlUser(
      name: dbName,
      username: user.username,
    );
    if (!context.mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, context.l10n.commonSaveSuccess);
    } else if (provider.state.error != null) {
      SnackBarUtils.showError(context, provider.state.error!);
    }
  }

  Future<void> _deletePgUser(
    BuildContext context,
    DatabaseUsersProvider provider,
    PostgresqlUser user,
  ) async {
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: context.l10n.commonDelete,
      message: context.l10n.databaseUserDeleteConfirm(user.username),
      confirmLabel: context.l10n.commonDelete,
      isDestructive: true,
    );
    if (confirmed != true || !context.mounted) return;
    final ok = await provider.deletePostgresqlUser(user.username);
    if (!context.mounted) return;
    if (ok) {
      SnackBarUtils.showSuccess(context, context.l10n.commonSaveSuccess);
    } else if (provider.state.error != null) {
      SnackBarUtils.showError(context, provider.state.error!);
    }
  }

  Future<void> _deleteUser(
    BuildContext context,
    DatabaseUsersProvider provider,
    Map<String, dynamic> user,
  ) async {
    final name = user['username']?.toString() ?? '';
    final confirmed = await ConfirmActionSheetWidget.show(
      context,
      title: context.l10n.commonDelete,
      message: context.l10n.databaseUserDeleteConfirm(name),
      confirmLabel: context.l10n.commonDelete,
      isDestructive: true,
    );
    if (confirmed != true) return;
    await provider.deleteMysqlUser(user);
  }

  Future<void> _submitPrivileges(
    BuildContext context,
    DatabaseUsersProvider provider,
  ) async {
    await provider.updatePrivileges(superUser: _privilegeSuperUser);
  }
}

class _PgUserFormDialog extends StatefulWidget {
  const _PgUserFormDialog({
    required this.isZh,
    this.existing,
  });

  final bool isZh;
  final PostgresqlUser? existing;

  @override
  State<_PgUserFormDialog> createState() => _PgUserFormDialogState();
}

class _PgUserFormDialogState extends State<_PgUserFormDialog> {
  late final TextEditingController _usernameController;
  final _passwordController = TextEditingController();
  late final TextEditingController _descriptionController;
  late bool _superUser;

  @override
  void initState() {
    super.initState();
    _usernameController =
        TextEditingController(text: widget.existing?.username ?? '');
    _descriptionController =
        TextEditingController(text: widget.existing?.description ?? '');
    _superUser = widget.existing?.superUser ?? false;
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isEdit = widget.existing != null;
    return AppFormPanel(
      title: isEdit ? l10n.commonEdit : l10n.commonCreate,
      onConfirm: () async {
        final username = _usernameController.text.trim();
        final password = _passwordController.text;
        if (username.isEmpty) return;
        if (!isEdit && password.isEmpty) return;
        Navigator.of(context).pop((
          username: username,
          password: password,
          description: _descriptionController.text.trim(),
          superUser: _superUser,
        ));
      },
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _usernameController,
            enabled: !isEdit,
            decoration: InputDecoration(labelText: l10n.databaseUsernameLabel),
          ),
          if (!isEdit) ...[
            const SizedBox(height: AppDesignTokens.spacingSm),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration:
                  InputDecoration(labelText: l10n.databasePasswordLabel),
            ),
          ],
          const SizedBox(height: AppDesignTokens.spacingSm),
          TextField(
            controller: _descriptionController,
            decoration: InputDecoration(labelText: l10n.commonDescription),
          ),
          const SizedBox(height: AppDesignTokens.spacingSm),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.databaseUserSuperUserLabel),
            value: _superUser,
            onChanged: (value) => setState(() => _superUser = value),
          ),
        ],
      ),
    );
  }
}
