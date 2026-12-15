import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/api_config.dart';
import '../../core/i18n/l10n_x.dart';
import '../../core/layout/adaptive_layout.dart';
import '../../core/theme/app_design_tokens.dart';
import '../../shared/widgets/operations/module_error_state_widget.dart';
import '../../shared/widgets/panel_account_settings_entry.dart';
import '../settings/providers/settings_provider.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/shared/shell/widgets/server_aware_page_scaffold.dart';
import 'panel_account_security_provider.dart';
import 'widgets/panel_mfa_passkey_sections.dart';

class SecurityVerificationPage extends StatelessWidget {
  const SecurityVerificationPage({
    super.key,
    this.accountSecurityProvider,
    this.settingsProvider,
  });

  final PanelAccountSecurityProvider? accountSecurityProvider;
  final SettingsProvider? settingsProvider;

  @override
  Widget build(BuildContext context) {
    final server = context.watch<CurrentServerController>().currentServer;
    final isOnePanel = server?.panelType == ApiConfig.onePanelType;
    return ServerAwarePageScaffold(
      title: context.l10n.securityPageTitle,
      body: server == null
          ? const SizedBox.shrink()
          : !isOnePanel
              ? AdaptiveWidthContainer(
                  maxWidth: AdaptiveLayoutSpec.of(context).settingsBodyMaxWidth,
                  child: ListView(
                    padding: AppDesignTokens.scrollPagePadding(context),
                    children: [
                      PanelAccountSettingsEntry(
                        serverUrl: server.url,
                        securityEntrance: null,
                      ),
                    ],
                  ),
                )
              : MultiProvider(
                  key: ValueKey((server.id, server.revision)),
                  providers: [
                    if (settingsProvider != null)
                      ChangeNotifierProvider<SettingsProvider>.value(
                        value: settingsProvider!,
                      )
                    else
                      ChangeNotifierProvider(
                        create: (_) =>
                            SettingsProvider.forServer(server)..loadSystemSettings(),
                      ),
                    if (accountSecurityProvider != null)
                      ChangeNotifierProvider<PanelAccountSecurityProvider>.value(
                        value: accountSecurityProvider!,
                      )
                    else
                      ChangeNotifierProvider(
                        create: (_) =>
                            PanelAccountSecurityProvider(server: server)
                              ..initialize(),
                      ),
                  ],
                  child: Consumer<SettingsProvider>(
                    builder: (context, provider, _) {
                      final settings = provider.data.systemSettings;
                      return AdaptiveWidthContainer(
                        maxWidth:
                            AdaptiveLayoutSpec.of(context).settingsBodyMaxWidth,
                        child: ListView(
                          padding: AppDesignTokens.scrollPagePadding(context),
                          children: [
                            PanelMfaPasskeySections(
                              securityEntrance: settings?.securityEntrance,
                            ),
                            const SizedBox(height: AppDesignTokens.spacingLg),
                            if (settings == null && provider.loadError != null)
                              ModuleErrorStateWidget(
                                message: provider.loadError,
                                onRetry: provider.loadSystemSettings,
                              )
                            else
                              PanelAccountSettingsEntry(
                                serverUrl: settings == null ? null : server.url,
                                securityEntrance: settings?.securityEntrance,
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
