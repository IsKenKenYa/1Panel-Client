import 'package:flutter_test/flutter_test.dart';

import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/runtime_models.dart';
import 'package:onepanel_client/data/models/website_group_models.dart';
import 'package:onepanel_client/data/models/website_models.dart';
import 'package:onepanel_client/data/repositories/website_repository.dart';
import 'package:onepanel_client/features/websites/providers/website_detail_provider.dart';
import 'package:onepanel_client/features/websites/providers/website_lifecycle_provider.dart';
import 'package:onepanel_client/features/websites/providers/websites_provider.dart';

class FakeWebsiteRepository extends WebsiteRepository {
  PageResult<WebsiteInfo> searchResult;
  List<WebsiteGroup> groupResult;
  List<RuntimeInfo> runtimeResult;
  List<WebsiteInfo> parentResult;
  WebsiteInfo? detailResult;

  FakeWebsiteRepository({
    this.searchResult = const PageResult<WebsiteInfo>(items: [], total: 0),
    this.groupResult = const [],
    this.runtimeResult = const [],
    this.parentResult = const [],
    this.detailResult,
  });

  String? lastSearchName;
  String? lastSearchType;
  String? lastSearchOrderBy;
  String? lastSearchOrder;
  int? lastFavoriteId;
  bool? lastFavoriteValue;
  List<int>? lastSortIds;
  int? lastBatchPhpRuntimeId;
  bool? lastBatchPhpCreateIndex;
  int? lastBatchGroupId;
  List<int>? lastBatchIds;
  String? lastBatchAction;
  WebsiteCreate? createdRequest;
  WebsiteUpdate? updatedRequest;
  int? lastDefaultId;

  @override
  Future<PageResult<WebsiteInfo>> searchWebsites({
    String? name,
    String? type,
    int? websiteGroupId,
    int page = 1,
    int pageSize = 100,
    String order = 'descending',
    String orderBy = 'createdAt',
    bool forceRefresh = false,
  }) async {
    lastSearchName = name;
    lastSearchType = type;
    lastSearchOrderBy = orderBy;
    lastSearchOrder = order;
    return searchResult;
  }

  @override
  Future<void> updateWebsiteFavorite({
    required int id,
    required bool favorite,
  }) async {
    lastFavoriteId = id;
    lastFavoriteValue = favorite;
  }

  @override
  Future<void> updateWebsiteSort(List<int> ids) async {
    lastSortIds = ids;
  }

