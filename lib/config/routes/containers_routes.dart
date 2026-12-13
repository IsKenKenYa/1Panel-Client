// 容器管理相关路由。
import 'package:onepanel_client/config/app_route_constants.dart';
import 'package:onepanel_client/config/app_router_pages.dart';
import 'package:onepanel_client/config/routes/route_entry_helpers.dart';
import 'package:onepanel_client/data/models/container_models.dart';
import 'package:onepanel_client/features/containers/container_create_page.dart';
import 'package:onepanel_client/features/containers/container_detail_page.dart';
import 'package:onepanel_client/features/containers/pages/container_files_page.dart';
import 'package:onepanel_client/features/containers/pages/container_inspect_page.dart';
import 'package:onepanel_client/features/containers/pages/container_maintenance_page.dart';
import 'package:onepanel_client/features/containers/pages/docker_config_page.dart';
import 'package:onepanel_client/features/containers/pages/image_operations_page.dart';
import 'package:onepanel_client/ui/routing/route_registry.dart';

Map<String, RouteEntry> buildContainersRouteEntries() {
  return <String, RouteEntry>{
    '/container-create': shellAwareModuleEntry(
      routeName: '/container-create',
      defaultBuilder: (_, __) => const ContainerCreatePage(),
    ),
    AppRoutes.containerDetail: shellAwareModuleEntry(
      routeName: AppRoutes.containerDetail,
      defaultBuilder: (_, settings) {
        final arg = settings.arguments;
        if (arg is ContainerInfo) {
          return ContainerDetailPage(container: arg);
        }
        return const NotFoundPage();
      },
    ),
    AppRoutes.containerInspect: shellAwareModuleEntry(
      routeName: AppRoutes.containerInspect,
      defaultBuilder: (_, settings) {
        final arg =
            readRouteArg<Map<String, dynamic>>(settings.arguments) ?? const {};
        final containerId = arg['containerId'] as String?;
        final containerName = arg['containerName'] as String?;
        if (containerId == null || containerName == null) {
          return const NotFoundPage();
        }
        return ContainerInspectPage(
          containerId: containerId,
          containerName: containerName,
        );
      },
    ),
    AppRoutes.containerFiles: shellAwareModuleEntry(
      routeName: AppRoutes.containerFiles,
      defaultBuilder: (_, settings) {
        final arg =
            readRouteArg<Map<String, dynamic>>(settings.arguments) ?? const {};
        final containerId = arg['containerId'] as String?;
        final containerName = arg['containerName'] as String?;
        if (containerId == null || containerName == null) {
          return const NotFoundPage();
        }
        return ContainerFilesPage(
          containerId: containerId,
          containerName: containerName,
        );
      },
    ),
    AppRoutes.containerMaintenance: shellAwareModuleEntry(
      routeName: AppRoutes.containerMaintenance,
      defaultBuilder: (_, __) => const ContainerMaintenancePage(),
    ),
    AppRoutes.dockerConfig: shellAwareModuleEntry(
      routeName: AppRoutes.dockerConfig,
      defaultBuilder: (_, __) => const DockerConfigPage(),
    ),
    AppRoutes.imageOperations: shellAwareModuleEntry(
      routeName: AppRoutes.imageOperations,
      defaultBuilder: (_, __) => const ImageOperationsPage(),
    ),
  };
}
