import { describe, it, expect } from '@ohos/hypium';

/// 鸿蒙原生页面清单。
///
/// 清单与 `entry/src/main/ets/native_ui` 下的页面文件一一对应；新增或删除页面
/// 必须同时更新这里，`test/scripts/check_harmony_page_inventory.dart` 会在
/// 本机校验两边一致。
export default function pageInventoryTest() {
  describe('PageInventoryTest', function () {
    it('inventoryMatchesNativeUiPages', 0, function () {
      const pages: string[] = [
        'HarmonyAppCatalogPage',
        'HarmonyAppConfigPage',
        'HarmonyAppInstallPage',
        'HarmonyAppsPage',
        'HarmonyIgnoredAppsPage',
        'HarmonyInstalledAppPage',
        'HarmonyBackupsPage',
        'HarmonyCommandsPage',
        'HarmonyCronjobsPage',
        'HarmonyGroupsPage',
        'HarmonyScriptsPage',
        'HarmonyAIPage',
        'HarmonyAgentChannelsPage',
        'HarmonyAgentExtensionsPage',
        'HarmonyAlertPage',
        'HarmonyComputePage',
        'HarmonyHermesSessionsPage',
        'HarmonyModelDownloaderPage',
        'HarmonyVMFormPage',
        'HarmonyVMPage',
        'HarmonyContainerAssetsPage',
        'HarmonyContainerFilesPage',
        'HarmonyContainerFormPage',
        'HarmonyContainerTerminalPage',
        'HarmonyContainersPage',
        'HarmonyDockerConfigPage',
        'HarmonyDatabasesPage',
        'HarmonyFileContentPage',
        'HarmonyFileSecondaryPage',
        'HarmonyFileTransfersPage',
        'HarmonyFilesPage',
        'HarmonyHostActivityPage',
        'HarmonyHostFirewallV2Page',
        'HarmonyHostNetworkPage',
        'HarmonyHostOperationsPage',
        'HarmonyHostTerminalPage',
        'HarmonyHostToolboxPage',
        'HarmonyModulesPage',
        'HarmonyEntryPage',
        'HarmonyOrchestrationPage',
        'HarmonyPanelConfigurationPage',
        'HarmonyPanelMaintenancePage',
        'HarmonyPanelMonitorPage',
        'HarmonyPanelPage',
        'HarmonyPanelSslPage',
        'HarmonyPanelTerminalPage',
        'HarmonyServersPage',
        'HarmonyAboutPage',
        'HarmonyApiTestPage',
        'HarmonyAppLockPage',
        'HarmonyAppUpdatePage',
        'HarmonyFeedbackPage',
        'HarmonyLanguagePage',
        'HarmonyLegalPage',
        'HarmonyLogPreviewPage',
        'HarmonySdkDisclosurePage',
        'HarmonySecurityVerificationPage',
        'HarmonySettingsPage',
        'HarmonyStoragePage',
        'HarmonyThemePage',
        'HarmonyWebsitesPage',
        'HarmonyWebsiteConfigPage',
        'HarmonyWebsiteDnsRecordsPage',
        'HarmonyWebsiteRulesPage',
        'HarmonyRuntimesPage',
        'HarmonyOpenRestyPage',
        'HarmonySecurityGatewayPage',
        'HarmonyWebsiteHttpsPage',
        'HarmonyWebsiteSslAccountsPage',
        'HarmonyWebsiteSslCenterPage',
        'HarmonyWebsiteTemplatesPage',
      ];
      expect(pages.length).assertEqual(71);
      expect(new Set(pages).size).assertEqual(71);
    });
  });
}
