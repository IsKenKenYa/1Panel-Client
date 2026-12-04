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
            AppShellView.self,
            AppsView.self,
            BackupDetailView.self,
            BackupsView.self,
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
            FileContentView.self,
            FilesView.self,
            FirewallModuleView.self,
            FirewallView.self,
            LegalCenterView.self,
            LogsModuleView.self,
            ModelDownloaderModuleView.self,
            MonitorHistory.self,
            MonitoringView.self,
            SecurityView.self,
            ServerHomeView.self,
            ServersView.self,
            SettingsView.self,
            VMInstanceDetailView.self,
            VMInstanceMonitorView.self,
            VirtualMachinesModuleView.self,
            WebsiteCertificatesView.self,
            WebsiteDetailView.self,
            WebsitesView.self,
        ]
    }

    func testPageTypesRemainDeclared() {
        XCTAssertEqual(pageTypes.count, 41, "页面清单数量与实现不一致")
        for type in pageTypes {
            XCTAssertFalse(String(describing: type).isEmpty, "页面类型名字为空")
        }
    }
}
