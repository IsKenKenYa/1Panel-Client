import 'package:flutter/material.dart';
import 'package:onepanel_client/config/app_router.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/features/shell/shell_navigation.dart';
import 'package:onepanel_client/features/shell/widgets/server_aware_page_scaffold.dart';
import 'package:onepanel_client/shared/widgets/section_card.dart';

class ToolboxCenterPage extends StatelessWidget {
  const ToolboxCenterPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spec = AdaptiveLayoutSpec.of(context);
    return ServerAwarePageScaffold(
      title: l10n.toolboxCenterTitle,
      body: AdaptiveWidthContainer(
        maxWidth: spec.contentMaxWidth,
        child: ListView(
          padding: spec.pagePadding,
          children: [
            SectionEntryList(
              title: l10n.toolboxCenterTitle,
              description: l10n.toolboxCenterIntro,
              items: [
                SectionEntryItem(
                  title: l10n.toolboxSystemTitle,
                  subtitle: l10n.toolboxSystemIntro,
                  icon: Icons.cleaning_services_outlined,
                  iconColor: AppDesignTokens.accentTeal,
                  onTap: () => openRouteRespectingShell(
                    context,
                    AppRoutes.toolboxSystem,
                  ),
                ),
                SectionEntryItem(
                  title: l10n.toolboxClamTitle,
                  subtitle: l10n.toolboxClamCardSubtitle,
                  icon: Icons.security_outlined,
                  iconColor: AppDesignTokens.danger,
                  onTap: () =>
                      openRouteRespectingShell(context, AppRoutes.toolboxClam),
                ),
                SectionEntryItem(
                  title: l10n.toolboxFail2banTitle,
                  subtitle: l10n.toolboxFail2banCardSubtitle,
                  icon: Icons.gpp_bad_outlined,
                  iconColor: AppDesignTokens.accentOrange,
                  onTap: () => openRouteRespectingShell(
                    context,
                    AppRoutes.toolboxFail2ban,
                  ),
                ),
                SectionEntryItem(
                  title: l10n.toolboxFtpTitle,
                  subtitle: l10n.toolboxFtpCardSubtitle,
                  icon: Icons.folder_shared_outlined,
                  iconColor: AppDesignTokens.accentBlue,
                  onTap: () =>
                      openRouteRespectingShell(context, AppRoutes.toolboxFtp),
                ),
                SectionEntryItem(
                  title: l10n.toolboxDeviceTitle,
                  subtitle: l10n.toolboxDeviceCardSubtitle,
                  icon: Icons.developer_board_outlined,
                  iconColor: AppDesignTokens.accentTeal,
                  onTap: () => openRouteRespectingShell(
                    context,
                    AppRoutes.toolboxDevice,
                  ),
                ),
                SectionEntryItem(
                  title: l10n.toolboxDiskTitle,
                  subtitle: l10n.toolboxDiskCardSubtitle,
                  icon: Icons.storage_outlined,
                  iconColor: AppDesignTokens.accentIndigo,
                  onTap: () =>
                      openRouteRespectingShell(context, AppRoutes.toolboxDisk),
                ),
                SectionEntryItem(
                  title: l10n.toolboxHostToolTitle,
                  subtitle: l10n.toolboxHostToolCardSubtitle,
                  icon: Icons.settings_applications_outlined,
                  iconColor: AppDesignTokens.accentPurple,
                  onTap: () => openRouteRespectingShell(
                    context,
                    AppRoutes.toolboxHostTool,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
