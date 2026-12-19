import SwiftUI

struct SidebarItem: Identifiable, Hashable {
    let id: String
    let titleKey: String
    let fallback: String
    let symbolName: String
}

/// macOS 侧栏：按 HIG 惯例分组（系统 / 功能模块 / 自动化），设置置底。
/// List(selection:) 直接驱动 NavigationSplitView 详情列。
struct SidebarView: View {
    @Binding var selectedModule: String?
    @EnvironmentObject var translations: TranslationsManager

    private let systemItems: [SidebarItem] = [
        SidebarItem(id: "dashboard", titleKey: "serverModuleDashboard", fallback: "Dashboard", symbolName: "gauge.with.dots.needle.bottom.100percent"),
        SidebarItem(id: "monitoring", titleKey: "serverModuleMonitoring", fallback: "Monitoring", symbolName: "chart.xyaxis.line"),
        SidebarItem(id: "logs", titleKey: "operationsLogsTitle", fallback: "Logs", symbolName: "doc.text.magnifyingglass"),
        SidebarItem(id: "security", titleKey: "navSecurity", fallback: "Security", symbolName: "shield"),
        SidebarItem(id: "securityGateway", titleKey: "securityGatewayTitle", fallback: "Security Gateway", symbolName: "checkmark.shield"),
        SidebarItem(id: "hostDiagnostics", titleKey: "hostDiagnosticsTitle", fallback: "Host Diagnostics", symbolName: "stethoscope"),
        SidebarItem(id: "operationsCenter", titleKey: "operationsCenterTitle", fallback: "Operations Center", symbolName: "square.grid.2x2"),
        SidebarItem(id: "hostNetwork", titleKey: "hostNetworkTitle", fallback: "Network Topology", symbolName: "point.3.connected.trianglepath.dotted"),
        SidebarItem(id: "hostTerminal", titleKey: "serverModuleTerminal", fallback: "Terminal", symbolName: "apple.terminal"),
    ]

    private let moduleItems: [SidebarItem] = [
        SidebarItem(id: "servers", titleKey: "navServer", fallback: "Servers", symbolName: "server.rack"),
        SidebarItem(id: "hostAssets", titleKey: "serverModuleHostAssets", fallback: "Host Assets", symbolName: "desktopcomputer.and.arrow.down"),
        SidebarItem(id: "groups", titleKey: "serverModuleGroup", fallback: "Host Groups", symbolName: "folder.badge.gearshape"),
        SidebarItem(id: "websites", titleKey: "serverModuleWebsites", fallback: "Websites", symbolName: "globe"),
        SidebarItem(id: "openresty", titleKey: "openrestyPageTitle", fallback: "OpenResty", symbolName: "network"),
        SidebarItem(id: "databases", titleKey: "serverModuleDatabases", fallback: "Databases", symbolName: "externaldrive.connected.to.line.below"),
        SidebarItem(id: "containers", titleKey: "serverModuleContainers", fallback: "Containers", symbolName: "square.stack.3d.up"),
        SidebarItem(id: "runtimes", titleKey: "serverModuleRuntime", fallback: "Runtime", symbolName: "shippingbox"),
        SidebarItem(id: "processes", titleKey: "operationsProcessesTitle", fallback: "Processes", symbolName: "list.bullet"),
        SidebarItem(id: "apps", titleKey: "serverModuleApps", fallback: "Apps", symbolName: "app.badge"),
        SidebarItem(id: "virtualMachines", titleKey: "serverModuleVm", fallback: "Virtual Machines", symbolName: "desktopcomputer"),
        SidebarItem(id: "alerts", titleKey: "alertPageTitle", fallback: "Alerts", symbolName: "bell.badge"),
        SidebarItem(id: "modelDownloader", titleKey: "modelDownloaderTabLabel", fallback: "Model Download", symbolName: "arrow.down.circle"),
        SidebarItem(id: "files", titleKey: "navFiles", fallback: "Files", symbolName: "folder"),
        SidebarItem(id: "toolbox", titleKey: "toolboxCenterTitle", fallback: "Toolbox", symbolName: "wrench.and.screwdriver"),
        SidebarItem(id: "disk", titleKey: "toolboxDiskTitle", fallback: "Disk Management", symbolName: "internaldrive"),
        SidebarItem(id: "ssh", titleKey: "serverModuleSsh", fallback: "SSH Service", symbolName: "terminal"),
    ]

    private let automationItems: [SidebarItem] = [
        SidebarItem(id: "firewall", titleKey: "serverModuleFirewall", fallback: "Firewall", symbolName: "network.badge.shield.half.filled"),
        SidebarItem(id: "cronjobs", titleKey: "operationsCronjobsTitle", fallback: "Cronjobs", symbolName: "timer"),
        SidebarItem(id: "commands", titleKey: "serverModuleCommand", fallback: "Commands", symbolName: "text.badge.plus"),
        SidebarItem(id: "scripts", titleKey: "serverModuleScriptLibrary", fallback: "Script Library", symbolName: "scroll"),
        SidebarItem(id: "backups", titleKey: "operationsBackupsTitle", fallback: "Backups", symbolName: "archivebox"),
        SidebarItem(id: "ai", titleKey: "serverModuleAi", fallback: "AI", symbolName: "cpu.fill"),
    ]

    private let settingsItem = SidebarItem(id: "settings", titleKey: "navSettings", fallback: "Settings", symbolName: "gearshape")

    var body: some View {
        List(selection: $selectedModule) {
            Section(translations.get("operationsCenterSystemSectionTitle", fallback: "System")) {
                ForEach(systemItems) { item in
                    sidebarRow(item)
                }
            }

            Section(translations.get("serverModulesTitle", fallback: "Modules")) {
                ForEach(moduleItems) { item in
                    sidebarRow(item)
                }
            }

            Section(translations.get("operationsCenterAutomationSectionTitle", fallback: "Automation")) {
                ForEach(automationItems) { item in
                    sidebarRow(item)
                }
            }

            Section {
                sidebarRow(settingsItem)
            }
        }
        .listStyle(.sidebar)
    }

    @ViewBuilder
    private func sidebarRow(_ item: SidebarItem) -> some View {
        Label {
            Text(translations.get(item.titleKey, fallback: item.fallback))
        } icon: {
            Image(systemName: item.symbolName)
        }
        .tag(item.id)
    }
}
