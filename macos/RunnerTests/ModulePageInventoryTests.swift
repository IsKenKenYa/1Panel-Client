import AppleSharedUI
import XCTest
@testable import Runner

/// macOS 页面类型的编译期清单。
///
/// 这里不渲染页面，只引用每个页面文件里的主视图类型：类型被重命名或删除时
/// 这个用例无法编译，从而在 CI 的构建阶段暴露页面清单与实现脱节。
/// 渲染行为由容器日志相关的专项用例承担。
@MainActor
final class ModulePageInventoryTests: XCTestCase {
    private var pageTypes: [Any.Type] {
        [
            AIView.self,
            AlertModuleView.self,
            AppLockGateView.self,
            AppLockSettingsView.self,
            AppsView.self,
            BackupAccountsSectionView.self,
            BackupsView.self,
            CommandsView.self,
            ContainerComposeDetailView.self,
            ContainerComposeProject.self,
            ContainerDetailView.self,
            ContainerFilesView.self,
            ContainerTerminalView.self,
            ContainersView.self,
            CronJobsView.self,
            DashboardView.self,
            DatabaseDetailView.self,
            DatabasesView.self,
            DiskManagementView.self,
            FeedbackCenterView.self,
            FileContentView.self,
            FilesView.self,
            FirewallModuleView.self,
            FirewallView.self,
            FlutterContentView.self,
            GroupsView.self,
            HostAssetsView.self,
            HostDiagnosticsView.self,
            HostNetworkTopologyView.self,
            HostTerminalView.self,
            LegalCenterView.self,
            LogsModuleView.self,
            MainShellView.self,
            MfaVerificationView.self,
            ModelDownloaderView.self,
            MonitoringView.self,
            OpenrestyView.self,
            OperationsCenterView.self,
            ProcessesView.self,
            RuntimesView.self,
            SSHModuleView.self,
            ScriptLibraryView.self,
            SecurityGatewayView.self,
            SecurityView.self,
            ServersView.self,
            SettingsView.self,
            SidebarView.self,
            StorageSettingsView.self,
            ToolboxView.self,
            VMInstanceDetailView.self,
            VMInstanceMonitorView.self,
            VirtualMachinesView.self,
            VisualEffectView.self,
            WebsiteDetailView.self,
            WebsiteDnsRecordsView.self,
            WebsitesView.self,
            AppleSharedUI.AiAgentChannelsView.self,
            AppleSharedUI.AiAgentExtensionsView.self,
            AppleSharedUI.AiAgentsWorkspaceView.self,
            AppleSharedUI.AiHermesSessionsView.self,
            AppleSharedUI.ApiProbeView.self,
            AppleSharedUI.AppLockAndMfaView.self,
            AppleSharedUI.AppUpdateCheckView.self,
            AppleSharedUI.CommandsAndScriptsView.self,
            AppleSharedUI.HostDiagnosticsView.self,
            AppleSharedUI.MainlandSdkDisclosureView.self,
            AppleSharedUI.NativeFileMediaPreviewView.self,
            AppleSharedUI.PasskeySecurityView.self,
            AppleSharedUI.SanitizedDiagnosticsView.self,
            AppleSharedUI.SecurityGatewayView.self,
            AppleSharedUI.StorageTransparencyView.self,
        ]
    }

    func testPageTypesRemainDeclared() {
        XCTAssertEqual(pageTypes.count, 71, "页面清单数量与实现不一致")
        for type in pageTypes {
            XCTAssertFalse(String(describing: type).isEmpty, "页面类型名字为空")
        }
    }
}
