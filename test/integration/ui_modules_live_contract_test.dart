import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/api/v2/ai_v2.dart';
import 'package:onepanel_client/api/v2/alert_v2.dart';
import 'package:onepanel_client/api/v2/app_v2.dart';
import 'package:onepanel_client/api/v2/backup_account_v2.dart';
import 'package:onepanel_client/api/v2/cronjob_v2.dart';
import 'package:onepanel_client/api/v2/firewall_v2.dart';
import 'package:onepanel_client/data/repositories/firewall_repository.dart';
import 'package:onepanel_client/api/v2/host_v2.dart';
import 'package:onepanel_client/api/v2/monitor_v2.dart';
import 'package:onepanel_client/api/v2/process_v2.dart';
import 'package:onepanel_client/api/v2/runtime_v2.dart';
import 'package:onepanel_client/api/v2/script_library_v2.dart';
import 'package:onepanel_client/api/v2/setting_v2.dart';
import 'package:onepanel_client/api/v2/ssh_v2.dart';
import 'package:onepanel_client/api/v2/vm_v2.dart';
import 'package:onepanel_client/api/v2/xpack_model_downloader_v2.dart';
import 'package:onepanel_client/core/config/api_constants.dart';
import 'package:onepanel_client/core/network/dio_client.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:onepanel_client/data/models/ai/agent_account_models.dart';
import 'package:onepanel_client/data/models/alert_models.dart';
import 'package:onepanel_client/data/models/app_models.dart';
import 'package:onepanel_client/data/models/backup_request_models.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/cronjob_list_models.dart';
import 'package:onepanel_client/data/models/firewall_models.dart';
import 'package:onepanel_client/data/models/mcp_models.dart';
import 'package:onepanel_client/data/models/model_downloader_models.dart';
import 'package:onepanel_client/data/models/runtime_models.dart';
import 'package:onepanel_client/data/models/script_library_models.dart';
import 'package:onepanel_client/data/models/ssh_cert_models.dart';
import 'package:onepanel_client/data/models/ssh_log_models.dart';

import '../test_helper.dart';

const _pkg = 'test.integration.ui_modules_live_contract';

