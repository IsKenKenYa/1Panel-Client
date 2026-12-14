import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/api/v2/alert_v2.dart';
import 'package:onepanel_client/core/cache/read_query_cache.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/network/dio_client.dart';
import 'package:onepanel_client/data/models/alert_models.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/repositories/alert_repository.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SandboxPathProvider extends PathProviderPlatform {
  _SandboxPathProvider(this.root);

  final String root;

  @override
  Future<String?> getApplicationSupportPath() async => root;
}

Response<T> _ok<T>(T data, String path) => Response<T>(
      data: data,
      statusCode: 200,
      requestOptions: RequestOptions(path: path),
    );

class _StubAlertV2Api extends AlertV2Api {
  _StubAlertV2Api() : super(DioClient(baseUrl: 'http://127.0.0.1'));

  int alertLoads = 0;
  int diskLoads = 0;
  int clamLoads = 0;
  int cronJobLoads = 0;
  int logLoads = 0;
  int configLoads = 0;
  int configSearchLoads = 0;

  @override
  Future<Response<PageResult<AlertInfo>>> searchAlerts(
    AlertSearch request,
  ) async {
    alertLoads++;
    return _ok(
      const PageResult<AlertInfo>(items: <AlertInfo>[], total: 0),
      '/alert/search',
    );
  }

  @override
  Future<Response<List<AlertDisk>>> listAlertDisks() async {
    diskLoads++;
    return _ok(const <AlertDisk>[], '/alert/disks/list');
  }

  @override
  Future<Response<List<AlertClam>>> listAlertClams() async {
    clamLoads++;
    return _ok(const <AlertClam>[], '/alert/clams/list');
  }

  @override
  Future<Response<List<AlertCronJob>>> listAlertCronJobs(
    AlertCronJobReq request,
  ) async {
    cronJobLoads++;
    return _ok(const <AlertCronJob>[], '/alert/cronjob/list');
  }

  @override
  Future<Response<PageResult<AlertLog>>> searchAlertLogs(
    AlertLogSearch request,
  ) async {
    logLoads++;
    return _ok(
      const PageResult<AlertLog>(items: <AlertLog>[], total: 0),
      '/alert/logs/search',
    );
  }

  @override
  Future<Response<List<AlertConfigInfo>>> listAlertConfigs(
    AlertConfigFilterReq request,
  ) async {
    configLoads++;
    return _ok(const <AlertConfigInfo>[], '/alert/config/info');
  }

  @override
  Future<Response<PageResult<AlertConfigInfo>>> searchAlertConfigs(
    AlertConfigPageReq request,
  ) async {
    configSearchLoads++;
    return _ok(
      const PageResult<AlertConfigInfo>(
        items: <AlertConfigInfo>[],
        total: 0,
      ),
      '/alert/config/search',
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DateTime now;
  late Directory sandbox;
  late PathProviderPlatform originalPathProvider;
  late ReadQueryCache cache;
  late _StubAlertV2Api api;
  late AlertRepository repository;
  var namespaceSequence = 0;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    sandbox = Directory('.dart_tool/alert_repository_cache_test');
    sandbox.createSync(recursive: true);
    originalPathProvider = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _SandboxPathProvider(sandbox.path);
    ApiConfigManager.useStorageNamespace('alert_cache_${namespaceSequence++}');
    now = DateTime(2026, 1, 1);
    cache = ReadQueryCache(clock: () => now, maxEntries: 16);
    api = _StubAlertV2Api();
    repository = AlertRepository(api: api, cache: cache);
  });

  tearDown(() {
    PathProviderPlatform.instance = originalPathProvider;
    ApiConfigManager.useStorageNamespace('');
    if (sandbox.existsSync()) {
      sandbox.deleteSync(recursive: true);
    }
  });

  test('forceRefresh 绕过未过期的缓存', () async {
    await repository.searchAlerts();
    await repository.searchAlerts(forceRefresh: true);
    expect(api.alertLoads, 2);

    await repository.listDisks();
    await repository.listDisks(forceRefresh: true);
    expect(api.diskLoads, 2);

    await repository.listClams();
    await repository.listClams(forceRefresh: true);
    expect(api.clamLoads, 2);

    await repository.listCronJobs();
    await repository.listCronJobs(forceRefresh: true);
    expect(api.cronJobLoads, 2);

    await repository.searchLogs();
    await repository.searchLogs(forceRefresh: true);
    expect(api.logLoads, 2);

    await repository.listConfigs();
    await repository.listConfigs(forceRefresh: true);
    expect(api.configLoads, 2);

    await repository.searchConfigs();
    await repository.searchConfigs(forceRefresh: true);
    expect(api.configSearchLoads, 2);
  });
}
