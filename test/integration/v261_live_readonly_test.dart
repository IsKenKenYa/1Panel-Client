// 1Panel v2.6.1 严格只读真机联调测试。
//
// 安全红线：
// 1. 仅调用只读查询端点，严禁调用任何写入、修改、启停、重启、删除或网络变更接口。
// 2. 严禁打印 API Key、口令、邮箱、域名细节或未脱敏公网 IP（输出前统一脱敏）。
// 3. 仅在配置了 .env 凭据且 RUN_INTEGRATION_TESTS=true 时执行，离线 CI 自动跳过。
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/api/v2/ai_v2.dart';
import 'package:onepanel_client/api/v2/api_response_parser.dart';
import 'package:onepanel_client/api/v2/app_v2.dart';
import 'package:onepanel_client/api/v2/backup_account_v2.dart';
import 'package:onepanel_client/api/v2/container_v2.dart';
import 'package:onepanel_client/api/v2/cronjob_v2.dart';
import 'package:onepanel_client/api/v2/database_v2.dart';
import 'package:onepanel_client/api/v2/file_v2.dart';
import 'package:onepanel_client/api/v2/host_network_v2.dart';
import 'package:onepanel_client/api/v2/host_v2.dart';
import 'package:onepanel_client/api/v2/setting_v2.dart';
import 'package:onepanel_client/api/v2/toolbox_v2.dart';
import 'package:onepanel_client/api/v2/website_v2.dart';
import 'package:onepanel_client/core/config/api_constants.dart';
import 'package:onepanel_client/core/network/network_exceptions.dart';
import 'package:onepanel_client/data/models/ai/agent_account_models.dart';
import 'package:onepanel_client/data/models/backup_request_models.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/cronjob_list_models.dart';
import 'package:onepanel_client/data/models/database_models.dart';
import 'package:onepanel_client/data/models/file/file_info.dart';
import 'package:onepanel_client/data/models/host_asset_models.dart';
import 'package:onepanel_client/data/models/mcp_models.dart';
import 'package:onepanel_client/data/models/website_dns_record_models.dart';

import '../test_helper.dart';

String _maskSensitive(String input) {
  var result = input.replaceAll(
    RegExp(r'\b(\d{1,3})\.(\d{1,3})\.\d{1,3}\.\d{1,3}\b'),
    r'$1.$2.x.x',
  );
  if (TestConfig.apiKey.isNotEmpty) {
    result = result.replaceAll(TestConfig.apiKey, '<API_KEY>');
  }
  if (TestConfig.baseUrl.isNotEmpty) {
    result = result.replaceAll(TestConfig.baseUrl, '<TEST_PANEL>');
  }
  return result;
}

void _log(String line) {
  stdout.writeln('[v261-live] ${_maskSensitive(line)}');
}

String _keysOf(Object? value) {
  if (value is Map) {
    final keys = value.keys.map((k) => k.toString()).toList()..sort();
    return keys.join(',');
  }
  return value?.runtimeType.toString() ?? 'null';
}

