// 告警、安全验证与安全网关相关路由。
import 'package:onepanel_client/config/app_route_constants.dart';
import 'package:onepanel_client/config/routes/route_entry_helpers.dart';
import 'package:onepanel_client/features/alert/alert_page.dart';
import 'package:onepanel_client/features/alert/providers/alert_provider.dart';
import 'package:onepanel_client/features/security/security_verification_page.dart';
import 'package:onepanel_client/features/security_gateway/pages/security_gateway_center_page.dart';
import 'package:onepanel_client/features/security_gateway/providers/security_gateway_center_provider.dart';
import 'package:onepanel_client/ui/routing/route_registry.dart';
import 'package:provider/provider.dart';

Map<String, RouteEntry> buildSecurityRouteEntries() {
  return <String, RouteEntry>{
    AppRoutes.alert: shellAwareModuleEntry(
      routeName: AppRoutes.alert,
      defaultBuilder: (_, __) => ChangeNotifierProvider<AlertProvider>(
        create: (_) => AlertProvider(),
        child: const AlertPage(),
      ),
    ),
    AppRoutes.securityVerification: shellAwareModuleEntry(
      routeName: AppRoutes.securityVerification,
      defaultBuilder: (_, __) => const SecurityVerificationPage(),
    ),
    AppRoutes.securityGatewayCenter: shellAwareModuleEntry(
      routeName: AppRoutes.securityGatewayCenter,
      defaultBuilder: (_, settings) {
        final arg =
            readRouteArg<Map<String, dynamic>>(settings.arguments) ?? const {};
        final sectionName = arg['initialSection'] as String?;
        final initialSection = SecurityGatewaySection.values.firstWhere(
          (s) => s.name == sectionName,
          orElse: () => SecurityGatewaySection.panelTls,
        );
        return SecurityGatewayCenterPage(
          initialSection: initialSection,
          initialWebsiteId: arg['websiteId'] as int?,
          displayName: arg['displayName'] as String?,
        );
      },
    ),
  };
}
