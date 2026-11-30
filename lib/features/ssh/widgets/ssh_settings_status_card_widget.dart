import 'package:flutter/material.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/data/models/ssh_settings_models.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

class SshSettingsStatusCardWidget extends StatelessWidget {
  const SshSettingsStatusCardWidget({
    super.key,
    required this.info,
    required this.isBusy,
    required this.onOperate,
    required this.onToggleAutoStart,
  });

  final SshInfo info;
  final bool isBusy;
  final Future<void> Function(String operation) onOperate;
  final Future<void> Function(bool enabled) onToggleAutoStart;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SectionCard(
      title: l10n.sshSettingsServiceSectionTitle,
      padding: AppDesignTokens.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SectionEntryIconBadge(
                icon: info.isActive
                    ? Icons.check_circle_outline
                    : Icons.error_outline,
                color: info.isActive
                    ? AppDesignTokens.success
                    : scheme.error,
              ),
              const SizedBox(width: AppDesignTokens.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      info.isActive
                          ? l10n.hostAssetsStatusSuccess
                          : l10n.hostAssetsStatusFailed,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (info.message.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        info.message,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDesignTokens.spacingMd),
          Wrap(
            spacing: AppDesignTokens.spacingSm,
            runSpacing: AppDesignTokens.spacingSm,
            children: <Widget>[
              FilledButton.tonal(
                onPressed: isBusy
                    ? null
                    : () => onOperate(info.isActive ? 'stop' : 'start'),
                child:
                    Text(info.isActive ? l10n.commonStop : l10n.commonStart),
              ),
              OutlinedButton(
                onPressed: isBusy ? null : () => onOperate('restart'),
                child: Text(l10n.commonRestart),
              ),
            ],
          ),
          const SizedBox(height: AppDesignTokens.spacingSm),
          Divider(
            height: 1,
            thickness: 1,
            color: scheme.outlineVariant.withValues(alpha: 0.5),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.power_settings_new_outlined),
            title: Text(l10n.sshAutoStartLabel),
            value: info.autoStart,
            onChanged: isBusy ? null : onToggleAutoStart,
          ),
        ],
      ),
    );
  }
}