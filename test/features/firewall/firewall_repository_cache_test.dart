import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/api/v2/firewall_v2.dart';
import 'package:onepanel_client/core/cache/read_query_cache.dart';
import 'package:onepanel_client/core/network/dio_client.dart';
import 'package:onepanel_client/core/network/network_exceptions.dart';
import 'package:onepanel_client/data/models/firewall_models.dart';
import 'package:onepanel_client/data/models/firewall_v2_models.dart';
import 'package:onepanel_client/data/repositories/firewall_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubFirewallV2Api extends FirewallV2Api {
  _StubFirewallV2Api() : super(DioClient(baseUrl: 'http://127.0.0.1'));

  bool settingsNotFound = false;

  int settingsLoads = 0;
  int backupLoads = 0;
  int inventoryLoads = 0;
  int forwardBaseLoads = 0;
  int forwardRuleLoads = 0;
  int dockerPortLoads = 0;
  int dockerEndpointLoads = 0;
  int writes = 0;

  @override
  Future<Response<Map<String, dynamic>>> loadFirewallV2Settings() async {
    settingsLoads++;
    if (settingsNotFound) {
      throw const HttpException('not found', statusCode: 404);
    }
    return _map(<String, dynamic>{
      'system': <String, dynamic>{'selected': 'firewalld'},
    }, '/hosts/firewall/settings');
  }

  @override
  Future<Response<Map<String, dynamic>>> loadFirewallRuleBackups(
    String subsystem,
  ) async {
    backupLoads++;
    return _map(<String, dynamic>{'subsystem': subsystem},
        '/hosts/firewall/rules/backups');
  }

  @override
  Future<Response<Map<String, dynamic>>> searchFirewallRuleInventory(
    FirewallRuleInventoryRequest request,
  ) async {
    inventoryLoads++;
    return _map(<String, dynamic>{'total': 0, 'items': <dynamic>[]},
        '/hosts/firewall/rules/inventory');
  }

  @override
  Future<Response<Map<String, dynamic>>> loadFirewallForwardBase() async {
    forwardBaseLoads++;
    return _map(<String, dynamic>{'isActive': true},
        '/hosts/firewall/forward/base');
  }

  @override
  Future<Response<Map<String, dynamic>>> searchFirewallForwardRules(
    FirewallForwardSearchRequest request,
  ) async {
    forwardRuleLoads++;
    return _map(<String, dynamic>{'total': 0, 'items': <dynamic>[]},
        '/hosts/firewall/forward/search');
  }

  @override
  Future<Response<Map<String, dynamic>>> loadFirewallDockerPorts() async {
    dockerPortLoads++;
    return _map(<String, dynamic>{'ports': <dynamic>[]},
        '/hosts/firewall/docker/ports');
  }

  @override
  Future<Response<List<dynamic>>> loadFirewallDockerEndpoints() async {
    dockerEndpointLoads++;
    return Response<List<dynamic>>(
      data: <dynamic>[
        <String, dynamic>{'name': 'nginx'},
      ],
      statusCode: 200,
      requestOptions: RequestOptions(path: '/hosts/firewall/docker/endpoints'),
    );
  }

  @override
  Future<Response<void>> operateFirewall(FirewallOperation operation) async {
    writes++;
    return _void('/hosts/firewall/operate');
  }

  @override
  Future<Response<void>> updateFirewallIPv6(
    FirewallIPv6Operation request,
  ) async {
    writes++;
    return _void('/hosts/firewall/settings/ipv6');
  }

  @override
  Future<Response<void>> operateFirewallForwardRules(
    FirewallForwardOperateV2Request request,
  ) async {
    writes++;
    return _void('/hosts/firewall/forward/operate');
  }

  @override
  Future<Response<void>> operateFirewallDockerGuard(
    FirewallDockerOperation request,
  ) async {
    writes++;
    return _void('/hosts/firewall/docker/guard');
  }

  Response<Map<String, dynamic>> _map(
    Map<String, dynamic> data,
    String path,
  ) {
    return Response<Map<String, dynamic>>(
      data: data,
      statusCode: 200,
      requestOptions: RequestOptions(path: path),
    );
  }

  Response<void> _void(String path) => Response<void>(
        statusCode: 200,
        requestOptions: RequestOptions(path: path),
      );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DateTime now;
  late ReadQueryCache cache;
  late _StubFirewallV2Api api;
  late FirewallRepository repository;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    now = DateTime(2026, 1, 1);
    cache = ReadQueryCache(clock: () => now, maxEntries: 16);
    api = _StubFirewallV2Api();
    repository = FirewallRepository(api: api, cache: cache);
  });

  Future<void> readAll() async {
    await repository.loadSettings();
    await repository.loadRuleBackups('system');
    await repository.searchRuleInventory();
    await repository.loadForwardBase();
    await repository.searchForwardRules();
    await repository.loadDockerPorts();
    await repository.loadDockerEndpoints();
  }

  void expectLoads(int times) {
    expect(api.settingsLoads, times);
    expect(api.backupLoads, times);
    expect(api.inventoryLoads, times);
    expect(api.forwardBaseLoads, times);
    expect(api.forwardRuleLoads, times);
    expect(api.dockerPortLoads, times);
    expect(api.dockerEndpointLoads, times);
  }

  test('只读方法命中缓存后不重复请求', () async {
    await readAll();
    await readAll();

    expectLoads(1);
  });

  test('元数据与列表查询使用各自的缓存时长', () async {
    await readAll();
    expectLoads(1);

    now = now.add(ReadQueryTtl.list);
    await repository.loadSettings();
    await repository.loadDockerEndpoints();
    expect(api.settingsLoads, 1);
    expect(api.dockerEndpointLoads, 1);

    await repository.loadRuleBackups('system');
    await repository.searchRuleInventory();
    await repository.loadForwardBase();
    await repository.searchForwardRules();
    await repository.loadDockerPorts();
    expect(api.backupLoads, 2);
    expect(api.inventoryLoads, 2);
    expect(api.forwardBaseLoads, 2);
    expect(api.forwardRuleLoads, 2);
    expect(api.dockerPortLoads, 2);

    now = now.add(ReadQueryTtl.metadata);
    await repository.loadSettings();
    await repository.loadDockerEndpoints();
    expect(api.settingsLoads, 2);
    expect(api.dockerEndpointLoads, 2);
  });

  test('设置端点不存在时报告端点异常且不缓存失败结果', () async {
    api.settingsNotFound = true;

    await expectLater(
      repository.loadSettings(),
      throwsA(isA<EndpointNotFoundException>()),
    );
    await expectLater(
      repository.loadSettings(),
      throwsA(isA<EndpointNotFoundException>()),
    );
    // 失败结果不写入缓存，因此每次都会重新请求。
    expect(api.settingsLoads, 2);
  });

  test('设置响应缺少 system 时抛出格式异常', () async {
    final repository = FirewallRepository(
      api: _InvalidSettingsApi(),
      cache: ReadQueryCache(clock: () => now),
    );

    await expectLater(repository.loadSettings(), throwsFormatException);
  });

  test('写操作成功后按前缀失效只读缓存', () async {
    await readAll();
    await readAll();
    expectLoads(1);

    await repository.operateFirewall(
      api,
      const FirewallOperation(operation: 'restart'),
    );
    await readAll();
    expectLoads(2);

    await repository.updateIPv6(
      api,
      const FirewallIPv6Operation(status: 'Enable'),
    );
    await repository.loadSettings();
    expect(api.settingsLoads, 3);

    await repository.operateFirewallForwardRules(
      api,
      const FirewallForwardOperateV2Request(
        rules: <Map<String, dynamic>>[],
      ),
    );
    await repository.searchForwardRules();
    expect(api.forwardRuleLoads, 3);

    await repository.operateDockerGuard(
      api,
      const FirewallDockerOperation(operation: 'reload'),
    );
    await repository.loadDockerPorts();
    await repository.loadDockerEndpoints();
    expect(api.dockerPortLoads, 3);
    expect(api.dockerEndpointLoads, 3);

    expect(api.writes, 4);
  });
}

class _InvalidSettingsApi extends _StubFirewallV2Api {
  @override
  Future<Response<Map<String, dynamic>>> loadFirewallV2Settings() async {
    return _map(<String, dynamic>{'ipv6Enabled': true}, '/hosts/firewall/settings');
  }
}
