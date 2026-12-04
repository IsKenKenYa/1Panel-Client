import 'package:flutter/material.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:provider/provider.dart';

import 'package:onepanel_client/config/app_route_constants.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/features/shell/shell_navigation.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';

import '../providers/website_config_center_provider.dart';
import 'package:onepanel_client/shared/widgets/operations/async_state_page_body_widget.dart';
import '../website_config_page.dart';
import 'website_basic_config_page.dart';

class WebsiteConfigCenterPage extends StatelessWidget {
  const WebsiteConfigCenterPage({
    super.key,
    required this.websiteId,
    this.displayName,
    this.provider,
  });

  final int websiteId;
  final String? displayName;
  final WebsiteConfigCenterProvider? provider;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) =>
          provider ?? WebsiteConfigCenterProvider(websiteId: websiteId)
            ..load(),
      child: _WebsiteConfigCenterBody(
        websiteId: websiteId,
        displayName: displayName,
      ),
    );
  }
}

class _WebsiteConfigCenterBody extends StatelessWidget {
  const _WebsiteConfigCenterBody({
    required this.websiteId,
    this.displayName,
  });

  final int websiteId;
  final String? displayName;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final title = displayName == null
        ? l10n.websitesConfigPageTitle
        : '${l10n.websitesConfigPageTitle} · $displayName';

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(title: Text(title)),
      body: Consumer<WebsiteConfigCenterProvider>(
        builder: (context, provider, _) {
          return AsyncStatePageBodyWidget(
            isLoading: provider.isLoading,
            errorMessage: provider.error,
            onRetry: () => provider.load(),
            child: ListView(
              padding: AppDesignTokens.cardPadding,
              children: [
                SectionEntryList(
                  items: [
                    SectionEntryItem(
                      title: l10n.websitesBasicConfigTitle,
                      subtitle: provider.website?.sitePath ??
                          l10n.websitesConfigPageSubtitle,
                      icon: Icons.dashboard_customize_outlined,
                      iconColor: AppDesignTokens.accentBlue,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => WebsiteBasicConfigPage(
                            websiteId: websiteId,
                            displayName: displayName,
                            provider: provider,
                          ),
                        ),
                      ),
                    ),
                    SectionEntryItem(
                      title:
                          '${l10n.websitesTabProxy} / ${l10n.websitesTabRewrite}',
                      subtitle: l10n.websitesConfigScopeTitle,
                      icon: Icons.alt_route,
                      iconColor: AppDesignTokens.accentTeal,
                      onTap: () => openRouteRespectingShell(
                        context,
                        AppRoutes.websiteRoutingRules,
                        arguments: {
                          'websiteId': websiteId,
                          'displayName': displayName,
                        },
                      ),
                    ),
                    SectionEntryItem(
                      title: l10n.securitySettingsAccessControl,
                      subtitle: l10n.websitesConfigPageSubtitle,
                      icon: Icons.shield_outlined,
                      iconColor: AppDesignTokens.success,
                      onTap: () => openRouteRespectingShell(
                        context,
                        AppRoutes.websiteSecurityAccess,
                        arguments: {
                          'websiteId': websiteId,
                          'displayName': displayName,
                        },
                      ),
                    ),
                    SectionEntryItem(
                      title: l10n.websitesPhpVersionTitle,
                      subtitle: provider.website?.runtimeName ??
                          l10n.websitesConfigPageSubtitle,
                      icon: Icons.code_off,
                      iconColor: AppDesignTokens.accentPurple,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => WebsiteConfigPage(
                            websiteId: websiteId,
                            displayName: displayName,
                          ),
                        ),
                      ),
                    ),
                    SectionEntryItem(
                      title: l10n.websitesConfigEditorTitle,
                      subtitle: provider.configFile?.path ??
                          l10n.websitesConfigPageSubtitle,
                      icon: Icons.code,
                      iconColor: AppDesignTokens.accentIndigo,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => WebsiteConfigPage(
                            websiteId: websiteId,
                            displayName: displayName,
                          ),
                        ),
                      ),
                    ),
                    SectionEntryItem(
                      title: 'HTTPS',
                      subtitle: 'SSL/TLS configuration',
                      icon: Icons.lock_outlined,
                      iconColor: AppDesignTokens.success,
                      onTap: () => openRouteRespectingShell(
                        context,
                        AppRoutes.websiteHttps,
                        arguments: {
                          'websiteId': websiteId,
                          'displayName': displayName,
                        },
                      ),
                    ),
                    SectionEntryItem(
                      title: 'Redirect',
                      subtitle: 'URL redirect rules',
                      icon: Icons.shuffle,
                      iconColor: AppDesignTokens.accentCyan,
                      onTap: () => openRouteRespectingShell(
                        context,
                        AppRoutes.websiteRedirect,
                        arguments: {
                          'websiteId': websiteId,
                          'displayName': displayName,
                        },
                      ),
                    ),
                    SectionEntryItem(
                      title: 'CORS',
                      subtitle: 'Cross-origin resource sharing',
                      icon: Icons.sync_alt,
                      iconColor: AppDesignTokens.accentOrange,
                      onTap: () => openRouteRespectingShell(
                        context,
                        AppRoutes.websiteCors,
                        arguments: {
                          'websiteId': websiteId,
                          'displayName': displayName,
                        },
                      ),
                    ),
                    SectionEntryItem(
                      title: 'Anti-Leech',
                      subtitle: 'Hotlink protection',
                      icon: Icons.block,
                      iconColor: AppDesignTokens.danger,
                      onTap: () => openRouteRespectingShell(
                        context,
                        AppRoutes.websiteLeech,
                        arguments: {
                          'websiteId': websiteId,
                          'displayName': displayName,
                        },
                      ),
                    ),
                    SectionEntryItem(
                      title: 'Logs',
                      subtitle: 'Access & error logs',
                      icon: Icons.article_outlined,
                      iconColor: AppDesignTokens.accentPink,
                      onTap: () => openRouteRespectingShell(
                        context,
                        AppRoutes.websiteLog,
                        arguments: {
                          'websiteId': websiteId,
                          'displayName': displayName,
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
