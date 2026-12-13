// 设置中心与面板证书相关路由。
import 'package:flutter/material.dart';
import 'package:onepanel_client/config/app_route_constants.dart';
import 'package:onepanel_client/config/routes/route_entry_helpers.dart';
import 'package:onepanel_client/features/app_update/pages/app_update_page.dart';
import 'package:onepanel_client/features/settings/pages/about_page.dart';
import 'package:onepanel_client/features/settings/pages/app_lock_settings_page.dart';
import 'package:onepanel_client/features/settings/pages/cache_settings_page.dart';
import 'package:onepanel_client/features/settings/pages/feedback_center_page.dart';
import 'package:onepanel_client/features/settings/pages/language_settings_page.dart';
import 'package:onepanel_client/features/settings/pages/legal_center_page.dart';
import 'package:onepanel_client/features/settings/pages/mainland_sdk_disclosure_page.dart';
import 'package:onepanel_client/features/settings/pages/menu_settings_page.dart';
import 'package:onepanel_client/features/settings/pages/settings_page.dart';
import 'package:onepanel_client/features/settings/pages/system_settings_page.dart';
import 'package:onepanel_client/features/settings/pages/theme_settings_page.dart';
import 'package:onepanel_client/features/settings/panel_ssl/pages/panel_ssl_page.dart';
import 'package:onepanel_client/features/settings/providers/menu_settings_provider.dart';
import 'package:onepanel_client/ui/routing/route_registry.dart';
import 'package:provider/provider.dart';

Map<String, RouteEntry> buildSettingsRouteEntries() {
  return <String, RouteEntry>{
    for (final (name, page) in const <(String, Widget)>[
      (AppRoutes.settings, SettingsPage()),
      (AppRoutes.settingsTheme, ThemeSettingsPage()),
      (AppRoutes.settingsLanguage, LanguageSettingsPage()),
      (AppRoutes.settingsAppLock, AppLockSettingsPage()),
      (AppRoutes.settingsStorage, CacheSettingsPage()),
      (AppRoutes.settingsFeedbackCenter, FeedbackCenterPage()),
      (AppRoutes.settingsLegalCenter, LegalCenterPage()),
      (AppRoutes.settingsMainlandSdkDisclosure, MainlandSdkDisclosurePage()),
      (AppRoutes.settingsUpdate, AppUpdatePage()),
      (AppRoutes.settingsAbout, AboutPage()),
    ])
      name: shellAwareModuleEntry(
        routeName: name,
        defaultBuilder: (_, __) => page,
      ),
    AppRoutes.systemSettings: shellAwareModuleEntry(
      routeName: AppRoutes.systemSettings,
      defaultBuilder: (_, __) => const SystemSettingsPage(),
    ),
    AppRoutes.menuSettings: shellAwareModuleEntry(
      routeName: AppRoutes.menuSettings,
      defaultBuilder: (_, __) => ChangeNotifierProvider<MenuSettingsProvider>(
        create: (_) => MenuSettingsProvider(),
        child: const MenuSettingsPage(),
      ),
    ),
    AppRoutes.panelSsl: shellAwareModuleEntry(
      routeName: AppRoutes.panelSsl,
      defaultBuilder: (_, __) => const PanelSslPage(),
    ),
  };
}
