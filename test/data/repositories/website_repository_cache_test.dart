import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/api/v2/website_group_v2.dart';
import 'package:onepanel_client/api/v2/website_v2.dart';
import 'package:onepanel_client/core/cache/read_query_cache.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/network/dio_client.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/website_models.dart';
import 'package:onepanel_client/data/repositories/website_repository.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SandboxPathProvider extends PathProviderPlatform {
  _SandboxPathProvider(this.root);

  final String root;

  @override
  Future<String?> getApplicationSupportPath() async => root;
}

class _StubWebsiteV2Api extends WebsiteV2Api {
  _StubWebsiteV2Api() : super(DioClient(baseUrl: 'http://127.0.0.1'));

  int searchLoads = 0;
  int detailLoads = 0;
  int writes = 0;
  int deletes = 0;

  @override
  Future<PageResult<WebsiteInfo>> getWebsites({
    String? name,
    String? type,
    int? websiteGroupId,
    int page = 1,
    int pageSize = 10,
    String order = 'descending',
    String orderBy = 'createdAt',
  }) async {
    searchLoads++;
    return PageResult<WebsiteInfo>(
      items: <WebsiteInfo>[
        WebsiteInfo(
          id: searchLoads,
          primaryDomain: 'example.com',
          alias: 'example',
          type: 'runtime',
          status: 'running',
        ),
      ],
      total: 1,
    );
  }

  @override
  Future<WebsiteInfo> getWebsiteDetail(int id) async {
    detailLoads++;
    return WebsiteInfo(id: id, alias: 'site-$detailLoads');
  }

  @override
  Future<void> createWebsite(WebsiteCreate request) async {
    writes++;
  }

  @override
  Future<void> updateWebsite(Map<String, dynamic> request) async {
    writes++;
  }

  @override
  Future<void> deleteWebsite(int id) async {
    deletes++;
  }

  @override
  Future<void> operateWebsite({
    required int id,
    required String operate,
  }) async {
    writes++;
  }

  @override
  Future<void> batchSetWebsiteGroup({
    required List<int> ids,
    required int groupId,
  }) async {
    writes++;
  }
}

class _StubWebsiteGroupV2Api extends WebsiteGroupV2Api {
  _StubWebsiteGroupV2Api() : super(DioClient(baseUrl: 'http://127.0.0.1'));

  int loads = 0;