Future<void> main() async {
  await TestConfig.initialize();

  final hasApiKey = SkipConditions.skipNoApiKey() == null;
  late final TestApiClient apiClient;
  late final DioClient client;

  if (hasApiKey) {
    apiClient = TestApiClient(
      baseUrl: TestConfig.baseUrl,
      apiKey: TestConfig.apiKey,
    );
    client = apiClient.client;
  }

  tearDownAll(() async {
    if (hasApiKey) apiClient.dispose();
    await teardownTestEnvironment();
  });

  final skipReason = SkipConditions.skipIntegration() ?? SkipConditions.skipNoApiKey();

  group('ModelDownloader 与 AI 只读真机契约', () {
    test('raw POST /xpack/model/downloader/featured/search 与 typed 解析', skip: skipReason, () async {
      final raw = await client.post<dynamic>(
        ApiConstants.buildApiPath('/xpack/model/downloader/featured/search'),
        data: const FeaturedModelSearch(page: 1, pageSize: 20).toJson(),
      );
      appLogger.iWithPackage(_pkg, 'featured raw=${raw.data}');
      final api = XpackModelDownloaderV2Api(client);
      final typed = await api.searchFeaturedModels(
        const FeaturedModelSearch(page: 1, pageSize: 20),
      );
      expect(typed.statusCode, 200);
      expect(typed.data, isNotNull);
    });

    test('raw & typed /xpack/model/downloader/tasks/search, local/search, settings', skip: skipReason, () async {
      final api = XpackModelDownloaderV2Api(client);
      final tasks = await api.searchDownloadTasks(
        const ModelDownloadTaskSearch(page: 1, pageSize: 20, includeLocal: false),
      );
      expect(tasks.statusCode, 200);

      final local = await api.searchLocalModels(
        const LocalModelSearch(page: 1, pageSize: 20),
      );
      expect(local.statusCode, 200);

      final settings = await SettingV2Api(client).getModelDownloaderSettings();
      expect(settings.statusCode, 200);
    });

    test('raw & typed /xpack/model/downloader/hf/search 与 modelscope/search', skip: skipReason, () async {
      final api = XpackModelDownloaderV2Api(client);
      final hf = await api.searchHuggingFaceModels(
        const ModelSearch(page: 1, pageSize: 5, sort: 'trending'),
      );
      expect(hf.statusCode, 200);
      final ms = await api.searchModelScopeModels(
        const ModelSearch(page: 1, pageSize: 5, sort: 'trending'),
      );
      expect(ms.statusCode, 200);
    });

    test('AI 模块全部只读 typed 接口', skip: skipReason, () async {
      final aiApi = AIV2Api(client);
      await aiApi.searchOllamaModels(SearchWithPage(page: 1, pageSize: 20));
      await aiApi.loadGpuInfo();
      await MonitorV2Api(client).getGpuOptionsRaw();
      await aiApi.searchMcpServers(McpServerSearch(page: 1, pageSize: 20));
      await aiApi.getMcpBindDomain();
      await aiApi.pageAgents(SearchWithPage(page: 1, pageSize: 20));
      await aiApi.getAgentProviders();
      await aiApi.pageAgentAccounts(const AgentAccountSearch());
      await aiApi.getAccountCounts();
    });
  });

  group('其余 UI 模块只读真机契约', () {
    test('Apps / Runtimes / Cronjobs / Backups / Processes / SSH / Scripts', skip: skipReason, () async {
      final appApi = AppV2Api(client);
      await appApi.getAppTags();
      await appApi.searchApps(AppSearchRequest(page: 1, pageSize: 10));
      await appApi.searchInstalledApps(AppInstalledSearchRequest(page: 1, pageSize: 10));
      await appApi.getIgnoredAppDetails();

      await RuntimeV2Api(client).getRuntimes(const RuntimeSearch(page: 1, pageSize: 20, type: 'php'));
      await CronjobV2Api(client).searchCronjobs(const CronjobListQuery(page: 1, pageSize: 20));
      await BackupAccountV2Api(client).searchBackupAccounts(const BackupAccountSearchRequest(page: 1, pageSize: 20));
      await BackupAccountV2Api(client).searchBackupRecords(const BackupRecordQuery(type: 'app', page: 1, pageSize: 20));
      await ProcessV2Api(client).getListeningProcesses();
      await SshV2Api(client).getSshInfo();
      await SshV2Api(client).searchSshCerts(const SshCertSearchRequest(page: 1, pageSize: 20));
      await SshV2Api(client).searchSshLogs(const SshLogSearchRequest(page: 1, pageSize: 20));
      await ScriptLibraryV2Api(client).searchScripts(const ScriptLibraryQuery(page: 1, pageSize: 20));
    });

    test(
      'HostDiagnostics / Firewall / VM / Alert 只读 typed 接口',
      skip: skipReason,
      timeout: const Timeout(Duration(minutes: 2)),
      () async {
      final hostApi = HostV2Api(client);
      await hostApi.getDiagnosticsSummary();
      await hostApi.getDiagnosticsGoroutines();

      final firewallApi = FirewallV2Api(client);
      await firewallApi.loadFirewallBaseInfo();
      await const FirewallRepository().searchRules(
        firewallApi,
        FirewallRuleSearch(page: 1, pageSize: 20),
      );

      final alertApi = AlertV2Api(client);
      await alertApi.searchAlerts(const AlertSearch(page: 1, pageSize: 20, orderBy: 'created_at', order: 'descending'));
      await alertApi.searchAlertLogs(AlertLogSearch(page: 1, pageSize: 20));

      await VMV2Api(client).getVMEnvironment();
    });
  });
}
