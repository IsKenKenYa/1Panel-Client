import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/data/models/ssh_cert_models.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

class SshCertCardWidget extends StatelessWidget {
  const SshCertCardWidget({
    super.key,
    required this.item,
    required this.onEdit,
    required this.onDelete,
  });

  final SshCertInfo item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final createdAt = item.createdAt == null
        ? '-'
        : DateFormat('yyyy-MM-dd HH:mm').format(item.createdAt!.toLocal());

    return AppCard(
      leading: const SectionEntryIconBadge(
        icon: Icons.vpn_key_outlined,
        color: AppDesignTokens.accentOrange,
      ),
      title: item.name,
      subtitle: StatusLabelWidget(
        label: item.encryptionMode,
        color: scheme.onSecondaryContainer,
        backgroundColor: scheme.secondaryContainer,
        radius: AppDesignTokens.radiusSm,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: l10n.commonEdit,
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: l10n.commonDelete,
            onPressed: onDelete,
            icon: Icon(Icons.delete_outline, color: scheme.error),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (item.description.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: AppDesignTokens.spacingXs),
              child: Text(
                item.description,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
            ),
          LabelValueRow(
            label: l10n.sshCertCreatedAtLabel,
            value: createdAt,
            labelWidth: 84,
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }
}