  @override
  Future<Response<Map<String, dynamic>>> searchGroups(
    Map<String, dynamic> data,
  ) async {
    loads++;
    return Response<Map<String, dynamic>>(
      data: <String, dynamic>{
        'data': <Map<String, dynamic>>[
          <String, dynamic>{'id': loads, 'name': '分组$loads', 'type': 'website'},
        ],
      },
      statusCode: 200,
      requestOptions: RequestOptions(path: '/groups/search'),
    );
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
  late _StubWebsiteV2Api websiteApi;
  late _StubWebsiteGroupV2Api groupApi;
  late WebsiteRepository repository;
  var namespaceSequence = 0;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    sandbox = Directory('.dart_tool/website_repository_cache_test');
    sandbox.createSync(recursive: true);
    originalPathProvider = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _SandboxPathProvider(sandbox.path);
    ApiConfigManager.useStorageNamespace('website_cache_${namespaceSequence++}');
    now = DateTime(2026, 1, 1);
    cache = ReadQueryCache(clock: () => now, maxEntries: 16);
    websiteApi = _StubWebsiteV2Api();
    groupApi = _StubWebsiteGroupV2Api();
    repository = WebsiteRepository(
      websiteApi: websiteApi,
      groupApi: groupApi,
      cache: cache,
    );
  });

  tearDown(() {
    PathProviderPlatform.instance = originalPathProvider;
    ApiConfigManager.useStorageNamespace('');
    if (sandbox.existsSync()) {
      sandbox.deleteSync(recursive: true);
    }
  });

  test('命中缓存后不重复请求', () async {
    await repository.searchWebsites();
    await repository.searchWebsites();
    expect(websiteApi.searchLoads, 1);

    await repository.listWebsiteGroups();
    await repository.listWebsiteGroups();
    expect(groupApi.loads, 1);

    await repository.getWebsiteDetail(1);
    await repository.getWebsiteDetail(1);
    expect(websiteApi.detailLoads, 1);
  });

  test('TTL 过期后重新请求', () async {
    await repository.searchWebsites();
    expect(websiteApi.searchLoads, 1);
    now = now.add(ReadQueryTtl.list);
    await repository.searchWebsites();
    expect(websiteApi.searchLoads, 2);

    await repository.getWebsiteDetail(3);
    expect(websiteApi.detailLoads, 1);
    now = now.add(ReadQueryTtl.metadata);
    await repository.getWebsiteDetail(3);
    expect(websiteApi.detailLoads, 2);

    await repository.listWebsiteGroups();
    expect(groupApi.loads, 1);
    now = now.add(ReadQueryTtl.metadata);
    await repository.listWebsiteGroups();
    expect(groupApi.loads, 2);
  });

  test('不同服务器的缓存键不共享', () async {
    await _saveAndSelectServer('server-a');
    await repository.searchWebsites();
    await repository.searchWebsites();
    expect(websiteApi.searchLoads, 1);

    await _saveAndSelectServer('server-b');
    await repository.searchWebsites();
    expect(websiteApi.searchLoads, 2);

    await ApiConfigManager.setCurrentConfig('server-a');
    await repository.searchWebsites();
    expect(websiteApi.searchLoads, 2);

    // 同一服务器重新保存会更换 revision，缓存键随之更换。
    await _saveAndSelectServer('server-a');
    await repository.searchWebsites();
    expect(websiteApi.searchLoads, 3);
  });

  test('写操作成功后按前缀失效网站缓存', () async {
    await repository.searchWebsites();
    await repository.getWebsiteDetail(7);
    await repository.listWebsiteGroups();
    expect(websiteApi.searchLoads, 1);
    expect(websiteApi.detailLoads, 1);
    expect(groupApi.loads, 1);

    await repository.createWebsite(
      const WebsiteCreate(alias: 'example', type: 'runtime', webSiteGroupId: 1),
    );
    await repository.searchWebsites();
    await repository.getWebsiteDetail(7);
    await repository.listWebsiteGroups();
    expect(websiteApi.searchLoads, 2);
    expect(websiteApi.detailLoads, 2);
    expect(groupApi.loads, 2);

    await repository.updateWebsite(<String, dynamic>{'id': 7});
    await repository.getWebsiteDetail(7);
    expect(websiteApi.detailLoads, 3);

    await repository.startWebsite(7);
    await repository.searchWebsites();
    expect(websiteApi.searchLoads, 3);

    await repository.batchDelete(<int>[7, 8]);
    expect(websiteApi.deletes, 2);
    await repository.searchWebsites();
    expect(websiteApi.searchLoads, 4);

    await repository.batchSetGroup(ids: <int>[7], groupId: 2);
    await repository.listWebsiteGroups();
    expect(groupApi.loads, 3);
  });

  test('forceRefresh 穿透缓存并留下新结果', () async {
    final first = await repository.searchWebsites();
    expect(websiteApi.searchLoads, 1);
    final refreshed = await repository.searchWebsites(forceRefresh: true);
    expect(websiteApi.searchLoads, 2);
    expect(identical(first, refreshed), isFalse);
    final cachedAgain = await repository.searchWebsites();
    expect(websiteApi.searchLoads, 2);
    expect(identical(refreshed, cachedAgain), isTrue);

    await repository.getWebsiteDetail(3);
    expect(websiteApi.detailLoads, 1);
    await repository.getWebsiteDetail(3, forceRefresh: true);
    expect(websiteApi.detailLoads, 2);
    await repository.getWebsiteDetail(3);
    expect(websiteApi.detailLoads, 2);

    await repository.listWebsiteGroups();
    expect(groupApi.loads, 1);
    await repository.listWebsiteGroups(forceRefresh: true);
    expect(groupApi.loads, 2);
    await repository.listWebsiteGroups();
    expect(groupApi.loads, 2);
  });
}
