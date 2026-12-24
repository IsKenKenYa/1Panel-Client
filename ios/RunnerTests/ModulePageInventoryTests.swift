import AppleSharedUI
import XCTest
@testable import Runner

/// iOS 页面类型的编译期清单。
///
/// 这里不渲染页面，只引用每个页面文件里的主视图类型：类型被重命名或删除时
/// 这个用例无法编译，从而在 CI 的构建阶段暴露页面清单与实现脱节。
/// 渲染行为由 `ContainerLogsFollowViewRenderTests` 等专项用例承担。
@MainActor
final class ModulePageInventoryTests: XCTestCase {
    private var pageTypes: [Any.Type] {
        [
            AIModelsView.self,
            AIModuleView.self,
            AboutView.self,
            AlertModuleView.self,
            AppCatalogDetailView.self,
            AppIconView.self,
            AppInstallDetailView.self,
            AppLockSettingsView.self,
            AppShellView.self,
            AppsView.self,
            BackupDetailView.self,
            BackupsView.self,
            CommandsView.self,
            ContainerComposeListView.self,
            ContainerDetailView.self,
            ContainerFilesView.self,
            ContainerLogsFollowView.self,
            ContainerTerminalView.self,
            ContainersModuleView.self,
            ContainersView.self,
            CronjobDetailView.self,
            CronjobsView.self,
            DatabaseDetailView.self,
            DatabasesView.self,
            FeedbackCenterView.self,
            FileContentView.self,
            FilesView.self,
            FirewallModuleView.self,
            FirewallView.self,
            HostDiagnosticsView.self,
            HostNetworkTopologyView.self,
            HostTerminalView.self,
            LegalCenterView.self,
            LogsModuleView.self,
            MfaVerificationView.self,
            ModelDownloaderModuleView.self,
            MonitorHistory.self,
            MonitoringView.self,
            OperationsCenterView.self,
            ScriptLibraryView.self,
            SecurityGatewayView.self,
            SecurityView.self,
            ServerHomeView.self,
            ServersView.self,
            SettingsView.self,
            StorageSettingsView.self,
            VMInstanceDetailView.self,
            VMInstanceMonitorView.self,
            VirtualMachinesModuleView.self,
            WebsiteCertificatesView.self,
            WebsiteDetailView.self,
            WebsiteDnsRecordsView.self,
            WebsitesView.self,
            AppleSharedUI.AiAgentChannelsView.self,
            AppleSharedUI.AiAgentExtensionsView.self,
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
        XCTAssertEqual(pageTypes.count, 67, "页面清单数量与实现不一致")
        for type in pageTypes {
            XCTAssertFalse(String(describing: type).isEmpty, "页面类型名字为空")
        }
    }
}
