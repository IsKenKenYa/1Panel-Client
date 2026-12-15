import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/i18n/l10n_x.dart';
import '../../core/network/browser_connection_policy.dart';
import '../../core/utils/snackbar_utils.dart';
import 'section_card.dart';

/// 面板账号安全入口：设置页与安全验证页共用。
///
/// 带安全入口的面板地址经 [BrowserConnectionPolicy.panelWebEntrance] 规范化后
/// 交给系统浏览器打开；地址为空时条目禁用。
class PanelAccountSettingsEntry extends StatelessWidget {
  const PanelAccountSettingsEntry({
    super.key,
    required this.serverUrl,
    required this.securityEntrance,
  });

  final String? serverUrl;
  final String? securityEntrance;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final url = serverUrl;
    return SectionEntryList(
      items: [
        SectionEntryItem(
          icon: Icons.manage_accounts_outlined,
          title: l10n.settingsPanelAccountSecurity,
          subtitle: l10n.settingsPanelAccountSecurityDescription,
          trailing: const Icon(Icons.open_in_new_outlined),
          onTap: url == null ? null : () => _openPanel(context, url),
        ),
      ],
    );
  }

  Future<void> _openPanel(BuildContext context, String url) async {
    try {
      final entrance =
          BrowserConnectionPolicy.panelWebEntrance(url, securityEntrance);
      if (await launchUrl(entrance, mode: LaunchMode.externalApplication)) {
        return;
      }
    } on Exception {
      // 平台无法启动浏览器时显示操作反馈。
    } on ArgumentError {
      // 地址验证失败时显示相同反馈。
    }
    if (context.mounted) {
      SnackBarUtils.showError(context, context.l10n.aboutLinkOpenFailed);
    }
  }
}
