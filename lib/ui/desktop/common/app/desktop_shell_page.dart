import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:onepanel_client/core/i18n/l10n_x.dart';
import 'package:onepanel_client/core/channel/windows/windows_capability_whitelist.dart';
import 'package:onepanel_client/core/channel/windows/windows_shell_bridge.dart';
import 'package:onepanel_client/core/layout/adaptive_layout.dart';
import 'package:onepanel_client/core/utils/platform_utils.dart';
import 'package:onepanel_client/features/shell/app_shell_page.dart';
import 'package:onepanel_client/features/shell/controllers/current_server_controller.dart';
import 'package:onepanel_client/features/shell/controllers/pinned_modules_controller.dart';
import 'package:onepanel_client/features/shell/models/client_module.dart';
import 'package:onepanel_client/features/shell/server_route_observer.dart';
import 'package:onepanel_client/features/shell/widgets/desktop_module_navigation.dart';
import 'package:onepanel_client/features/shell/widgets/desktop_shell_scope.dart';
import 'package:onepanel_client/features/shell/widgets/server_switcher_action.dart';
import 'package:onepanel_client/ui/desktop/common/widgets/desktop_content_host.dart';
import 'package:onepanel_client/ui/desktop/common/widgets/desktop_quick_palette.dart';
import 'package:onepanel_client/ui/desktop/common/widgets/desktop_sidebar.dart';
import 'package:onepanel_client/ui/desktop/common/widgets/desktop_top_tool_area.dart';
import 'package:onepanel_client/ui/routing/ui_target.dart';

/// Desktop shell entry for platforms that use Flutter-managed UI (Linux/Web).
///
/// This is the "true desktop shell": sidebar + top tool area + content.
class DesktopShellPage extends StatefulWidget {
  const DesktopShellPage({
    super.key,
    this.initialIndex = 0,
    this.initialModuleId,
    this.initialEmbeddedRouteName,
    this.initialEmbeddedRouteArguments,
    this.useWebNavigation = false,
  });

  final int initialIndex;
  final String? initialModuleId;
  final String? initialEmbeddedRouteName;
  final Object? initialEmbeddedRouteArguments;
  final bool useWebNavigation;

  @override
  State<DesktopShellPage> createState() => _DesktopShellPageState();
}

class _DesktopShellPageState extends State<DesktopShellPage> {
  final _contentKey = GlobalKey<DesktopContentHostState>();
  late ClientModule _selectedModule;
  bool _sidebarCollapsed = false;
  bool _supportsAlwaysOnTop = false;
  bool _alwaysOnTop = false;
  late final _embeddedRoute = ShellEmbeddedRoute(
    widget.initialEmbeddedRouteName, widget.initialEmbeddedRouteArguments,
  );

  @override
  void initState() {
    super.initState();
    _selectedModule =
        initialShellModule(widget.initialIndex, widget.initialModuleId);
    if (PlatformUtils.isWindows) {
      _loadWindowsWindowState();
    }
  }

  Future<void> _loadWindowsWindowState() async {
    final bridge = WindowsShellBridge();
    final capabilities = await bridge.getCapabilities();
    if (!mounted || !capabilities.supportsAlwaysOnTop) {
      return;
    }
    final state = await bridge.getWindowState();
    if (!mounted) {
      return;
    }
    setState(() {
      _supportsAlwaysOnTop = true;
      _alwaysOnTop = state.isAlwaysOnTop;
    });
  }

  Future<void> _toggleAlwaysOnTop() async {
    final next = !_alwaysOnTop;
    final ok = await WindowsShellBridge().performWindowCommand(
      WindowsWindowCommand.setAlwaysOnTop,
      enabled: next,
    );
    if (!mounted || !ok) {
      return;
    }
    setState(() => _alwaysOnTop = next);
  }

  void _selectModule(ClientModule module) {
    setState(() {
      _selectedModule = module;
      _embeddedRoute.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final content = Consumer2<CurrentServerController, PinnedModulesController>(
      builder: (context, currentServer, pinnedModules, _) {
        final scheme = Theme.of(context).colorScheme;
        final panelType = currentServer.currentServer?.panelType;
        final modules = shellModulesForPanel(panelType, pinnedModules.pins);
        final selectedModule =
            _selectedModule.forServer(currentServer.currentServer);
        final revision = currentServer.currentServer?.revision;
        _embeddedRoute.updateConnection(currentServer.currentServerId, revision);
        ServerRouteObserver.setActiveModule(context,
            module: selectedModule,
            needsServer: selectedModule.requiresServer ||
                routeNeedsServerConnection(_embeddedRoute.name));
        final moduleContent = DesktopContentHost(
          key: _contentKey,
          module: selectedModule,
          serverId: currentServer.currentServerId,
          serverRevision: revision,
          panelType: panelType,
          embeddedRoute: _embeddedRoute.name,
          embeddedRouteArguments: _embeddedRoute.arguments,
        );
        final spec = AdaptiveLayoutSpec.of(context);
        if (widget.useWebNavigation && !spec.isDesktop) {
          return AppShellPage(
            selectedModule: selectedModule,
            onSelectModule: _selectModule,
            body: moduleContent,
            tabletKind: spec.isTablet ? TabletKind.webTablet : TabletKind.none,
          );
        }
        final placement = DesktopNavigationPlacement.of(context);
        final useDrawer = placement == DesktopNavigationPlacement.drawer;
        void openModule(ClientModule module) =>
            ServerSwitcherAction.openModule(context, module, _selectModule);
        void openPalette() => showDesktopQuickPalette(
              context,
              modules: modules,
              onSelectModule: openModule,
            );
        final sidebar = DesktopSidebar(
          extended:
              placement != DesktopNavigationPlacement.rail && !_sidebarCollapsed,
          onToggleExtended: placement == DesktopNavigationPlacement.sidebar
              ? () => setState(() => _sidebarCollapsed = !_sidebarCollapsed)
              : null,
          modules: modules,
          selectedModule: selectedModule,
          hasServer: currentServer.hasServer,
          onSelect: openModule,
        );
        final scaffold = Scaffold(
          backgroundColor: scheme.surface,
          drawer: useDrawer ? Drawer(child: sidebar) : null,
          body: Column(
            children: [
              DesktopTopToolArea(
                showMenuButton: useDrawer,
                selectedModule: selectedModule,
                onOpenSettings: () => _selectModule(ClientModule.settings),
                onOpenQuickPalette: openPalette,
                trailingActions: <Widget>[
                  if (_supportsAlwaysOnTop)
                    IconButton(
                      tooltip: context.l10n.desktopAlwaysOnTop,
                      onPressed: _toggleAlwaysOnTop,
                      icon: Icon(
                        _alwaysOnTop
                            ? Icons.push_pin
                            : Icons.push_pin_outlined,
                      ),
                    ),
                ],
              ),
              Expanded(
                child: Row(
                  children: [
                    if (!useDrawer) sidebar,
                    Expanded(
                      child: ColoredBox(
                        color: scheme.surface,
                        child: DesktopShellScope(child: moduleContent),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
        return DesktopModuleShortcuts(
          modifier: PlatformUtils.isMacOS
              ? LogicalKeyboardKey.meta
              : LogicalKeyboardKey.control,
          modules: modules,
          onSelect: openModule,
          onOpenPalette: openPalette,
          child: scaffold,
        );
      },
    );
    return DesktopModuleNavigation(
      onOpenModuleRoot: (module) {
        _contentKey.currentState?.openModuleRoot(module);
        _selectModule(module);
      },
      child: content,
    );
  }
}
