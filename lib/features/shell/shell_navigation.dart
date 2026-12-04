import 'package:flutter/material.dart';
import 'package:onepanel_client/config/app_router.dart';
import 'package:onepanel_client/core/theme/app_design_tokens.dart';
import 'package:onepanel_client/features/shell/models/client_module.dart';
import 'package:onepanel_client/features/shell/widgets/desktop_module_navigation.dart';
import 'package:onepanel_client/features/shell/widgets/shell_drawer_scope.dart';
import 'package:onepanel_client/ui/desktop/common/widgets/shell_content_host.dart';
import 'package:onepanel_client/ui/desktop/common/widgets/shell_fade_through_route.dart';
import 'package:onepanel_client/ui/routing/ui_target_resolver.dart';

class ShellRouteTarget {
  const ShellRouteTarget({
    required this.module,
    required this.embedRouteInShell,
  });

  final ClientModule module;
  final bool embedRouteInShell;
}

ClientModule? shellModuleForRoute(String route) {
  return shellRouteTargetForRoute(route)?.module;
}

ShellRouteTarget? shellRouteTargetForRoute(String route) {
  switch (route) {
    case AppRoutes.server:
    case AppRoutes.serverSelection:
      return const ShellRouteTarget(
        module: ClientModule.servers,
        embedRouteInShell: false,
      );
    case AppRoutes.serverConfig:
    case AppRoutes.serverDetail:
      return const ShellRouteTarget(
        module: ClientModule.servers,
        embedRouteInShell: true,
      );
    case AppRoutes.files:
      return const ShellRouteTarget(
        module: ClientModule.files,
        embedRouteInShell: false,
      );
    case AppRoutes.fileShare:
    case AppRoutes.wgetManager:
    case AppRoutes.fileHistory:
    case AppRoutes.filePermission:
    case AppRoutes.recycleBinStatus:
      return const ShellRouteTarget(
        module: ClientModule.files,
        embedRouteInShell: true,
      );
    case AppRoutes.containers:
      return const ShellRouteTarget(
        module: ClientModule.containers,
        embedRouteInShell: false,
      );
    case '/container-create':
    case AppRoutes.containerDetail:
    case AppRoutes.containerInspect:
    case AppRoutes.containerFiles:
    case AppRoutes.containerMaintenance:
    case AppRoutes.dockerConfig:
    case AppRoutes.imageOperations:
    case AppRoutes.orchestration:
      return const ShellRouteTarget(
        module: ClientModule.containers,
        embedRouteInShell: true,
      );
    case AppRoutes.apps:
      return const ShellRouteTarget(
        module: ClientModule.apps,
        embedRouteInShell: false,
      );
    case AppRoutes.appStore:
    case AppRoutes.appDetail:
    case AppRoutes.installedAppDetail:
      return const ShellRouteTarget(
        module: ClientModule.apps,
        embedRouteInShell: true,
      );
    case AppRoutes.websites:
      return const ShellRouteTarget(
        module: ClientModule.websites,
        embedRouteInShell: false,
      );
    case AppRoutes.websiteCreate:
    case AppRoutes.websiteEdit:
    case AppRoutes.websiteDetail:
    case AppRoutes.websiteConfigCenter:
    case AppRoutes.websiteRoutingRules:
    case AppRoutes.websiteSecurityAccess:
    case AppRoutes.websiteDomains:
    case AppRoutes.websiteSiteSsl:
    case AppRoutes.websiteSslCenter:
    case AppRoutes.websiteCertificateDetail:
    case AppRoutes.websiteTemplates:
    case AppRoutes.websiteTemplateForm:
    case AppRoutes.websiteTemplateOutputs:
    case AppRoutes.websiteTemplateOutputCreate:
    case AppRoutes.websiteHttps:
    case AppRoutes.websiteRedirect:
    case AppRoutes.websiteCors:
    case AppRoutes.websiteLeech:
    case AppRoutes.websiteLog:
    case AppRoutes.websiteAuthBasic:
    case AppRoutes.websiteResource:
    case AppRoutes.websiteLoadBalancer:
    case AppRoutes.securityGatewayCenter:
      return const ShellRouteTarget(
        module: ClientModule.websites,
        embedRouteInShell: true,
      );
    case AppRoutes.ai:
      return const ShellRouteTarget(
        module: ClientModule.ai,
        embedRouteInShell: false,
      );
    case AppRoutes.vm:
      return const ShellRouteTarget(
        module: ClientModule.vm,
        embedRouteInShell: false,
      );
    case AppRoutes.alert:
      // 告警中心从服务器详情页「更多」进入，桌面壳内嵌在服务器模块内。
      return const ShellRouteTarget(
        module: ClientModule.servers,
        embedRouteInShell: true,
      );
    case AppRoutes.aiAccounts:
    case AppRoutes.aiOllamaModels:
    case AppRoutes.aiAgents:
    case AppRoutes.aiGpuHistory:
    case AppRoutes.mcpServerDetail:
    case AppRoutes.aiAgentPlugins:
      return const ShellRouteTarget(
        module: ClientModule.ai,
        embedRouteInShell: true,
      );
    case AppRoutes.securityVerification:
      return const ShellRouteTarget(
        module: ClientModule.verification,
        embedRouteInShell: false,
      );
    case AppRoutes.settings:
      return const ShellRouteTarget(
        module: ClientModule.settings,
        embedRouteInShell: false,
      );
    case AppRoutes.settingsLanguage:
    case AppRoutes.settingsTheme:
    case AppRoutes.settingsAppLock:
    case AppRoutes.settingsStorage:
    case AppRoutes.settingsUpdate:
    case AppRoutes.settingsAbout:
    case AppRoutes.settingsFeedbackCenter:
    case AppRoutes.settingsLegalCenter:
    case AppRoutes.settingsMainlandSdkDisclosure:
      return const ShellRouteTarget(
        module: ClientModule.settings,
        embedRouteInShell: true,
      );
    case AppRoutes.systemSettings:
    case AppRoutes.menuSettings:
    case AppRoutes.panelSsl:
      return const ShellRouteTarget(
        module: ClientModule.servers,
        embedRouteInShell: true,
      );

    case AppRoutes.dashboard:
    case AppRoutes.databases:
    case AppRoutes.databaseDetail:
    case AppRoutes.databaseForm:
    case AppRoutes.databaseRemote:
    case AppRoutes.databaseRedisConfig:
    case AppRoutes.databaseBackups:
    case AppRoutes.databaseUsers:
    case AppRoutes.databaseMongodb:
    case AppRoutes.databaseMysqlVariables:
    case AppRoutes.databasePgPrivileges:
    case AppRoutes.databaseRedisPersistence:
    case AppRoutes.databaseSlowLog:
    case AppRoutes.databaseRemoteConfig:
    case AppRoutes.firewall:
    case AppRoutes.firewallRules:
    case AppRoutes.firewallIps:
    case AppRoutes.firewallPorts:
    case AppRoutes.firewallRuleForm:
    case AppRoutes.firewallV2:
    case AppRoutes.firewallV2Rules:
    case AppRoutes.firewallV2Forward:
    case AppRoutes.firewallV2Docker:
    case AppRoutes.firewallV2Settings:
    case AppRoutes.terminal:
    case AppRoutes.monitoring:
    case AppRoutes.operations:
    case AppRoutes.groupCenter:
    case AppRoutes.toolbox:
    case AppRoutes.toolboxDevice:
    case AppRoutes.toolboxDisk:
    case AppRoutes.toolboxSystem:
    case AppRoutes.toolboxClam:
    case AppRoutes.toolboxFail2ban:
    case AppRoutes.toolboxFtp:
    case AppRoutes.toolboxHostTool:
    case AppRoutes.commands:
    case AppRoutes.commandForm:
    case AppRoutes.hostAssets:
    case AppRoutes.hostAssetForm:
    case AppRoutes.ssh:
    case AppRoutes.sshCerts:
    case AppRoutes.sshLogs:
    case AppRoutes.sshSessions:
    case AppRoutes.processes:
    case AppRoutes.processDetail:
    case AppRoutes.cronjobs:
    case AppRoutes.cronjobForm:
    case AppRoutes.cronjobRecords:
    case AppRoutes.scripts:
    case AppRoutes.backups:
    case AppRoutes.backupAccountForm:
    case AppRoutes.backupRecords:
    case AppRoutes.backupRecover:
    case AppRoutes.logs:
    case AppRoutes.systemLogViewer:
    case AppRoutes.taskLogDetail:
    case AppRoutes.runtimes:
    case AppRoutes.runtimeDetail:
    case AppRoutes.runtimeForm:
    case AppRoutes.phpExtensions:
    case AppRoutes.phpConfig:
    case AppRoutes.phpSupervisor:
    case AppRoutes.nodeModules:
    case AppRoutes.nodeScripts:
    case AppRoutes.openrestyCenter:
    case AppRoutes.openrestySourceEditor:
      return const ShellRouteTarget(
        module: ClientModule.servers,
        embedRouteInShell: true,
      );
  }
  return null;
}

