import 'package:flutter/material.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/data/models/ssh_session_models.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

class SshSessionCardWidget extends StatelessWidget {
  const SshSessionCardWidget({
    super.key,
    required this.item,
    required this.onDisconnect,
  });

  final SshSessionInfo item;
  final VoidCallback onDisconnect;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      leading: const SectionEntryIconBadge(
        icon: Icons.terminal_rounded,
        color: AppDesignTokens.success,
      ),
      title: item.username,
      subtitle: StatusLabelWidget(
        label: 'PID ${item.pid}',
        color: scheme.onSecondaryContainer,
        backgroundColor: scheme.secondaryContainer,
        radius: AppDesignTokens.radiusSm,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      ),
      trailing: OutlinedButton(
        onPressed: onDisconnect,
        style: OutlinedButton.styleFrom(
          visualDensity: VisualDensity.compact,
          foregroundColor: scheme.error,
        ),
        child: Text(l10n.commonStop),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          LabelValueRow(
            label: l10n.sshSessionsTerminalLabel,
            value: item.terminal,
            labelWidth: 88,
            padding: const EdgeInsets.only(bottom: AppDesignTokens.spacingXs),
          ),
          LabelValueRow(
            label: l10n.sshSessionsHostLabel,
            value: item.host,
            labelWidth: 88,
            padding: const EdgeInsets.only(bottom: AppDesignTokens.spacingXs),
          ),
          LabelValueRow(
            label: l10n.sshSessionsLoginTimeLabel,
            value: item.loginTime,
            labelWidth: 88,
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }
}
