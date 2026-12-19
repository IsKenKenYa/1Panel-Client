import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/utils/platform_utils.dart';
import 'package:onepanel_client/data/models/website_models.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

enum WebsiteListAction {
  start,
  stop,
  restart,
  favorite,
  moveUp,
  moveDown,
  delete,
}

class WebsiteListItemCard extends StatelessWidget {
  const WebsiteListItemCard({
    super.key,
    required this.website,
    required this.selectionMode,
    required this.selected,
    required this.onTap,
    required this.onSelectedChanged,
    required this.onAction,
    this.canMoveUp = false,
    this.canMoveDown = false,
  });

  final WebsiteInfo website;
  final bool selectionMode;
  final bool selected;
  final VoidCallback onTap;
  final ValueChanged<bool> onSelectedChanged;
  final void Function(WebsiteListAction action) onAction;
  final bool canMoveUp;
  final bool canMoveDown;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
    final isRunning = website.status?.toLowerCase() == 'running';
    final isFavorite = website.favorite == true;
    final statusText =
        isRunning ? l10n.websitesStatusRunning : l10n.websitesStatusStopped;
    final statusColor =
        isRunning ? AppDesignTokens.success : colorScheme.onSurfaceVariant;

    final isDesktop = PlatformUtils.isDesktop(context);

    return AppCard(
      backgroundColor:
          selected && isDesktop ? colorScheme.primaryContainer : null,
      onTap: onTap,
      leading: selectionMode && !isDesktop
          ? Checkbox(
              value: selected,
              onChanged: (value) => onSelectedChanged(value ?? false),
            )
          : SectionEntryIconBadge(
              icon: isFavorite ? Icons.star_rounded : Icons.language_outlined,
              color: isFavorite
                  ? AppDesignTokens.warning
                  : (isRunning ? AppDesignTokens.accentBlue : null),
            ),
      title: website.displayDomain ?? l10n.websitesUnknownDomain,
      subtitle: Text(
        '$statusText'
        '${website.type?.isNotEmpty == true ? ' · ${website.type}' : ''}'
        '${website.group?.isNotEmpty == true ? ' · ${website.group}' : ''}'
        '${website.remark?.isNotEmpty == true ? ' · ${website.remark}' : ''}',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: (selectionMode && !isDesktop) || isDesktop
          ? _buildStatusPills(context, statusText, statusColor)
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: isFavorite
                      ? l10n.websitesActionUnpin
                      : l10n.websitesActionPin,
                  onPressed: () => onAction(WebsiteListAction.favorite),
                  icon: Icon(
                    isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: isFavorite
                        ? AppDesignTokens.warning
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
                _buildStatusPills(context, statusText, statusColor),
                PopupMenuButton<WebsiteListAction>(
                  tooltip: l10n.commonActionsMenu(
                    website.displayDomain ?? l10n.websitesUnknownDomain,
                  ),
                  onSelected: onAction,
                  itemBuilder: (_) => [
                    if (!isRunning)
                      PopupMenuItem(
                        value: WebsiteListAction.start,
                        child: Text(l10n.websitesActionStart),
                      ),
                    if (isRunning)
                      PopupMenuItem(
                        value: WebsiteListAction.stop,
                        child: Text(l10n.websitesActionStop),
                      ),
                    if (isRunning)
                      PopupMenuItem(
                        value: WebsiteListAction.restart,
                        child: Text(l10n.websitesActionRestart),
                      ),
                    PopupMenuItem(
                      value: WebsiteListAction.favorite,
                      child: Text(
                        isFavorite
                            ? l10n.websitesActionUnpin
                            : l10n.websitesActionPin,
                      ),
                    ),
                    if (canMoveUp)
                      PopupMenuItem(
                        value: WebsiteListAction.moveUp,
                        child: Text(l10n.websitesActionMoveUp),
                      ),
                    if (canMoveDown)
                      PopupMenuItem(
                        value: WebsiteListAction.moveDown,
                        child: Text(l10n.websitesActionMoveDown),
                      ),
                    const PopupMenuDivider(),
                    PopupMenuItem(
                      value: WebsiteListAction.delete,
                      child: Text(
                        l10n.websitesActionDelete,
                        style: TextStyle(color: colorScheme.error),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _buildStatusPills(
    BuildContext context,
    String statusText,
    Color statusColor,
  ) {
    final sslBadge = _resolveSslBadge(context);
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ?sslBadge,
        StatusLabelWidget(
          label: statusText,
          color: statusColor,
          backgroundColor: statusColor.withValues(alpha: 0.12),
          radius: 999,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        ),
      ],
    );
  }

  Widget? _resolveSslBadge(BuildContext context) {
    final isHttps = website.protocol?.toUpperCase() == 'HTTPS';
    final rawDate = website.sslExpireDate?.trim() ?? '';
    if (!isHttps && rawDate.isEmpty) return null;
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final parsed = rawDate.isNotEmpty ? DateTime.tryParse(rawDate) : null;
    final now = DateTime.now();
    final Color color;
    final String label;
    if (parsed != null) {
      final daysLeft = parsed.difference(now).inDays;
      final shortDate =
          '${parsed.year}-${parsed.month.toString().padLeft(2, '0')}-${parsed.day.toString().padLeft(2, '0')}';
      if (daysLeft < 0) {
        color = scheme.error;
        label = l10n.websitesSslExpiredBadge;
      } else if (daysLeft <= 15) {
        color = AppDesignTokens.warning;
        label = l10n.websitesSslExpireBadge(shortDate);
      } else {
        color = AppDesignTokens.success;
        label = l10n.websitesSslExpireBadge(shortDate);
      }
    } else {
      color = AppDesignTokens.success;
      label = rawDate.isNotEmpty ? l10n.websitesSslExpireBadge(rawDate) : 'HTTPS';
    }
    return StatusLabelWidget(
      label: label,
      color: color,
      backgroundColor: color.withValues(alpha: 0.12),
      radius: 999,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    );
  }
}
