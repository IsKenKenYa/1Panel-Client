// 启动、首页与壳内模块跳转相关路由。
import 'package:flutter/material.dart';
import 'package:onepanel_client/config/app_route_constants.dart';
import 'package:onepanel_client/config/app_router_pages.dart';
import 'package:onepanel_client/config/routes/route_entry_helpers.dart';
import 'package:onepanel_client/features/onboarding/onboarding_page.dart';
import 'package:onepanel_client/ui/routing/route_registry.dart';
import 'package:onepanel_client/ui/routing/ui_route_host.dart';

Map<String, RouteEntry> buildShellRouteEntries() {
  return <String, RouteEntry>{
    AppRoutes.splash: RouteEntry(
      defaultBuilder: (_, __) => const SplashPage(),
    ),
    AppRoutes.onboarding: RouteEntry(
      defaultBuilder: (_, __) => const OnboardingPage(),
    ),
    AppRoutes.home: RouteEntry(
      defaultBuilder: (_, settings) => UiRouteHost(settings: settings),
    ),
    AppRoutes.files: shellAwareModuleEntry(
      routeName: AppRoutes.files,
      defaultBuilder: (_, __) => const UiRouteHost(
        settings: RouteSettings(
          name: AppRoutes.home,
          arguments: {'tab': 1, 'module': 'files'},
        ),
      ),
    ),
    AppRoutes.containers: shellAwareModuleEntry(
      routeName: AppRoutes.containers,
      defaultBuilder: (_, __) => const UiRouteHost(
        settings: RouteSettings(
          name: AppRoutes.home,
          arguments: {'tab': 2, 'module': 'containers'},
        ),
      ),
    ),
    '/help': RouteEntry(
      defaultBuilder: (_, __) => const LegacyRedirectPage(),
    ),
  };
}
