import SwiftUI

enum ServerRoute: Hashable {
    case server(ServerModel)
    case module(ModuleRoute)
    case container(name: String)
    case website(id: Int)
    case appInstall(id: Int)
    case appCatalog(key: String)
    case database(DatabaseRef)
    case vmInstance(name: String)
}

/// 数据库详情路由载荷：列表行已持有全部字段，详情页无需再次搜索。
struct DatabaseRef: Hashable {
    let scope: String
    let id: Int?
    let name: String
    let lookupName: String
    let source: String
    let engine: String
    let version: String
    let status: String
    let description: String
}

@MainActor
final class ServerNavigation: ObservableObject {
    @Published var path: [ServerRoute] = []
    @Published private(set) var activeServerID: String?

    func openServer(_ server: ServerModel, module: ModuleRoute?) {
        activeServerID = server.id
        path = [.server(server)]
        if let module {
            path.append(.module(module))
        }
    }

    /// 切换模块：把模块层替换为目标模块，模块内的详情页随模块一起退出，
    /// 服务器首页仍留在层级根部，返回语义与底部导航一致。
    func switchModule(to route: ModuleRoute) {
        let moduleIndex = path.firstIndex { element in
            if case .module = element { return true }
            return false
        }
        guard let moduleIndex else { return }
        path = Array(path.prefix(moduleIndex)) + [.module(route)]
    }
}

/// 服务器下的业务模块路由：从服务器首页进入，模块之间可通过切换菜单跳转。
enum ModuleRoute: String, CaseIterable, Identifiable {
    case containers
    case websites
    case apps
    case monitoring
    case databases
    case cronjobs
    case firewall
    case backups
    case ai
    case logs
    case virtualMachines
    case alerts
    case modelDownloader
    case runtime
    case toolbox
    case processes
    case ssh
    case disk
    case openresty
    case group
    case hostAssets
    case commands
    case scripts
    case securityGateway
    case hostDiagnostics
    case hostNetwork
    case hostTerminal
    case operationsCenter

    var id: String { rawValue }

    /// 走查钩子接受的别名：Dart 侧模块标识与枚举名并不完全一致。
    static let environmentAliases: [String: ModuleRoute] = [
        "vm": .virtualMachines,
    ]

    static func fromEnvironment(_ value: String?) -> ModuleRoute? {
        guard let value else { return nil }
        return ModuleRoute(rawValue: value) ?? environmentAliases[value]
    }

    func title(_ translations: TranslationsManager) -> String {
        switch self {
        case .containers:
            return translations.get("serverModuleContainers", fallback: "Containers")
        case .websites:
            return translations.get("serverModuleWebsites", fallback: "Websites")
        case .apps:
            return translations.get("serverModuleApps", fallback: "Apps")
        case .monitoring:
            return translations.get("serverModuleMonitoring", fallback: "Monitoring")
        case .databases:
            return translations.get("serverModuleDatabases", fallback: "Databases")
        case .cronjobs:
            return translations.get("operationsCronjobsTitle", fallback: "Cronjobs")
        case .firewall:
            return translations.get("serverModuleFirewall", fallback: "Firewall")
        case .backups:
            return translations.get("operationsBackupsTitle", fallback: "Backups")
        case .ai:
            return translations.get("serverModuleAi", fallback: "AI")
        case .logs:
            return translations.get("operationsLogsTitle", fallback: "Logs")
        case .virtualMachines:
            return translations.get("serverModuleVm", fallback: "Virtual Machines")
        case .alerts:
            return translations.get("alertPageTitle", fallback: "Alert Center")
        case .modelDownloader:
            return translations.get("modelDownloaderTabLabel", fallback: "Model Download")
        case .runtime:
            return translations.get("serverModuleRuntime", fallback: "Runtime")
        case .toolbox:
            return translations.get("toolboxCenterTitle", fallback: "Toolbox")
        case .processes:
            return translations.get("operationsProcessesTitle", fallback: "Processes")
        case .ssh:
            return translations.get("serverModuleSsh", fallback: "SSH Service")
        case .disk:
            return translations.get("toolboxDiskTitle", fallback: "Disk Management")
        case .openresty:
            return translations.get("openrestyPageTitle", fallback: "OpenResty")
        case .group:
            return translations.get("serverModuleGroup", fallback: "Host Groups")
        case .hostAssets:
            return translations.get("serverModuleHostAssets", fallback: "Host Assets")
        case .commands:
            return translations.get("serverModuleCommand", fallback: "Commands")
        case .scripts:
            return translations.get("serverModuleScriptLibrary", fallback: "Script Library")
        case .securityGateway:
            return translations.get("securityGatewayTitle", fallback: "Security Gateway")
        case .hostDiagnostics:
            return translations.get("hostDiagnosticsTitle", fallback: "Host Diagnostics")
        case .hostNetwork:
            return translations.get("hostNetworkTitle", fallback: "Network Topology")
        case .hostTerminal:
            return translations.get("serverModuleTerminal", fallback: "Terminal")
        case .operationsCenter:
            return translations.get("operationsCenterTitle", fallback: "Operations Center")
        }
    }

