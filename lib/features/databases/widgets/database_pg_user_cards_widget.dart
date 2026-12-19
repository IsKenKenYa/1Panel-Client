import 'package:flutter/material.dart';

import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/data/models/database_models.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';

/// V2.6.1 PostgreSQL 用户与授权列表卡片（`/databases/pg/users*`、`/databases/pg/grants*`）。
class DatabasePgUserListCardWidget extends StatelessWidget {
  const DatabasePgUserListCardWidget({
    super.key,
    required this.users,
    required this.onCreate,
    required this.onEdit,
    required this.onChangePassword,
    required this.onSavePassword,
    required this.onGrant,
    required this.onRevoke,
    required this.onDelete,
  });

  final List<PostgresqlUser> users;
  final VoidCallback onCreate;
  final ValueChanged<PostgresqlUser> onEdit;
  final ValueChanged<PostgresqlUser> onChangePassword;
  final ValueChanged<PostgresqlUser> onSavePassword;
  final ValueChanged<PostgresqlUser> onGrant;
  final void Function(PostgresqlUser user, String databaseName) onRevoke;
  final ValueChanged<PostgresqlUser> onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isZh = Localizations.localeOf(context).languageCode == 'zh';
    final scheme = Theme.of(context).colorScheme;

    return SectionCard(
      title: l10n.databaseUserListTitle,
      padding: AppDesignTokens.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.tonalIcon(
              onPressed: onCreate,
              icon: const Icon(Icons.person_add_outlined, size: 18),
              label: Text(l10n.commonCreate),
            ),
          ),
          const SizedBox(height: AppDesignTokens.spacingSm),
          if (users.isEmpty)
            Text(l10n.commonEmpty)
          else ...[
            for (final user in users)
                  Padding(
                    padding: const EdgeInsets.only(
                      bottom: AppDesignTokens.spacingSm,
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius:
                            BorderRadius.circular(AppDesignTokens.radiusMd),
                        border: Border.all(
                          color: scheme.outlineVariant,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(AppDesignTokens.spacingSm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.person_outline, size: 20),
                                const SizedBox(width: AppDesignTokens.spacingXs),
                                Expanded(
                                  child: Text(
                                    user.username,
                                    style:
                                        Theme.of(context).textTheme.titleSmall,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (user.superUser)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      left: AppDesignTokens.spacingXs,
                                    ),
                                    child: Chip(
                                      label: Text(
                                        l10n.databaseUserSuperUserLabel,
                                      ),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  ),
                                if (user.protected)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      left: AppDesignTokens.spacingXs,
                                    ),
                                    child: Chip(
                                      label: Text(isZh ? '受保护' : 'Protected'),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  ),
                                if (!user.protected)
                                  PopupMenuButton<String>(
                                    tooltip: l10n.commonActionsMenu(
                                      user.username,
                                    ),
                                    onSelected: (value) {
                                      switch (value) {
                                        case 'edit':
                                          onEdit(user);
                                        case 'password':
                                          onChangePassword(user);
                                        case 'savePassword':
                                          onSavePassword(user);
                                        case 'grant':
                                          onGrant(user);
                                        case 'delete':
                                          onDelete(user);
                                      }
                                    },
                                    itemBuilder: (_) => [
                                      PopupMenuItem(
                                        value: 'edit',
                                        child: Text(l10n.commonEdit),
                                      ),
                                      PopupMenuItem(
                                        value: 'password',
                                        child: Text(
                                          l10n.databaseUserChangePassword,
                                        ),
                                      ),
                                      PopupMenuItem(
                                        value: 'savePassword',
                                        child: Text(
                                          isZh ? '保存密码' : 'Save Password',
                                        ),
                                      ),
                                      if (!user.superUser)
                                        PopupMenuItem(
                                          value: 'grant',
                                          child: Text(
                                            isZh ? '绑定数据库' : 'Grant Database',
                                          ),
                                        ),
                                      PopupMenuItem(
                                        value: 'delete',
                                        enabled: user.databases.isEmpty,
                                        child: Text(
                                          l10n.commonDelete,
                                          style: TextStyle(
                                            color: user.databases.isEmpty
                                                ? scheme.error
                                                : scheme.onSurface
                                                    .withValues(alpha: 0.38),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                            if (user.description.isNotEmpty) ...[
                              const SizedBox(
                                height: AppDesignTokens.spacingXs,
                              ),
                              Text(
                                user.description,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                              ),
                            ],
                            if (user.databases.isNotEmpty) ...[
                              const SizedBox(
                                height: AppDesignTokens.spacingXs,
                              ),
                              Wrap(
                                spacing: AppDesignTokens.spacingXs,
                                runSpacing: AppDesignTokens.spacingXs,
                                children: [
                                  for (final dbName in user.databases)
                                    InputChip(
                                      label: Text(dbName),
                                      onDeleted:
                                          user.protected || user.superUser
                                              ? null
                                              : () => onRevoke(user, dbName),
                                      deleteButtonTooltipMessage:
                                          isZh ? '撤销授权' : 'Revoke',
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
          ],
        ],
      ),
    );
  }
}
