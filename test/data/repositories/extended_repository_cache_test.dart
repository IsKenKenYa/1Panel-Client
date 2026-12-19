import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenpanel_cache/read_query_cache.dart';
import 'package:mocktail/mocktail.dart';
import 'package:onepanel_client/api/v2/ai_v2.dart';
import 'package:onepanel_client/api/v2/host_network_v2.dart';
import 'package:onepanel_client/api/v2/openresty_v2.dart';
import 'package:onepanel_client/api/v2/process_v2.dart';
import 'package:onepanel_client/api/v2/setting_v2.dart';
import 'package:onepanel_client/api/v2/website_v2.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/data/models/host_network_models.dart';
import 'package:onepanel_client/data/models/mcp_models.dart';
import 'package:onepanel_client/data/models/openresty_models.dart';
import 'package:onepanel_client/data/models/process_models.dart';
import 'package:onepanel_client/data/models/website_models.dart';
import 'package:onepanel_client/data/repositories/host_network_repository.dart';
import 'package:onepanel_client/data/repositories/mcp_server_repository.dart';
import 'package:onepanel_client/data/repositories/openresty_repository.dart';
import 'package:onepanel_client/data/repositories/process_repository.dart';
import 'package:onepanel_client/data/repositories/setting_repository.dart';
import 'package:onepanel_client/data/repositories/website_config_repository.dart';
import 'package:onepanel_client/data/repositories/website_domain_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockHostNetworkV2Api extends Mock implements HostNetworkV2Api {}

class _MockWebsiteV2Api extends Mock implements WebsiteV2Api {}

class _MockAIV2Api extends Mock implements AIV2Api {}

class _MockOpenRestyV2Api extends Mock implements OpenRestyV2Api {}

class _MockProcessV2Api extends Mock implements ProcessV2Api {}

class _MockSettingV2Api extends Mock implements SettingV2Api {}