    var icon: String {
        switch self {
        case .containers: return "square.stack.3d.up"
        case .websites: return "globe"
        case .apps: return "app.badge"
        case .monitoring: return "chart.xyaxis.line"
        case .databases: return "cylinder.split.1x2"
        case .cronjobs: return "clock.arrow.circlepath"
        case .firewall: return "shield.lefthalf.filled"
        case .backups: return "externaldrive"
        case .ai: return "brain"
        case .logs: return "doc.text.magnifyingglass"
        case .virtualMachines: return "desktopcomputer"
        case .alerts: return "bell.badge"
        case .modelDownloader: return "arrow.down.circle"
        case .runtime: return "shippingbox"
        case .toolbox: return "wrench.and.screwdriver"
        case .processes: return "list.bullet"
        case .ssh: return "terminal"
        case .disk: return "internaldrive"
        case .openresty: return "network"
        case .group: return "folder.badge.gearshape"
        case .hostAssets: return "server.rack"
        case .commands: return "text.badge.plus"
        case .scripts: return "scroll"
        case .securityGateway: return "checkmark.shield"
        case .hostDiagnostics: return "stethoscope"
        case .hostNetwork: return "point.3.connected.trianglepath.dotted"
        case .hostTerminal: return "apple.terminal"
        case .operationsCenter: return "square.grid.2x2"
        }
    }

    @ViewBuilder
    var content: some View {
        switch self {
        case .containers: ContainersModuleView()
        case .websites: WebsitesModuleView()
        case .apps: AppsView()
        case .monitoring: MonitoringView()
        case .databases: DatabasesView()
        case .cronjobs: CronjobsView()
        case .firewall: FirewallModuleView()
        case .backups: BackupsView()
        case .ai: AIModuleView()
        case .logs: LogsModuleView()
        case .virtualMachines: VirtualMachinesModuleView()
        case .alerts: AlertModuleView()
        case .modelDownloader: ModelDownloaderModuleView()
        case .runtime: RuntimesView()
        case .toolbox: ToolboxView()
        case .processes: ProcessesView()
        case .ssh: SSHModuleView()
        case .disk: DiskManagementView()
        case .openresty: OpenrestyView()
        case .group: GroupsView()
        case .hostAssets: HostAssetsView()
        case .commands: CommandsView()
        case .scripts: ScriptLibraryView()
        case .securityGateway: SecurityGatewayView()
        case .hostDiagnostics: HostDiagnosticsView()
        case .hostNetwork: HostNetworkTopologyView()
        case .hostTerminal: HostTerminalView()
        case .operationsCenter: OperationsCenterView()
        }
    }
}

/// 设置子页路由：关于、法律、应用锁、MFA、存储透明化、脱敏诊断、更新检查与 API 探测。
enum SettingsPageRoute: String, Hashable, CaseIterable {
    case about
    case legal
    case appLock
    case appLockAndMfa
    case storage
    case storageTransparency
    case feedback
    case sanitizedDiagnostics
    case appUpdate
    case apiProbe
}

/// 模块切换菜单：在模块任一页面右上角提供全部模块入口与回服务器首页，
/// 切换任意模块时详情页随之退出，服务器首页保持为层级根。
struct ModuleSwitcherMenu: View {
    @EnvironmentObject private var translations: TranslationsManager
    @EnvironmentObject private var navigation: ServerNavigation
    let current: ModuleRoute

    var body: some View {
        Menu {
            Section {
                if let server = serverRoute {
                    Button {
                        navigation.path = [server]
                    } label: {
                        Label(translations.get("serverHomeTitle", fallback: "Server Home"),
                              systemImage: "house")
                    }
                }
            }
            Section(translations.get("serverModulesTitle", fallback: "Modules")) {
                ForEach(ModuleRoute.allCases) { route in
                    Button {
                        navigation.switchModule(to: route)
                    } label: {
                        if route == current {
                            Label(route.title(translations), systemImage: "checkmark")
                        } else {
                            Label(route.title(translations), systemImage: route.icon)
                        }
                    }
                }
            }
        } label: {
            Label(translations.get("serverModulesTitle", fallback: "Modules"), systemImage: "square.grid.2x2")
        }
        .accessibilityIdentifier("server-switch-module")
    }

    private var serverRoute: ServerRoute? {
        navigation.path.first { element in
            if case .server = element { return true }
            return false
        }
    }
}
