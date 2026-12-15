using OnePanelNativeHost;
using Xunit;

namespace OnePanelNativeHost.Tests;

/// <summary>
/// Windows 页面类型的编译期清单。
///
/// 这里不渲染页面，只用 typeof 引用每个页面类：类被重命名或删除时无法编译，
/// 构建阶段即可暴露页面清单与实现脱节。页面行为由桥接约定用例承担。
/// </summary>
public class ModulePageInventoryTests
{
    [Fact]
    public void PageTypesRemainDeclared()
    {
        var pageTypes = new[]
        {
            typeof(AIPage),
            typeof(AppsPage),
            typeof(BackupsPage),
            typeof(CommandsPage),
            typeof(ContainersPage),
            typeof(CronJobsPage),
            typeof(DashboardPage),
            typeof(DatabasePage),
            typeof(FileEditorPage),
            typeof(FilesPage),
            typeof(HostPage),
            typeof(LogsPage),
            typeof(MonitoringPage),
            typeof(OpenRestyPage),
            typeof(OrchestrationPage),
            typeof(ScriptLibraryPage),
            typeof(SecurityGatewayPage),
            typeof(SecurityPage),
            typeof(ServersPage),
            typeof(SettingsPage),
            typeof(ToolboxPage),
            typeof(WebsiteConfigPage),
            typeof(WebsitesPage),
        };

        Assert.Equal(23, pageTypes.Length);
        foreach (var pageType in pageTypes)
        {
            Assert.False(string.IsNullOrEmpty(pageType.FullName), "页面类型名字为空");
        }
    }
}
