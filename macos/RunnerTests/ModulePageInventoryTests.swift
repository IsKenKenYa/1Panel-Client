import XCTest
@testable import Runner

/// macOS 页面类型的编译期清单。
///
/// 这里不渲染页面，只引用每个页面文件里的主视图类型：类型被重命名或删除时
/// 这个用例无法编译，从而在构建阶段暴露页面清单与实现脱节。
/// 渲染行为由容器日志相关的专项用例承担。
@MainActor
final class ModulePageInventoryTests: XCTestCase {
    private var pageTypes: [Any.Type] {
        [
            AIView.self,
            AlertModuleView.self,
            AppLockGateView.self,
            AppsView.self,
            BackupAccountsSectionView.self,
            BackupsView.self,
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
            FileContentView.self,
            FilesView.self,
            FirewallModuleView.self,
            FirewallView.self,
            FlutterContentView.self,
            LogsModuleView.self,
            MainShellView.self,
            ModelDownloaderView.self,
            MonitoringView.self,
            SecurityView.self,
            ServersView.self,
            SettingsView.self,
            SidebarView.self,
            VMInstanceDetailView.self,
            VMInstanceMonitorView.self,
            VirtualMachinesView.self,
            VisualEffectView.self,
            WebsiteDetailView.self,
            WebsitesView.self,
        ]
    }

    func testPageTypesRemainDeclared() {
        XCTAssertEqual(pageTypes.count, 35, "页面清单数量与实现不一致")
        for type in pageTypes {
            XCTAssertFalse(String(describing: type).isEmpty, "页面类型名字为空")
        }
    }
}
