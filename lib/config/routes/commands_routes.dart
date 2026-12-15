// 命令管理与脚本库相关路由。
import 'package:onepanel_client/config/app_route_constants.dart';
import 'package:onepanel_client/config/routes/route_entry_helpers.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/features/commands/models/command_form_args.dart';
import 'package:onepanel_client/features/commands/pages/command_form_page.dart';
import 'package:onepanel_client/features/commands/pages/commands_page.dart';
import 'package:onepanel_client/features/commands/providers/command_form_provider.dart';
import 'package:onepanel_client/features/commands/providers/commands_provider.dart';
import 'package:onepanel_client/features/script_library/pages/script_library_page.dart';
import 'package:onepanel_client/features/script_library/providers/script_library_provider.dart';
import 'package:onepanel_client/shared/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/ui/routing/route_registry.dart';
import 'package:provider/provider.dart';

Map<String, RouteEntry> buildCommandsRouteEntries() {
  return <String, RouteEntry>{
    AppRoutes.commands: shellAwareModuleEntry(
      routeName: AppRoutes.commands,
      defaultBuilder: (_, __) => ChangeNotifierProvider<CommandsProvider>(
        create: (_) => CommandsProvider(),
        child: const CommandsPage(),
      ),
    ),
    AppRoutes.commandForm: shellAwareModuleEntry(
      routeName: AppRoutes.commandForm,
      defaultBuilder: (context, settings) =>
          ChangeNotifierProvider<CommandFormProvider>(
        create: (context) {
          final provider = CommandFormProvider();
          final currentServer = Provider.of<CurrentServerController?>(
            context,
            listen: false,
          );
          if (currentServer?.hasServer ?? false) {
            provider.initialize(
              CommandFormArgs(
                initialValue: readRouteArg<CommandInfo>(settings.arguments),
              ),
            );
          }
          return provider;
        },
        child: CommandFormPage(
          args: CommandFormArgs(
            initialValue: readRouteArg<CommandInfo>(settings.arguments),
          ),
        ),
      ),
    ),
    AppRoutes.scripts: shellAwareModuleEntry(
      routeName: AppRoutes.scripts,
      defaultBuilder: (_, __) =>
          ChangeNotifierProvider<ScriptLibraryProvider>(
        create: (_) => ScriptLibraryProvider(),
        child: const ScriptLibraryPage(),
      ),
    ),
  };
}