/// Returns the [NavigatorState] of the [ShellContentHost] that wraps
/// `context`, or `null` when no host is mounted (e.g. during the first
/// frame, on a platform that does not use the desktop/tablet shell, or
/// when the caller lives outside any [ShellContentHost] such as a
/// top-level sidebar item that just wants to swap modules).
///
/// The lookup walks up the widget tree from the caller's [BuildContext]
/// to find the nearest [ShellContentHost] state. This avoids the
/// previous single-static-[GlobalKey] approach which — when the outer
/// `DesktopContentHost` mounted *all* module hosts via `IndexedStack`
/// at the same time — collided on key uniqueness and silently dropped
/// the inner `Navigator` of the previously-inactive module, which
/// manifested as "page content lost after opening several modules".
NavigatorState? findShellContentNavigator(BuildContext context) {
  // Walk the ancestor chain manually so the caller's own element is
  // also considered (findAncestorStateOfType skips the current
  // element, which matters when the caller IS a ShellContentHost
  // element — e.g. unit tests that grab `tester.element(...)`).
  final ShellContentHostState? direct = (context.widget is ShellContentHost)
      ? (context as StatefulElement).state as ShellContentHostState?
      : null;
  if (direct != null) {
    return direct.innerNavigator;
  }
  return context.findAncestorStateOfType<ShellContentHostState>()?.innerNavigator;
}

