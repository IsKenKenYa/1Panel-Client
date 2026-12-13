// 路由装配共用辅助：壳感知包装与路由参数读取。
import 'package:flutter/material.dart';
import 'package:onepanel_client/config/app_route_constants.dart';
import 'package:onepanel_client/data/models/database_models.dart';
import 'package:onepanel_client/features/runtimes/models/runtime_detail_args.dart';
import 'package:onepanel_client/features/runtimes/models/runtime_manage_args.dart';
import 'package:onepanel_client/shared/shell/models/client_module.dart';
import 'package:onepanel_client/shared/shell/shell_navigation.dart';
import 'package:onepanel_client/ui/routing/route_registry.dart';
import 'package:onepanel_client/ui/routing/ui_route_host.dart';

// Desktop platforms use a shell host that manages module switching; mobile
// renders each route independently. The override map lets us swap the builder
// per-platform without changing the route table structure.
RouteEntry shellAwareModuleEntry({
  required String routeName,
  required UiRouteBuilder defaultBuilder,
}) {
  final shellTarget = shellRouteTargetForRoute(routeName);
  if (shellTarget == null) {
    return RouteEntry(defaultBuilder: defaultBuilder);
  }

  Widget desktopBuilder(BuildContext context, RouteSettings settings) {
    final arguments = <String, dynamic>{
      'module': shellTarget.module.storageId,
    };
    // When embedRouteInShell is true, pass the original route + args so the
    // shell host can render the detail page inside the module panel.
    if (shellTarget.embedRouteInShell) {
      arguments['route'] = routeName;
      if (settings.arguments != null) {
        arguments['routeArgs'] = settings.arguments;
      }
    }
    return UiRouteHost(
      settings: RouteSettings(
        name: AppRoutes.home,
        arguments: arguments,
      ),
    );
  }

  return RouteEntry(
    defaultBuilder: defaultBuilder,
    desktopShellBuilder: desktopBuilder,
  );
}

/// Reads runtime manage args from route arguments.
RuntimeManageArgs? readRuntimeManageArgs(
  Object? arguments, {
  String? runtimeKind,
}) {
  if (arguments is RuntimeManageArgs) {
    return arguments;
  }
  if (arguments is RuntimeDetailArgs) {
    return RuntimeManageArgs(
      runtimeId: arguments.runtimeId,
      runtimeKind: runtimeKind,
    );
  }
  if (arguments is int) {
    return RuntimeManageArgs(
      runtimeId: arguments,
      runtimeKind: runtimeKind,
    );
  }
  if (arguments is Map<String, dynamic>) {
    final runtimeId = (arguments['runtimeId'] as int?) ??
        (arguments['id'] as int?) ??
        int.tryParse(arguments['runtimeId']?.toString() ?? '');
    if (runtimeId == null) {
      return null;
    }
    return RuntimeManageArgs(
      runtimeId: runtimeId,
      runtimeName: arguments['runtimeName']?.toString(),
      runtimeKind: arguments['runtimeKind']?.toString() ??
          arguments['runtimeType']?.toString() ??
          runtimeKind,
      codeDir: arguments['codeDir']?.toString(),
      packageManager: arguments['packageManager']?.toString(),
    );
  }
  return null;
}

/// Reads database scope from route arguments.
DatabaseScope readDatabaseScope(Object? value) {
  if (value is String) {
    return DatabaseScope.values.firstWhere(
      (scope) => scope.value == value,
      orElse: () => DatabaseScope.mysql,
    );
  }
  return DatabaseScope.mysql;
}

/// Type-safe route argument reader: returns null instead of throwing
/// when the arguments are absent or of an unexpected type.
T? readRouteArg<T>(Object? arguments) => arguments is T ? arguments : null;