Future<void> main() async {
  // 禁止启用 TestWidgetsFlutterBinding，避免劫持 HttpClient。
  await TestConfig.initialize();

  final skipReason =
      SkipConditions.skipIntegration() ?? SkipConditions.skipNoApiKey();
  late final TestApiClient apiClient;
  late final SettingV2Api settingApi;
  late final AIV2Api aiApi;
  late final HostV2Api hostApi;
  late final HostNetworkV2Api hostNetworkApi;
  late final CronjobV2Api cronjobApi;
  late final DatabaseV2Api databaseApi;
  late final WebsiteV2Api websiteApi;
  late final FileV2Api fileApi;
  late final ContainerV2Api containerApi;
  late final AppV2Api appApi;
  late final BackupAccountV2Api backupApi;
  late final ToolboxV2Api toolboxApi;

  if (skipReason == null) {
    apiClient = TestApiClient(
      baseUrl: TestConfig.baseUrl,
      apiKey: TestConfig.apiKey,
    );
    settingApi = SettingV2Api(apiClient.client);
    aiApi = AIV2Api(apiClient.client);
    hostApi = HostV2Api(apiClient.client);
    hostNetworkApi = HostNetworkV2Api(apiClient.client);
    cronjobApi = CronjobV2Api(apiClient.client);
    databaseApi = DatabaseV2Api(apiClient.client);
    websiteApi = WebsiteV2Api(apiClient.client);
    fileApi = FileV2Api(apiClient.client);
    containerApi = ContainerV2Api(apiClient.client);
    appApi = AppV2Api(apiClient.client);
    backupApi = BackupAccountV2Api(apiClient.client);
    toolboxApi = ToolboxV2Api(apiClient.client);
  }

  tearDownAll(() async {
    if (skipReason == null) apiClient.dispose();
    await teardownTestEnvironment();
  });

  group('1Panel v2.6.1 严格只读真机联调', () {
    test('面板版本与基础信息', skip: skipReason, () async {
      final res = await settingApi.getSystemSettings();
      expect(res.statusCode, 200);
      final info = res.data;
      expect(info, isNotNull);
      _log('panel.systemVersion=${info?.systemVersion ?? "null"}');
      expect(info!.systemVersion ?? '', contains('2.6.1'));
    });

    test('AI 模块只读与 v2.6.1 DTO 反序列化', skip: skipReason, () async {
      final rawAccounts = await apiClient.client.post<dynamic>(
        ApiConstants.buildApiPath('/ai/accounts/search'),
        data: const AgentAccountSearch(page: 1, pageSize: 20).toJson(),
      );
      final rawPage = ApiResponseParser.asMap(rawAccounts.data);
      final rawItems = rawPage['items'];
      if (rawItems is List && rawItems.isNotEmpty) {
        final first = rawItems.first;
        _log('ai.accounts.rawFirstKeys=[${_keysOf(first)}]');
        if (first is Map) {
          _log(
            'ai.accounts.rawFirstStatus=${first['status']} '
            'statusType=${first['status']?.runtimeType} '
            'verified=${first['verified']}',
          );
        }
      } else {
        _log('ai.accounts.count=0 rawPageKeys=[${_keysOf(rawPage)}]');
      }

      final accounts = await aiApi.pageAgentAccounts(
        const AgentAccountSearch(page: 1, pageSize: 20),
      );
      expect(accounts.statusCode, 200);
      _log(
        'ai.accounts.parsed=${accounts.data?.items.length ?? 0} '
        'statuses=${accounts.data?.items.map((e) => e.status).toList()}',
      );

      final providers = await aiApi.getAgentProviders();
      expect(providers.statusCode, 200);
      _log(
        'ai.providers.count=${providers.data?.length ?? 0} '
        'hasAccountTypes=${providers.data?.any((p) => p.accountTypes.isNotEmpty) ?? false}',
      );

      final counts = await aiApi.getAccountCounts();
      expect(counts.statusCode, 200);
      _log('ai.accountCounts.keys=[${_keysOf(counts.data)}]');

      try {
        final ollama = await aiApi.searchOllamaModels(
          const SearchWithPage(page: 1, pageSize: 20),
        );
        _log('ai.ollama.status=${ollama.statusCode} count=${ollama.data?.items.length ?? 0}');
      } on DioException catch (e) {
        _log('ai.ollama.dioStatus=${e.response?.statusCode} type=${e.type}');
      }

      try {
        final gpus = await aiApi.loadGpuInfo();
        _log('ai.gpu.status=${gpus.statusCode} count=${gpus.data?.length ?? 0}');
      } on DioException catch (e) {
        _log('ai.gpu.dioStatus=${e.response?.statusCode} type=${e.type}');
      }

      final agents = await aiApi.pageAgents(
        const SearchWithPage(page: 1, pageSize: 20),
      );
      expect(agents.statusCode, 200);
      _log('ai.agents.count=${agents.data?.items.length ?? 0}');

      final mcps = await aiApi.searchMcpServers(
        const McpServerSearch(page: 1, pageSize: 20),
      );
      expect(mcps.statusCode, 200);
      _log('ai.mcp.count=${mcps.data?.items?.length ?? 0}');
    });

    test('主机与主机网络只读与 v2.6.1 DTO 反序列化', skip: skipReason, () async {
      final rawNet = await apiClient.client.get<dynamic>(
        ApiConstants.buildApiPath('/hosts/network'),
      );
      final rawData = ApiResponseParser.asMap(rawNet.data);
      _log('hosts.network.rawKeys=[${_keysOf(rawData)}]');
      final rawIfaces = rawData['interfaces'];
      if (rawIfaces is List && rawIfaces.isNotEmpty) {
        _log('hosts.network.rawIfaceKeys=[${_keysOf(rawIfaces.first)}]');
        final addrs = (rawIfaces.first as Map)['addresses'];
        if (addrs is List && addrs.isNotEmpty) {
          _log('hosts.network.rawAddrKeys=[${_keysOf(addrs.first)}]');
        }
      }
      final rawRoutes = rawData['routes'];
      if (rawRoutes is List && rawRoutes.isNotEmpty) {
        _log('hosts.network.rawRouteKeys=[${_keysOf(rawRoutes.first)}]');
      }
      final rawPersistence = rawData['persistence'];
      if (rawPersistence is Map) {
        _log('hosts.network.rawPersistenceKeys=[${_keysOf(rawPersistence)}]');
      }

      final overview = await hostNetworkApi.getOverview();
      expect(overview.statusCode, 200);
      expect(overview.data, isNotNull);
      _log(
        'hosts.network.parsed ifaces=${overview.data!.interfaces.length} '
        'routes=${overview.data!.routes.length} '
        'persistenceSupported=${overview.data!.persistence.supported} '
        'os=${overview.data!.persistence.os}',
      );

      final users = await hostApi.listHostUsers();
      expect(users.statusCode, 200);
      _log('hosts.users.count=${users.data?.length ?? 0}');

      final rawDeps = await apiClient.client.get<dynamic>(
        ApiConstants.buildApiPath('/hosts/disks/dependencies'),
      );
      _log('hosts.disks.deps.rawKeys=[${_keysOf(ApiResponseParser.asMap(rawDeps.data))}]');
      final deps = await hostApi.getPartitionDependencies();
      expect(deps.statusCode, 200);
      _log('hosts.disks.deps.installed=${deps.data?.installed}');

      final hosts = await hostApi.searchHostAssets(
        const HostSearchRequest(page: 1, pageSize: 20),
      );
      expect(hosts.statusCode, 200);
      _log('hosts.search.count=${hosts.data?.items.length ?? 0}');
    });

    test('计划任务能力与列表只读', skip: skipReason, () async {
      final rawCap = await apiClient.client.get<dynamic>(
        ApiConstants.buildApiPath('/cronjobs/capabilities'),
      );
      _log('cronjobs.capabilities.rawKeys=[${_keysOf(ApiResponseParser.asMap(rawCap.data))}]');

      final cap = await cronjobApi.getCapabilities();
      expect(cap.statusCode, 200);
      _log(
        'cronjobs.capabilities.parsed keys=[${_keysOf(cap.data?.toJson())}] '
        'raw=${cap.data?.toJson()}',
      );

      final list = await cronjobApi.searchCronjobs(
        const CronjobListQuery(page: 1, pageSize: 20),
      );
      expect(list.statusCode, 200);
      final items = list.data?.items ?? const [];
      _log('cronjobs.search.count=${items.length}');
      if (items.isNotEmpty) {
        final firstId = items.first.id;
        final rawInfo = await apiClient.client.post<dynamic>(
          ApiConstants.buildApiPath('/cronjobs/search/info'),
          data: <String, dynamic>{'id': firstId},
        );
        _log('cronjobs.info.rawKeys=[${_keysOf(ApiResponseParser.asMap(rawInfo.data))}]');
        final info = await cronjobApi.loadCronjobInfo(firstId);
        expect(info.statusCode, 200);
        _log('cronjobs.info.compressType=${info.data?.compressType}');
      }
    });

    test('数据库实例与 PG 用户只读', skip: skipReason, () async {
      final mysql = await databaseApi.searchMysqlDatabases(
        const DatabaseSearch(database: 'mysql', page: 1, pageSize: 20),
      );
      expect(mysql.statusCode, 200);
      _log('db.mysql.count=${mysql.data?.items.length ?? 0}');

      final pg = await databaseApi.searchPostgresqlDatabases(
        const DatabaseSearch(database: 'postgresql', page: 1, pageSize: 20),
      );
      expect(pg.statusCode, 200);
      final pgItems = pg.data?.items ?? const [];
      _log('db.pg.count=${pgItems.length}');
      if (pgItems.isNotEmpty) {
        final firstDb = (pgItems.first['database'] ?? pgItems.first['name'])?.toString() ?? '';
        if (firstDb.isNotEmpty) {
          try {
            final users = await databaseApi.searchPostgresqlUsers(firstDb);
            expect(users.statusCode, 200);
            _log(
              'db.pg.users.count=${users.data?.length ?? 0} '
              'firstKeys=[${users.data?.isNotEmpty == true ? _keysOf(users.data!.first) : ""}]',
            );
          } on DioException catch (e) {
            _log('db.pg.users.dioStatus=${e.response?.statusCode}');
          }
        }
      }
    });

    test('网站列表与 DNS 账户/记录只读', skip: skipReason, () async {
      final websites = await websiteApi.listWebsites();
      _log(
        'websites.list.count=${websites.length} '
        'hasSortOrder=${websites.any((w) => w.sortOrder != null)} '
        'favorites=${websites.where((w) => w.favorite == true).length}',
      );

      final dnsAccounts = await websiteApi.searchDnsAccounts(
        <String, dynamic>{'page': 1, 'pageSize': 20},
      );
      _log('websites.dnsAccounts.count=${dnsAccounts.length}');
      if (dnsAccounts.isNotEmpty) {
        final first = dnsAccounts.first;
        final accountId = (first['id'] as num?)?.toInt();
        _log('websites.dnsAccounts.firstKeys=[${_keysOf(first)}]');
        if (accountId != null && accountId > 0) {
          try {
            final zones = await websiteApi.listWebsiteDnsZones(
              DnsZoneSearch(accountId: accountId),
            );
            _log('websites.dnsZones.count=${zones.length}');
            if (zones.isNotEmpty) {
              final z = zones.first;
              final records = await websiteApi.listWebsiteDnsRecords(
                DnsRecordSearch(
                  accountId: accountId,
                  zoneId: z.id,
                  zoneName: z.name,
                ),
              );
              _log(
                'websites.dnsRecords.count=${records.length} '
                'firstType=${records.isNotEmpty ? records.first.type : ""}',
              );
            }
          } on DioException catch (e) {
            _log('websites.dnsRecords.dioStatus=${e.response?.statusCode}');
          }
        }
      }
    });

    test('文件列表、分享列表与 share/resolve 只读探测', skip: skipReason, () async {
      final rawFiles = await apiClient.client.post<dynamic>(
        ApiConstants.buildApiPath('/files/search'),
        data: const FileSearch(path: '/', page: 1, pageSize: 20).toJson(),
      );
      final rawFileData = ApiResponseParser.asMap(rawFiles.data);
      _log('files.search.rawKeys=[${_keysOf(rawFileData)}] itemCount=${(rawFileData['items'] as List?)?.length ?? 0}');

      final files = await fileApi.searchFiles(
        const FileSearch(path: '/', page: 1, pageSize: 20),
      );
      expect(files.statusCode, 200);
      _log('files.search.count=${files.data?.items.length ?? 0}');

      final shares = await fileApi.searchShares(
        <String, dynamic>{'page': 1, 'pageSize': 20},
      );
      expect(shares.statusCode, 200);
      _log('files.shares.count=${shares.data?.length ?? 0}');

      try {
        final resolved = await fileApi.resolveShareTarget(
          '/nonexistent-probe-v261-readonly',
        );
        _log('files.shareResolve.status=${resolved.statusCode} hasTarget=${resolved.data?.isNotEmpty ?? false}');
      } on NetworkException catch (e) {
        _log(
          'files.shareResolve.mappedNetworkException='
          '${e.statusCode ?? "envelope"}:${e.message}',
        );
      } on DioException catch (e) {
        _log(
          'files.shareResolve.expectedDioStatus=${e.response?.statusCode} '
          'bodyKeys=[${_keysOf(e.response?.data)}]',
        );
      }
    });

    test('容器、应用、备份与 Clam 只读', skip: skipReason, () async {
      final rawContainers = await apiClient.client.post<dynamic>(
        ApiConstants.buildApiPath('/containers/list'),
      );
      final rawList = ApiResponseParser.asList(rawContainers.data);
      if (rawList.isNotEmpty) {
        _log('containers.list.rawFirstKeys=[${_keysOf(rawList.first)}]');
      }

      final rawContainerSearch = await apiClient.client.post<dynamic>(
        ApiConstants.buildApiPath('/containers/search'),
        data: <String, dynamic>{
          'page': 1,
          'pageSize': 20,
          'name': '',
          'state': 'all',
          'orderBy': 'createdAt',
          'order': 'null',
        },
      );
      final rawSearchItems =
          ApiResponseParser.asMap(rawContainerSearch.data)['items'];
      if (rawSearchItems is List && rawSearchItems.isNotEmpty) {
        _log('containers.search.rawFirstKeys=[${_keysOf(rawSearchItems.first)}]');
      }

      final containers = await containerApi.listContainers();
      expect(containers.statusCode, 200);
      final items = containers.data ?? const [];
      final hasV2ray = items.any(
        (c) =>
            c.name.toLowerCase().contains('v2ray') ||
            c.image.toLowerCase().contains('v2ray'),
      );
      _log(
        'containers.count=${items.length} '
        'hasV2ray=$hasV2ray '
        'hasCheckStatus=${items.any((c) => c.checkStatus != null)} '
        'hasSourceImage=${items.any((c) => c.sourceImage != null)}',
      );

      final apps = await appApi.getInstalledApps();
      _log('apps.installed.count=${apps.length}');

      final backups = await backupApi.searchBackupAccounts(
        const BackupAccountSearchRequest(page: 1, pageSize: 20),
      );
      expect(backups.statusCode, 200);
      _log('backups.accounts.count=${backups.data?.items.length ?? 0}');

      try {
        final rawClam = await apiClient.client.post<dynamic>(
          ApiConstants.buildApiPath('/toolbox/clam/base'),
        );
        _log('toolbox.clam.rawKeys=[${_keysOf(ApiResponseParser.asMap(rawClam.data))}]');
        final clam = await toolboxApi.getClamBaseInfo();
        expect(clam.statusCode, 200);
        _log('toolbox.clam.canScan=${clam.data?.canScan}');
      } on DioException catch (e) {
        _log('toolbox.clam.dioStatus=${e.response?.statusCode}');
      }
    });
  });
}