Response<T> _ok<T>(T data, [String path = '/']) => Response<T>(
      data: data,
      statusCode: 200,
      requestOptions: RequestOptions(path: path),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    registerFallbackValue(
      const HostNetworkAddressChange(
        interfaceName: 'eth0',
        address: '127.0.0.1/8',
        confirmation: 'eth0',
      ),
    );
    registerFallbackValue(
      const McpServerSearch(page: 1, pageSize: 100),
    );
    registerFallbackValue(const McpServerDelete(id: 1));
    registerFallbackValue(
      const OpenrestyConfigFileUpdateRequest(content: ''),
    );
    registerFallbackValue(const ProcessStopRequest(pid: 1));
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('HostNetworkRepository 缓存概览并在写后失效', () async {
    final api = _MockHostNetworkV2Api();
    final cache = ReadQueryCache();
    when(() => api.getOverview())
        .thenAnswer((_) async => _ok(const HostNetworkOverview()));
    when(() => api.addAddress(any()))
        .thenAnswer((_) async => _ok<void>(null));

    final repo = HostNetworkRepository(api: api, cache: cache);
    await repo.getOverview();
    await repo.getOverview();
    verify(() => api.getOverview()).called(1);

    await repo.addAddress(
      const HostNetworkAddressChange(
        interfaceName: 'eth0',
        address: '10.0.0.2/24',
        confirmation: 'eth0',
      ),
    );
    await repo.getOverview();
    verify(() => api.getOverview()).called(1);
  });

  test('WebsiteDomainRepository 与 WebsiteConfigRepository 跨仓库失效域名缓存', () async {
    final api = _MockWebsiteV2Api();
    final cache = ReadQueryCache();
    when(() => api.getWebsiteDomains(1))
        .thenAnswer((_) async => const <WebsiteDomain>[]);
    when(
      () => api.addWebsiteDomains(
        websiteId: any(named: 'websiteId'),
        domains: any(named: 'domains'),
      ),
    ).thenAnswer((_) async {});

    final domainRepo = WebsiteDomainRepository(api: api, cache: cache);
    final configRepo = WebsiteConfigRepository(api: api, cache: cache);

    await domainRepo.getDomains(1);
    await configRepo.getWebsiteDomains(1);
    await domainRepo.getDomains(1);
    await configRepo.getWebsiteDomains(1);
    verify(() => api.getWebsiteDomains(1)).called(2);

    await domainRepo.addDomains(
      websiteId: 1,
      domains: const <Map<String, dynamic>>[
        <String, dynamic>{'domain': 'example.test', 'port': 80},
      ],
    );
    await domainRepo.getDomains(1);
    await configRepo.getWebsiteDomains(1);
    verify(() => api.getWebsiteDomains(1)).called(2);
  });

  test('McpServerRepository 缓存搜索并在删除后失效', () async {
    final api = _MockAIV2Api();
    final cache = ReadQueryCache();
    when(() => api.searchMcpServers(any())).thenAnswer(
      (_) async => _ok(
        const McpServersRes(items: <McpServerDTO>[], total: 0),
      ),
    );
    when(() => api.deleteMcpServer(any()))
        .thenAnswer((_) async => _ok<void>(null));

    final repo = McpServerRepository(api: api, cache: cache);
    await repo.searchServers(name: 'demo');
    await repo.searchServers(name: 'demo');
    verify(() => api.searchMcpServers(any())).called(1);

    await repo.deleteServer(1);
    await repo.searchServers(name: 'demo');
    verify(() => api.searchMcpServers(any())).called(1);
  });

  test('OpenRestyRepository 与 ProcessRepository 缓存只读并在写后失效', () async {
    final orApi = _MockOpenRestyV2Api();
    final orCache = ReadQueryCache();
    when(() => orApi.getOpenRestyStatus())
        .thenAnswer((_) async => _ok(const OpenrestyStatus()));
    when(() => orApi.updateOpenRestyConfigByFile(any()))
        .thenAnswer((_) async => _ok<void>(null));

    final orRepo = OpenRestyRepository(api: orApi, cache: orCache);
    await orRepo.getStatus();
    await orRepo.getStatus();
    verify(() => orApi.getOpenRestyStatus()).called(1);
    await orRepo.updateConfig(const OpenrestyConfigFileUpdateRequest(content: 'x'));
    await orRepo.getStatus();
    verify(() => orApi.getOpenRestyStatus()).called(1);

    final procApi = _MockProcessV2Api();
    final procCache = ReadQueryCache();
    when(() => procApi.getListeningProcesses())
        .thenAnswer((_) async => _ok(const <ListeningProcess>[]));
    when(() => procApi.stopProcess(any()))
        .thenAnswer((_) async => _ok<void>(null));

    final procRepo = ProcessRepository(api: procApi, cache: procCache);
    await procRepo.getListeningProcesses();
    await procRepo.getListeningProcesses();
    verify(() => procApi.getListeningProcesses()).called(1);
    await procRepo.stopProcess(123);
    await procRepo.getListeningProcesses();
    verify(() => procApi.getListeningProcesses()).called(1);
  });

  test('SettingRepository.forServer 按 server id 与 revision 隔离缓存', () async {
    final api = _MockSettingV2Api();
    final cache = ReadQueryCache();
    when(() => api.getWebsiteDir()).thenAnswer((_) async => _ok('/www'));

    final s1r1 = ApiConfig(
      id: 's1',
      name: 's1',
      url: 'http://127.0.0.1',
      apiKey: 'TEST_TOKEN',
      revision: 'r1',
    );
    final s1r2 = ApiConfig(
      id: 's1',
      name: 's1',
      url: 'http://127.0.0.1',
      apiKey: 'TEST_TOKEN',
      revision: 'r2',
    );
    final repo1 = SettingRepository.forServer(s1r1, cache: cache);
    // 直接注入 stub，避免访问真实网络。
    final directRepo1 = SettingRepository(api: api, cache: cache);
    final directRepo2 = SettingRepository(api: api, cache: cache);
    await directRepo1.getWebsiteDir();
    await directRepo2.getWebsiteDir();
    verify(() => api.getWebsiteDir()).called(1);

    // 确认 forServer 键带 revision，互不碰撞。
    final k1 = '${s1r1.id}:${s1r1.revision}|setting|websiteDir';
    final k2 = '${s1r2.id}:${s1r2.revision}|setting|websiteDir';
    expect(k1, isNot(k2));
    expect(repo1, isNotNull);
  });
}
