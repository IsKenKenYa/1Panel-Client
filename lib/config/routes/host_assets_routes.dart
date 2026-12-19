// 主机资产与主机诊断相关路由。
import 'package:onepanel_client/config/app_route_constants.dart';
import 'package:onepanel_client/config/routes/route_entry_helpers.dart';
import 'package:onepanel_client/data/models/host_models.dart';
import 'package:onepanel_client/features/host_assets/models/host_asset_form_args.dart';
import 'package:onepanel_client/features/host_assets/pages/host_asset_form_page.dart';
import 'package:onepanel_client/features/host_assets/pages/host_assets_page.dart';
import 'package:onepanel_client/features/host_assets/pages/host_diagnostics_page.dart';
import 'package:onepanel_client/features/host_assets/pages/host_network_page.dart';
import 'package:onepanel_client/features/host_assets/providers/host_asset_form_provider.dart';
import 'package:onepanel_client/features/host_assets/providers/host_assets_provider.dart';
import 'package:onepanel_client/features/host_assets/providers/host_network_provider.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/ui/routing/route_registry.dart';
import 'package:provider/provider.dart';

Map<String, RouteEntry> buildHostAssetsRouteEntries() {
  return <String, RouteEntry>{
    AppRoutes.hostAssets: shellAwareModuleEntry(
      routeName: AppRoutes.hostAssets,
      defaultBuilder: (_, _) => ChangeNotifierProvider<HostAssetsProvider>(
        create: (_) => HostAssetsProvider(),
        child: const HostAssetsPage(),
      ),
    ),
    AppRoutes.hostAssetForm: shellAwareModuleEntry(
      routeName: AppRoutes.hostAssetForm,
      defaultBuilder: (context, settings) =>
          ChangeNotifierProvider<HostAssetFormProvider>(
        create: (context) {
          final provider = HostAssetFormProvider();
          final currentServer = Provider.of<CurrentServerController?>(
            context,
            listen: false,
          );
          if (currentServer?.hasServer ?? false) {
            provider.initialize(
              HostAssetFormArgs(
                initialValue: readRouteArg<HostInfo>(settings.arguments),
              ),
            );
          }
          return provider;
        },
        child: HostAssetFormPage(
          args: HostAssetFormArgs(
            initialValue: readRouteArg<HostInfo>(settings.arguments),
          ),
        ),
      ),
    ),
    AppRoutes.hostDiagnostics: shellAwareModuleEntry(
      routeName: AppRoutes.hostDiagnostics,
      defaultBuilder: (_, _) => const HostDiagnosticsPage(),
    ),
    AppRoutes.hostNetwork: shellAwareModuleEntry(
      routeName: AppRoutes.hostNetwork,
      defaultBuilder: (_, _) => ChangeNotifierProvider<HostNetworkProvider>(
        create: (_) => HostNetworkProvider(),
        child: const HostNetworkPage(),
      ),
    ),
  };
}
