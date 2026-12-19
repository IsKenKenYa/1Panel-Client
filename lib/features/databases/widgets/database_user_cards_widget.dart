import 'package:flutter/material.dart';

import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/data/models/database_models.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';

class DatabaseUserCurrentCardWidget extends StatelessWidget {
  const DatabaseUserCurrentCardWidget({
    super.key,
    required this.currentUsername,
  });

  final String? currentUsername;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SectionCard(
      title: l10n.databaseUserCurrentLabel,
      padding: AppDesignTokens.cardPadding,
      child: Text(
        currentUsername?.isNotEmpty == true
            ? currentUsername!
            : l10n.databaseUserNoBinding,
      ),
    );
  }
}

class DatabaseBindUserCardWidget extends StatelessWidget {
  const DatabaseBindUserCardWidget({
    super.key,
    required this.item,
    required this.usernameController,
    required this.passwordController,
    required this.permissionController,
    required this.bindSuperUser,
    required this.onBindSuperUserChanged,
    required this.onSubmit,
  });

  final DatabaseListItem item;
  final TextEditingController usernameController;
  final TextEditingController passwordController;
  final TextEditingController permissionController;
  final bool bindSuperUser;
  final ValueChanged<bool> onBindSuperUserChanged;
  final Future<void> Function() onSubmit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SectionCard(
      title: l10n.databaseBindUserAction,
      padding: AppDesignTokens.cardPadding,
      child: Column(
        children: [
          TextField(
            controller: usernameController,
            decoration: InputDecoration(labelText: l10n.databaseUsernameLabel),
          ),
          const SizedBox(height: AppDesignTokens.spacingMd),
          TextField(
            controller: passwordController,
            obscureText: true,
            decoration: InputDecoration(labelText: l10n.databasePasswordLabel),
          ),
          const SizedBox(height: AppDesignTokens.spacingMd),
          if (item.scope == DatabaseScope.mysql)
            TextField(
              controller: permissionController,
              decoration:
                  InputDecoration(labelText: l10n.databaseUserPermissionLabel),
            ),
          if (item.scope == DatabaseScope.postgresql)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.databaseUserSuperUserLabel),
              value: bindSuperUser,
              onChanged: onBindSuperUserChanged,
            ),
          const SizedBox(height: AppDesignTokens.spacingMd),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: onSubmit,
              child: Text(l10n.databaseUserBindAction),
            ),
          ),
        ],
      ),
    );
  }
}

class DatabasePrivilegeCardWidget extends StatelessWidget {
  const DatabasePrivilegeCardWidget({
    super.key,
    required this.currentUsername,
    required this.privilegeSuperUser,
    required this.onPrivilegeChanged,
    required this.onSubmit,
  });

  final String? currentUsername;
  final bool privilegeSuperUser;
  final ValueChanged<bool> onPrivilegeChanged;
  final Future<void> Function() onSubmit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SectionCard(
      title: l10n.databaseUserPrivilegesAction,
      padding: AppDesignTokens.cardPadding,
      child: currentUsername?.isNotEmpty == true
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${l10n.databaseUsernameLabel}: $currentUsername'),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.databaseUserSuperUserLabel),
                  value: privilegeSuperUser,
                  onChanged: onPrivilegeChanged,
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    onPressed: onSubmit,
                    child: Text(l10n.databaseUserPrivilegesAction),
                  ),
                ),
              ],
            )
          : Text(l10n.databasePrivilegeUnavailable),
    );
  }
}

/// V2 新体系：MySQL 用户列表卡（/databases/users/search）与改密影响检测入口。
class DatabaseUserListCardWidget extends StatelessWidget {
  const DatabaseUserListCardWidget({
    super.key,
    required this.users,
    required this.onChangePassword,
    required this.onDelete,
    this.onCheckPassword,
    this.item,
  });

  final List<Map<String, dynamic>> users;
  final void Function(Map<String, dynamic> user) onChangePassword;
  final void Function(Map<String, dynamic> user) onDelete;
  final void Function(Map<String, dynamic> user)? onCheckPassword;
  final DatabaseListItem? item;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final currentItem = item;
    return SectionCard(
      title: l10n.databaseUserListTitle,
      padding: AppDesignTokens.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (currentItem != null) ...[
            DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppDesignTokens.radiusMd),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppDesignTokens.spacingSm),
                child: Wrap(
                  spacing: AppDesignTokens.spacingMd,
                  runSpacing: AppDesignTokens.spacingXs,
                  children: [
                    Text(
                      '${l10n.databaseNameLabel}: ${currentItem.name}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(
                      '${l10n.databaseMysqlHostLabel}: ${(currentItem.address ?? '').isNotEmpty ? currentItem.address! : currentItem.source}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if ((currentItem.username ?? '').isNotEmpty)
                      Text(
                        '${l10n.databaseUsernameLabel}: ${currentItem.username!}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppDesignTokens.spacingSm),
          ],
          if (users.isEmpty)
            Text(l10n.commonEmpty)
          else
            for (final user in users)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.person_outline),
                title: Row(
                  children: [
                    Expanded(
                      child: Text(
                        user['username']?.toString() ?? '-',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if ((user['host']?.toString() ?? '').isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppDesignTokens.spacingSm,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHighest,
                          borderRadius:
                              BorderRadius.circular(AppDesignTokens.radiusSm),
                        ),
                        child: Text(
                          user['host']!.toString(),
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                  ],
                ),
                subtitle: (user['description']?.toString() ?? '').isNotEmpty
                    ? Text(user['description']!.toString())
                    : null,
                trailing: PopupMenuButton<String>(
                  tooltip: l10n.commonActionsMenu(
                    user['username']?.toString() ?? '-',
                  ),
                  onSelected: (value) {
                    if (value == 'check') onCheckPassword?.call(user);
                    if (value == 'password') onChangePassword(user);
                    if (value == 'delete') onDelete(user);
                  },
                  itemBuilder: (context) => [
                    if (onCheckPassword != null)
                      PopupMenuItem(
                        value: 'check',
                        child: Text(l10n.databaseMysqlCheckPassword),
                      ),
                    PopupMenuItem(
                      value: 'password',
                      child: Text(l10n.databaseUserChangePassword),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(
                        l10n.commonDelete,
                        style: TextStyle(color: scheme.error),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