  @override
  Future<List<WebsiteBatchPhpVersionResult>> batchChangePhpVersion({
    required List<int> ids,
    required int runtimeId,
    bool createIndexFile = false,
  }) async {
    lastBatchIds = ids;
    lastBatchPhpRuntimeId = runtimeId;
    lastBatchPhpCreateIndex = createIndexFile;
    return ids
        .map(
          (id) => WebsiteBatchPhpVersionResult(
            id: id,
            domain: 'site-$id.example.test',
            status: 'success',
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<List<WebsiteGroup>> listWebsiteGroups({
    bool forceRefresh = false,
  }) async =>
      groupResult;

  @override
  Future<void> batchOperate({
    required List<int> ids,
    required String operate,
  }) async {
    lastBatchIds = ids;
    lastBatchAction = operate;
  }

  @override
  Future<void> batchSetGroup({
    required List<int> ids,
    required int groupId,
  }) async {
    lastBatchIds = ids;
    lastBatchGroupId = groupId;
  }

  int? lastBatchSslId;
  bool? lastBatchEnable;
  String? lastBatchHttpConfig;

  @override
  Future<void> batchSetHttps({
    required List<int> ids,
    int? sslId,
    bool enable = true,
    String httpConfig = 'HTTPToHTTPS',
  }) async {
    lastBatchIds = ids;
    lastBatchSslId = sslId;
    lastBatchEnable = enable;
    lastBatchHttpConfig = httpConfig;
  }

  @override
  Future<List<RuntimeInfo>> listPhpRuntimes() async => runtimeResult;

  @override
  Future<List<WebsiteInfo>> listParentWebsites() async => parentResult;

  @override
  Future<WebsiteInfo> getWebsiteDetail(
    int id, {
    bool forceRefresh = false,
  }) async {
    return detailResult ??
        const WebsiteInfo(
          id: 1,
          primaryDomain: 'example.com',
          alias: 'example',
          type: 'runtime',
          webSiteGroupId: 1,
          runtimeId: 10,
        );
  }

  @override
  Future<List<Map<String, dynamic>>> preCheckWebsite(
      Map<String, dynamic> request) async {
    return const [];
  }

  @override
  Future<void> createWebsite(WebsiteCreate request) async {
    createdRequest = request;
  }

  @override
  Future<void> updateWebsiteByModel(WebsiteUpdate request) async {
    updatedRequest = request;
  }

  @override
  Future<void> changeDefaultServer({required int id}) async {
    lastDefaultId = id;
  }

  @override
  Future<void> operateWebsite({
    required int websiteId,
    required String action,
  }) async {
    lastBatchIds = [websiteId];
    lastBatchAction = action;
  }
}

void main() {
  test('WebsitesProvider applies search/type/group filters', () async {
    final repository = FakeWebsiteRepository(
      searchResult: const PageResult(
        items: [
          WebsiteInfo(id: 1, primaryDomain: 'a.com', webSiteGroupId: 1),
          WebsiteInfo(id: 2, primaryDomain: 'b.com', webSiteGroupId: 2),
        ],
        total: 2,
      ),
      groupResult: const [
        WebsiteGroup(id: 1, name: 'prod'),
        WebsiteGroup(id: 2, name: 'test'),
      ],
    );
    final provider = WebsitesProvider(repository: repository);

    await provider.loadWebsites(
      query: 'demo',
      type: 'runtime',
      websiteGroupId: 1,
    );

    expect(repository.lastSearchName, 'demo');
    expect(repository.lastSearchType, 'runtime');
    expect(provider.data.websites, hasLength(1));
    expect(provider.data.groupFilterId, 1);
    expect(provider.data.groups, hasLength(2));
  });

  test('WebsitesProvider batchSetGroup delegates to repository', () async {
    final repository = FakeWebsiteRepository();
    final provider = WebsitesProvider(repository: repository);

    final ok = await provider.batchSetGroup(ids: const [1, 2], groupId: 3);

    expect(ok, isTrue);
    expect(repository.lastBatchIds, [1, 2]);
    expect(repository.lastBatchGroupId, 3);
  });

  test('WebsiteLifecycleProvider create submits WebsiteCreate', () async {
    final repository = FakeWebsiteRepository(
      groupResult: const [WebsiteGroup(id: 1, name: 'prod')],
      runtimeResult: const [RuntimeInfo(id: 10, name: 'php-8.2')],
    );
    final provider = WebsiteLifecycleProvider(
      mode: WebsiteLifecycleMode.create,
      repository: repository,
    );

    await provider.load();
    provider.setAlias('main-site');
    provider.setPrimaryDomain('example.com');
    provider.setGroupId(1);
    provider.setRuntimeId(10);
    provider.setSiteDir('/opt/www/example');

    final ok = await provider.submit();

    expect(ok, isTrue);
    expect(repository.createdRequest, isNotNull);
    expect(repository.createdRequest!.alias, 'main-site');
    expect(repository.createdRequest!.domains!.first.domain, 'example.com');
  });

  test('WebsiteLifecycleProvider edit submits WebsiteUpdate', () async {
    final repository = FakeWebsiteRepository(
      groupResult: const [WebsiteGroup(id: 2, name: 'ops')],
      detailResult: const WebsiteInfo(
        id: 9,
        primaryDomain: 'old.com',
        alias: 'old',
        type: 'runtime',
        webSiteGroupId: 2,
        ipv6: true,
        favorite: true,
      ),
    );
    final provider = WebsiteLifecycleProvider(
      mode: WebsiteLifecycleMode.edit,
      websiteId: 9,
      repository: repository,
    );

    await provider.load();
    provider.setPrimaryDomain('new.com');
    provider.setRemark('updated');
    provider.setGroupId(2);

    final ok = await provider.submit();

    expect(ok, isTrue);
    expect(repository.updatedRequest, isNotNull);
    expect(repository.updatedRequest!.primaryDomain, 'new.com');
    expect(repository.updatedRequest!.id, 9);
  });

  test('WebsiteDetailProvider setDefaultServer delegates to repository',
      () async {
    final repository = FakeWebsiteRepository();
    final provider = WebsiteDetailProvider(
      websiteId: 5,
      repository: repository,
    );

    await provider.setDefaultServer();

    expect(repository.lastDefaultId, 5);
  });

  test('WebsitesProvider batchSetHttps forwards certificate and mode', () async {
    final repository = FakeWebsiteRepository();
    final provider = WebsitesProvider(repository: repository);

    final ok = await provider.batchSetHttps(
      ids: const <int>[1, 2],
      sslId: 7,
      enable: true,
      httpConfig: 'HTTPAlso',
    );

    expect(ok, isTrue);
    expect(repository.lastBatchIds, const <int>[1, 2]);
    expect(repository.lastBatchSslId, 7);
    expect(repository.lastBatchEnable, isTrue);
    expect(repository.lastBatchHttpConfig, 'HTTPAlso');
    provider.dispose();
  });
}
