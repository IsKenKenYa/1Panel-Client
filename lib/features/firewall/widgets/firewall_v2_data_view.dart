import 'package:flutter/material.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/shared/widgets/app_widgets.dart';

class FirewallV2DataView extends StatelessWidget {
  const FirewallV2DataView({
    super.key,
    required this.data,
    required this.onRetry,
  });

  final Map<String, dynamic> data;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (data.isEmpty) {
      return Center(child: Text(l10n.firewallV2Empty));
    }
    final entries = data.entries.toList();
    return RefreshIndicator(
      onRefresh: () async => onRetry(),
      child: ListView(
        padding: AppDesignTokens.scrollPagePadding(context),
        children: [
          SectionCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (index, entry) in entries.indexed) ...[
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppDesignTokens.spacingLg,
                      vertical: AppDesignTokens.spacingXs,
                    ),
                    title: Text(entry.key),
                    subtitle: Text(entry.value.toString()),
                  ),
                  if (index < entries.length - 1)
                    Divider(
                      height: 1,
                      thickness: 1,
                      indent: AppDesignTokens.spacingLg,
                      endIndent: AppDesignTokens.spacingLg,
                      color: Theme.of(context)
                          .colorScheme
                          .outlineVariant
                          .withValues(alpha: 0.5),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class FirewallV2ErrorView extends StatelessWidget {
  const FirewallV2ErrorView({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ModuleErrorStateWidget(message: message, onRetry: onRetry);
  }
}
