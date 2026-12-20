import AppKit
import AppleSharedUI
import FlutterMacOS
import SwiftUI

final class MainShellNavigation: ObservableObject {
    @Published var selectedModule: String? = "dashboard"
}

struct MainShellView: View {
    @StateObject private var theme = ThemeManager.shared
    @StateObject private var translations = TranslationsManager.shared
    @StateObject private var settings = SettingsViewModel()
    @ObservedObject var navigation: MainShellNavigation
    @ObservedObject var appLock: MacOSAppLockController

    let flutterViewController: FlutterViewController

    var body: some View {
        gatedContent
            .environmentObject(theme)
            .environmentObject(translations)
            .environment(\.translationsProvider, translations)
            .frame(minWidth: 600, maxWidth: .infinity, minHeight: 400, maxHeight: .infinity)
            .task {
                translations.load {}
                ChannelManager.shared.recordBreadcrumb(action: navigation.selectedModule ?? "dashboard")
            }
            .onChange(of: navigation.selectedModule) { module in
                guard let module else { return }
                ChannelManager.shared.recordBreadcrumb(action: module)
            }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in
                appLock.applicationResignedActive()
            }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                appLock.applicationBecameActive()
            }
    }

    @ViewBuilder
    private var gatedContent: some View {
        if appLock.isLocked {
            AppLockGateView(appLock: appLock)
        } else {
            splitView
        }
    }

    private var sidebarSelectionBinding: Binding<String?> {
        Binding(
            get: { navigation.selectedModule },
            set: { newValue in
                guard navigation.selectedModule != newValue else { return }
                DispatchQueue.main.async {
                    navigation.selectedModule = newValue
                }
            }
        )
    }

    private var splitView: some View {
        NavigationSplitView {
            SidebarView(selectedModule: sidebarSelectionBinding)
                // 翻译尚未加载时也要显示品牌名；appName 的语言文件值同为 KenPanel。
                .navigationTitle(translations.get("appName", fallback: "KenPanel"))
                .navigationSplitViewColumnWidth(min: 180, ideal: 216, max: 300)
        } detail: {
            detailContent
        }
    }
    
    @ViewBuilder
    private var detailContent: some View {
        if let module = navigation.selectedModule, appLock.requiresUnlock(for: module) {
            AppLockGateView(appLock: appLock, moduleId: module)
        } else if let module = navigation.selectedModule {
            switch module {
            case "dashboard":
                DashboardView()
            case "servers":
                ServersView()
            case "websites":
                WebsitesView()
            case "databases":
                DatabasesView()
            case "containers":
                ContainersView()
            case "apps":
                AppsView()
            case "virtualMachines":
                VirtualMachinesView()
            case "alerts":
                AlertModuleView()
            case "modelDownloader":
                ModelDownloaderView()
            case "logs":
                LogsModuleView()
            case "security":
                SecurityView()
            case "securityGateway":
                SecurityGatewayView()
            case "hostDiagnostics":
                HostDiagnosticsView()
            case "operationsCenter":
                OperationsCenterView { moduleId in
                    navigation.selectedModule = moduleId
                }
            case "hostNetwork":
                HostNetworkTopologyView()
            case "hostTerminal":
                HostTerminalView()
            case "hostAssets":
                HostAssetsView()
            case "groups":
                GroupsView()
            case "openresty":
                OpenrestyView()
            case "runtimes":
                RuntimesView()
            case "processes":
                ProcessesView()
            case "toolbox":
                ToolboxView()
            case "disk":
                DiskManagementView()
            case "ssh":
                SSHModuleView()
            case "commands":
                CommandsView()
            case "scripts":
                ScriptLibraryView()
            case "files":
                FilesView()
            case "monitoring":
                MonitoringView()
            case "firewall":
                FirewallModuleView()
            case "cronjobs":
                CronJobsView()
            case "backups":
                BackupsView()
            case "ai":
                AIView()
            case "settings":
                SettingsView(viewModel: settings, appLock: appLock) {
                    navigation.selectedModule = "servers"
                }
            default:
                FlutterContentView(flutterViewController: flutterViewController)
            }
        } else {
            Text(translations.get("serverModulesTitle", fallback: "Modules"))
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}
