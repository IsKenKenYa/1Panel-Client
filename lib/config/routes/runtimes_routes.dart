// 运行环境管理相关路由。
import 'package:onepanel_client/config/app_route_constants.dart';
import 'package:onepanel_client/config/app_router_pages.dart';
import 'package:onepanel_client/config/routes/route_entry_helpers.dart';
import 'package:onepanel_client/features/runtimes/models/runtime_detail_args.dart';
import 'package:onepanel_client/features/runtimes/models/runtime_form_args.dart';
import 'package:onepanel_client/features/runtimes/pages/node_modules_page.dart';
import 'package:onepanel_client/features/runtimes/pages/node_scripts_page.dart';
import 'package:onepanel_client/features/runtimes/pages/php_config_page.dart';
import 'package:onepanel_client/features/runtimes/pages/php_extensions_page.dart';
import 'package:onepanel_client/features/runtimes/pages/php_supervisor_page.dart';
import 'package:onepanel_client/features/runtimes/pages/runtime_detail_page.dart';
import 'package:onepanel_client/features/runtimes/pages/runtime_form_page.dart';
import 'package:onepanel_client/features/runtimes/pages/runtimes_center_page.dart';
import 'package:onepanel_client/features/runtimes/providers/node_modules_provider.dart';
import 'package:onepanel_client/features/runtimes/providers/node_scripts_provider.dart';
import 'package:onepanel_client/features/runtimes/providers/php_config_provider.dart';
import 'package:onepanel_client/features/runtimes/providers/php_extensions_provider.dart';
import 'package:onepanel_client/features/runtimes/providers/php_supervisor_provider.dart';
import 'package:onepanel_client/features/runtimes/providers/runtime_detail_provider.dart';
import 'package:onepanel_client/features/runtimes/providers/runtime_form_provider.dart';
import 'package:onepanel_client/features/runtimes/providers/runtimes_provider.dart';
import 'package:onepanel_client/ui/routing/route_registry.dart';
import 'package:provider/provider.dart';

Map<String, RouteEntry> buildRuntimesRouteEntries() {
  return <String, RouteEntry>{
    AppRoutes.runtimes: shellAwareModuleEntry(
      routeName: AppRoutes.runtimes,
      defaultBuilder: (_, __) => ChangeNotifierProvider<RuntimesProvider>(
        create: (_) => RuntimesProvider(),
        child: const RuntimesCenterPage(),
      ),
    ),
    AppRoutes.runtimeDetail: shellAwareModuleEntry(
      routeName: AppRoutes.runtimeDetail,
      defaultBuilder: (_, settings) {
        final detailArgs = settings.arguments;
        if (detailArgs is! RuntimeDetailArgs) {
          return const NotFoundPage();
        }
        return ChangeNotifierProvider<RuntimeDetailProvider>(
          create: (_) => RuntimeDetailProvider(),
          child: RuntimeDetailPage(args: detailArgs),
        );
      },
    ),
    AppRoutes.runtimeForm: shellAwareModuleEntry(
      routeName: AppRoutes.runtimeForm,
      defaultBuilder: (_, settings) =>
          ChangeNotifierProvider<RuntimeFormProvider>(
        create: (_) => RuntimeFormProvider(),
        child: RuntimeFormPage(
          args: readRouteArg<RuntimeFormArgs>(settings.arguments) ??
              const RuntimeFormArgs(),
        ),
      ),
    ),
    AppRoutes.phpExtensions: shellAwareModuleEntry(
      routeName: AppRoutes.phpExtensions,
      defaultBuilder: (_, settings) {
        final args = readRuntimeManageArgs(
          settings.arguments,
          runtimeKind: 'php',
        );
        if (args == null) {
          return const NotFoundPage();
        }
        return ChangeNotifierProvider<PhpExtensionsProvider>(
          create: (_) => PhpExtensionsProvider(),
          child: PhpExtensionsPage(args: args),
        );
      },
    ),
    AppRoutes.phpConfig: shellAwareModuleEntry(
      routeName: AppRoutes.phpConfig,
      defaultBuilder: (_, settings) {
        final args = readRuntimeManageArgs(
          settings.arguments,
          runtimeKind: 'php',
        );
        if (args == null) {
          return const NotFoundPage();
        }
        return ChangeNotifierProvider<PhpConfigProvider>(
          create: (_) => PhpConfigProvider(),
          child: PhpConfigPage(args: args),
        );
      },
    ),
    AppRoutes.phpSupervisor: shellAwareModuleEntry(
      routeName: AppRoutes.phpSupervisor,
      defaultBuilder: (_, settings) {
        final args = readRuntimeManageArgs(
          settings.arguments,
          runtimeKind: 'php',
        );
        if (args == null) {
          return const NotFoundPage();
        }
        return ChangeNotifierProvider<PhpSupervisorProvider>(
          create: (_) => PhpSupervisorProvider(),
          child: PhpSupervisorPage(args: args),
        );
      },
    ),
    AppRoutes.nodeModules: shellAwareModuleEntry(
      routeName: AppRoutes.nodeModules,
      defaultBuilder: (_, settings) {
        final args = readRuntimeManageArgs(
          settings.arguments,
          runtimeKind: 'node',
        );
        if (args == null) {
          return const NotFoundPage();
        }
        return ChangeNotifierProvider<NodeModulesProvider>(
          create: (_) => NodeModulesProvider(),
          child: NodeModulesPage(args: args),
        );
      },
    ),
    AppRoutes.nodeScripts: shellAwareModuleEntry(
      routeName: AppRoutes.nodeScripts,
      defaultBuilder: (_, settings) {
        final args = readRuntimeManageArgs(
          settings.arguments,
          runtimeKind: 'node',
        );
        if (args == null) {
          return const NotFoundPage();
        }
        return ChangeNotifierProvider<NodeScriptsProvider>(
          create: (_) => NodeScriptsProvider(),
          child: NodeScriptsPage(args: args),
        );
      },
    ),
  };
}