/// 泛型返回值：桌面 shell 分支可能返回 void（pushReplacement/内嵌路由），
/// 移动端 pushNamed 会透传 pop 的结果，调用方可据此在返回后刷新列表。
///
/// pushReplacementNamed 不带类型参数书写：desktop_shell_stability_policy_test
/// 以 `pushReplacementNamed(` 字面串做结构守卫。
Future<T?> openRouteRespectingShell<T extends Object?>(
  BuildContext context,
  String route, {
  Object? arguments,
}) {
  final target = shellRouteTargetForRoute(route);
  if (target != null && UiTargetResolver.resolve(context).usesDesktopShell) {
    // When the route is a sub-page of a module (e.g. container detail
    // inside the containers module) push it into the shell's inner
    // navigator so only the content area animates; the surrounding
    // NavigationRail / AppBar stays stable.
    if (target.embedRouteInShell) {
      final innerNavigator = findShellContentNavigator(context);
      if (innerNavigator != null) {
        return innerNavigator.push<T?>(
          _buildShellSubPageRoute<T>(context, route, arguments),
        );
      }
      // Fall back to the legacy behaviour when the inner navigator
      // has not been mounted yet (e.g. mid-build, or shell not yet
      // visible).
      return Navigator.of(context, rootNavigator: true).pushReplacementNamed(
        AppRoutes.home,
        arguments: _buildShellHomeArguments(
          target: target,
          route: route,
          arguments: arguments,
        ),
      );
    }

    final navigation = DesktopModuleNavigation.maybeOf(context);
    if (navigation != null) {
      navigation.onOpenModuleRoot(target.module);
      return Future<T?>.value();
    }

    return Navigator.of(context, rootNavigator: true).pushReplacementNamed(
      AppRoutes.home,
      arguments: <String, dynamic>{
        'module': target.module.storageId,
      },
    );
  }

  // 移动端访问根模块路由时，已在壳层内则原地切换标签；
  // 指向 AppRoutes.home 的壳层模块（如文件、容器）从子页跳转时清空旧栈，避免叠出多层 AppShellPage。
  if (target != null && !target.embedRouteInShell) {
    final shellScope = ShellDrawerScope.maybeOf(context);
    if (shellScope?.onSelectModule != null &&
        (route == AppRoutes.server ||
            route == AppRoutes.files ||
            route == AppRoutes.containers ||
            route == AppRoutes.settings)) {
      shellScope!.onSelectModule!(target.module);
      return Future<T?>.value();
    }
    if (route == AppRoutes.files || route == AppRoutes.containers) {
      return Navigator.of(context).pushNamedAndRemoveUntil<T?>(
        AppRoutes.home,
        (_) => false,
        arguments: <String, dynamic>{
          'module': target.module.storageId,
        },
      );
    }
  }

  // Mobile uses traditional push navigation; the shell is not involved.
  return Navigator.of(context).pushNamed<T?>(route, arguments: arguments);
}

Route<T> _buildShellSubPageRoute<T>(
  BuildContext context,
  String route,
  Object? arguments,
) {
  return ShellFadeThroughPageRoute<T>(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppDesignTokens.motionNormal,
    settings: RouteSettings(name: route, arguments: arguments),
    builder: (context) {
      // `generateEmbeddedRoute` always resolves via the route's
      // `defaultBuilder` (skipping the desktop platform override
      // that would otherwise re-host the page inside a fresh shell)
      // and returns a `PageRoute` whose builder produces the actual
      // page widget. We extract that widget and re-mount it inside
      // our own fade-through transition so the inner navigator
      // controls the animation instead of the inner route.
      final embedded = AppRouter.generateEmbeddedRoute(
        RouteSettings(name: route, arguments: arguments),
      );
      if (embedded is PageRoute<T>) {
        return embedded.buildPage(
          context,
          const AlwaysStoppedAnimation<double>(1.0),
          const AlwaysStoppedAnimation<double>(1.0),
        );
      }
      return const SizedBox.shrink();
    },
  );
}

Map<String, dynamic> _buildShellHomeArguments({
  required ShellRouteTarget target,
  required String route,
  Object? arguments,
}) {
  final shellArguments = <String, dynamic>{
    'module': target.module.storageId,
    'route': route,
  };
  if (arguments != null) {
    shellArguments['routeArgs'] = arguments;
  }
  return shellArguments;
}
