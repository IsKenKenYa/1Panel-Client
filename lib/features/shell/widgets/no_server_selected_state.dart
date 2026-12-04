import 'package:flutter/material.dart';
import 'package:onepanel_client/config/app_router.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/features/shell/shell_navigation.dart';
import 'package:onepanel_client/features/shell/widgets/server_switcher_action.dart';
import 'package:onepanel_client/shared/widgets/operations/module_empty_state_widget.dart';

class NoServerSelectedState extends StatelessWidget {
  const NoServerSelectedState({
    super.key,
    required this.moduleName,
  });

  final String moduleName;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ModuleEmptyStateWidget(
      icon: Icons.dns_outlined,
      title: l10n.noServerSelectedTitle(moduleName),
      description: l10n.noServerSelectedDescription,
      actions: [
        FilledButton.icon(
          onPressed: () => ServerSwitcherAction.showServerPicker(context),
          icon: const Icon(Icons.swap_horiz),
          label: Text(l10n.serverActionSwitch),
        ),
        TextButton(
          onPressed: () => openRouteRespectingShell(context, AppRoutes.server),
          child: Text(l10n.serverPageTitle),
        ),
      ],
    );
  }
}
