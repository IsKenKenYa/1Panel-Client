import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/api/v2/app_v2.dart';
import 'package:onepanel_client/core/cache/read_query_cache.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/network/dio_client.dart';
import 'package:onepanel_client/data/models/app_models.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/repositories/app_repository.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SandboxPathProvider extends PathProviderPlatform {
  _SandboxPathProvider(this.root);

  final String root;

  @override
  Future<String?> getApplicationSupportPath() async => root;
}

class _StubAppV2Api extends AppV2Api {
  _StubAppV2Api() : super(DioClient(baseUrl: 'http://127.0.0.1'));

  int searchLoads = 0;
  int installedLoads = 0;
  int installedSearchLoads = 0;
  int tagLoads = 0;
  int detailLoads = 0;
  int installInfoLoads = 0;
  int iconLoads = 0;
  int writes = 0;

  @override
  Future<AppSearchResponse> searchApps(AppSearchRequest request) async {
    searchLoads++;
    return AppSearchResponse(
      items: <AppItem>[AppItem(id: searchLoads, key: 'app-$searchLoads')],
      total: 1,
    );
  }

  @override
  Future<List<AppInstallInfo>> getInstalledApps() async {
    installedLoads++;
    return <AppInstallInfo>[
      AppInstallInfo(id: installedLoads, name: 'installed-$installedLoads'),
    ];
  }

  @override
  Future<PageResult<AppInstallInfo>> searchInstalledApps(
    AppInstalledSearchRequest request,
  ) async {
    installedSearchLoads++;
    return PageResult<AppInstallInfo>(
      items: <AppInstallInfo>[
        AppInstallInfo(
          id: installedSearchLoads,
          name: 'searched-$installedSearchLoads',
        ),
      ],
      total: 1,
    );
  }

  @override
  Future<Response<List<dynamic>>> getAppTags() async {
    tagLoads++;
    return Response<List<dynamic>>(
      data: <dynamic>[
        <String, dynamic>{'id': tagLoads, 'key': 'tag-$tagLoads', 'name': '标签'},
      ],
      statusCode: 200,
      requestOptions: RequestOptions(path: '/apps/tags'),
    );
  }

  @override
  Future<AppItem> getAppDetail(
    String appId,
    String version,
    String type,
  ) async {
    detailLoads++;
    return AppItem(id: detailLoads, key: 'detail-$detailLoads');
  }

  @override
  Future<AppInstallInfo> getAppInstallInfo(String appInstallId) async {
    installInfoLoads++;
    return AppInstallInfo(id: installInfoLoads, name: 'info-$appInstallId');
  }

  @override
  Future<Response<List<int>>> getAppIcon(String appKey) async {
    iconLoads++;
    return Response<List<int>>(
      data: <int>[iconLoads],
      statusCode: 200,
      requestOptions: RequestOptions(path: '/apps/icon/$appKey'),
    );
  }

  @override
  Future<void> uninstallApp(String appInstallId) async {
    writes++;
  }

  @override
  Future<void> operateApp(AppInstalledOperateRequest request) async {
    writes++;
  }

  @override
  Future<void> syncAppStatus() async {
    writes++;
  }

  @override
  Future<void> updateAppParams(
    AppInstalledParamsUpdateRequest request,
  ) async {
    writes++;
  }
}

Future<void> _saveAndSelectServer(String id) async {
  await ApiConfigManager.saveConfig(
    ApiConfig(
      id: id,
      name: id,
      url: 'http://127.0.0.1',
      apiKey: 'api-key-$id',
    ),
  );
  await ApiConfigManager.setCurrentConfig(id);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DateTime now;
  late Directory sandbox;
  late PathProviderPlatform originalPathProvider;
  late ReadQueryCache cache;
  late _StubAppV2Api api;
  late AppRepository repository;
  var namespaceSequence = 0;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    sandbox = Directory('.dart_tool/app_repository_cache_test');
    sandbox.createSync(recursive: true);
    originalPathProvider = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _SandboxPathProvider(sandbox.path);
    ApiConfigManager.useStorageNamespace('app_cache_${namespaceSequence++}');
    now = DateTime(2026, 1, 1);
    cache = ReadQueryCache(clock: () => now, maxEntries: 16);
    api = _StubAppV2Api();
    repository = AppRepository(api: api, cache: cache);
  });

  tearDown(() {
    PathProviderPlatform.instance = originalPathProvider;
    ApiConfigManager.useStorageNamespace('');
    if (sandbox.existsSync()) {
      sandbox.deleteSync(recursive: true);
    }
  });

  test('命中缓存后不重复请求', () async {
    final request = AppSearchRequest(page: 1, pageSize: 20, name: 'mysql');
    await repository.searchApps(request);
    await repository.searchApps(request);
    expect(api.searchLoads, 1);

    await repository.getInstalledApps();
    await repository.getInstalledApps();
    expect(api.installedLoads, 1);

    final installedRequest =
        AppInstalledSearchRequest(page: 1, pageSize: 20);
    await repository.searchInstalledApps(installedRequest);
    await repository.searchInstalledApps(installedRequest);
    expect(api.installedSearchLoads, 1);

    await repository.getAppTags();
    await repository.getAppTags();
    expect(api.tagLoads, 1);

    await repository.getAppDetail('1', '2.0', 'app');
    await repository.getAppDetail('1', '2.0', 'app');
    expect(api.detailLoads, 1);

    await repository.getAppInstallInfo('7');
    await repository.getAppInstallInfo('7');
    expect(api.installInfoLoads, 1);
  });

  test('forceRefresh 绕过未过期的缓存', () async {
    final request = AppSearchRequest(page: 1, pageSize: 20, name: 'mysql');
    await repository.searchApps(request);
    await repository.searchApps(request, forceRefresh: true);
    expect(api.searchLoads, 2);

    await repository.getInstalledApps();
    await repository.getInstalledApps(forceRefresh: true);
    expect(api.installedLoads, 2);

    await repository.getAppDetail('1', '2.0', 'app');
    await repository.getAppDetail('1', '2.0', 'app', forceRefresh: true);
    expect(api.detailLoads, 2);
  });

  test('不同参数的查询使用不同缓存键', () async {
    await repository.searchApps(
      AppSearchRequest(page: 1, pageSize: 20, name: 'mysql'),
    );
    await repository.searchApps(
      AppSearchRequest(page: 1, pageSize: 20, name: 'redis'),
    );
    expect(api.searchLoads, 2);

    await repository.getAppDetail('1', '2.0', 'app');
    await repository.getAppDetail('1', '3.0', 'app');
    expect(api.detailLoads, 2);
  });

  test('TTL 过期后重新请求', () async {
    await repository.searchApps(AppSearchRequest(page: 1, pageSize: 20));
    expect(api.searchLoads, 1);
    now = now.add(ReadQueryTtl.list);
    await repository.searchApps(AppSearchRequest(page: 1, pageSize: 20));
    expect(api.searchLoads, 2);

    await repository.getAppTags();
    expect(api.tagLoads, 1);
    now = now.add(ReadQueryTtl.metadata);
    await repository.getAppTags();
    expect(api.tagLoads, 2);

    await repository.getAppDetail('1', '2.0', 'app');
    expect(api.detailLoads, 1);
    now = now.add(ReadQueryTtl.metadata);
    await repository.getAppDetail('1', '2.0', 'app');
    expect(api.detailLoads, 2);
  });

  test('写操作成功后按前缀失效应用缓存', () async {
    await repository.searchApps(AppSearchRequest(page: 1, pageSize: 20));
    await repository.getInstalledApps();
    await repository.getAppDetail('1', '2.0', 'app');
    await repository.getAppInstallInfo('7');
    expect(api.searchLoads, 1);
    expect(api.installedLoads, 1);
    expect(api.detailLoads, 1);
    expect(api.installInfoLoads, 1);

    await repository.uninstallApp('7');
    expect(api.writes, 1);

    await repository.searchApps(AppSearchRequest(page: 1, pageSize: 20));
    await repository.getInstalledApps();
    await repository.getAppDetail('1', '2.0', 'app');
    await repository.getAppInstallInfo('7');
    expect(api.searchLoads, 2);
    expect(api.installedLoads, 2);
    expect(api.detailLoads, 2);
    expect(api.installInfoLoads, 2);

    await repository.operateApp(
      AppInstalledOperateRequest(installId: 7, operate: 'restart'),
    );
    await repository.getInstalledApps();
    expect(api.installedLoads, 3);

    await repository.syncAppStatus();
    await repository.getAppDetail('1', '2.0', 'app');
    expect(api.detailLoads, 3);

    await repository.updateAppParams(
      AppInstalledParamsUpdateRequest(
        installId: 7,
        params: <String, dynamic>{},
      ),
    );
    await repository.getAppInstallInfo('7');
    expect(api.installInfoLoads, 3);
  });

  test('图标字节读取不经过缓存', () async {
    await repository.getAppIcon('mysql');
    await repository.getAppIcon('mysql');
    expect(api.iconLoads, 2);
  });

  test('不同服务器的缓存键不共享', () async {
    await _saveAndSelectServer('server-a');
    await repository.getInstalledApps();
    await repository.getInstalledApps();
    expect(api.installedLoads, 1);

    await _saveAndSelectServer('server-b');
    await repository.getInstalledApps();
    expect(api.installedLoads, 2);

    await ApiConfigManager.setCurrentConfig('server-a');
    await repository.getInstalledApps();
    expect(api.installedLoads, 2);
  });
}
