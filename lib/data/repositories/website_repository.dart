import 'package:onepanel_client/api/v2/runtime_v2.dart' as runtime_api;
import 'package:onepanel_client/data/models/paged_query.dart';
import 'package:onepanel_client/api/v2/website_group_v2.dart';
import 'package:onepanel_client/api/v2/website_v2.dart';
import 'package:kenpanel_cache/read_query_cache.dart';
import 'package:onepanel_client/core/cache/read_query_scope.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/runtime_models.dart';
import 'package:onepanel_client/data/models/website_group_models.dart';
import 'package:onepanel_client/data/models/website_models.dart';
import 'package:onepanel_client/data/models/website_template_models.dart';

class WebsiteRepository {
  WebsiteRepository({
    WebsiteV2Api? websiteApi,
    WebsiteGroupV2Api? groupApi,
    runtime_api.RuntimeV2Api? runtimeApi,
    ReadQueryCache? cache,
  })  : _websiteApi = websiteApi,
        _groupApi = groupApi,
        _runtimeApi = runtimeApi,
        _cache = cache ?? ReadQueryCache.instance;

  WebsiteV2Api? _websiteApi;
  WebsiteGroupV2Api? _groupApi;
  runtime_api.RuntimeV2Api? _runtimeApi;
  final ReadQueryCache _cache;

  /// 网站模块共用的 API 客户端，SSL 账户服务也走这里取。
  Future<WebsiteV2Api> ensureWebsiteApi() async {
    _websiteApi ??= await ApiClientManager.instance.getWebsiteApi();
    return _websiteApi!;
  }

  Future<WebsiteGroupV2Api> _ensureGroupApi() async {
    _groupApi ??=
        WebsiteGroupV2Api(await ApiClientManager.instance.getCurrentClient());
    return _groupApi!;
  }

  Future<runtime_api.RuntimeV2Api> _ensureRuntimeApi() async {
    _runtimeApi ??= await ApiClientManager.instance.getRuntimeApi();
    return _runtimeApi!;
  }

  String _key(String serverKey, String resource) =>
      readQueryKey(serverKey, 'websites', resource);

  Future<void> _invalidate() async {
    _cache.invalidatePrefix(_key(await readQueryServerKey(), ''));
  }

  Future<PageResult<WebsiteInfo>> searchWebsites({
    String? name,
    String? type,
    int? websiteGroupId,
    int page = 1,
    int pageSize = PagedQuery.listPageSize,
    String order = 'descending',
    String orderBy = 'createdAt',
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<PageResult<WebsiteInfo>>(
      key: _key(
        serverKey,
        'search|${name ?? ''}|${type ?? ''}|${websiteGroupId ?? ''}'
            '|$page|$pageSize|$orderBy|$order',
      ),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async {
        final api = await ensureWebsiteApi();
        return api.getWebsites(
          name: name,
          type: type,
          websiteGroupId: websiteGroupId,
          page: page,
          pageSize: pageSize,
          order: order,
          orderBy: orderBy,
        );
      },
    );
  }

  Future<List<WebsiteInfo>> listWebsites() async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<WebsiteInfo>>(
      key: _key(serverKey, 'list'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await ensureWebsiteApi();
        return api.listWebsites();
      },
    );
  }

  /// Returns only websites that have a non-null [WebsiteInfo.id],
  /// suitable for use as parent-website selectors. Previously lived in
  /// WebsiteService.
  Future<List<WebsiteInfo>> listParentWebsites() async {
    final result = await listWebsites();
    return result.where((item) => item.id != null).toList(growable: false);
  }

  Future<WebsiteInfo> getWebsiteDetail(
    int id, {
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<WebsiteInfo>(
      key: _key(serverKey, 'detail|$id'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async {
        final api = await ensureWebsiteApi();
        return api.getWebsiteDetail(id);
      },
    );
  }

  Future<void> createWebsite(WebsiteCreate request) async {
    final api = await ensureWebsiteApi();
    await api.createWebsite(request);
    await _invalidate();
  }

  Future<void> updateWebsite(Map<String, dynamic> request) async {
    final api = await ensureWebsiteApi();
    await api.updateWebsite(request);
    await _invalidate();
  }

  /// Convenience wrapper that serializes a [WebsiteUpdate] model before
  /// forwarding to [updateWebsite]. Previously lived in WebsiteService.
  Future<void> updateWebsiteByModel(WebsiteUpdate request) async {
    await updateWebsite(request.toJson());
  }

  Future<void> startWebsite(int id) async {
    final api = await ensureWebsiteApi();
    await api.startWebsite(id);
    await _invalidate();
  }

  Future<void> stopWebsite(int id) async {
    final api = await ensureWebsiteApi();
    await api.stopWebsite(id);
    await _invalidate();
  }

  Future<void> restartWebsite(int id) async {
    final api = await ensureWebsiteApi();
    await api.restartWebsite(id);
    await _invalidate();
  }

  Future<void> operateWebsite({
    required int websiteId,
    required String action,
  }) async {
    final api = await ensureWebsiteApi();
    await api.operateWebsite(id: websiteId, operate: action);
    await _invalidate();
  }

  Future<void> deleteWebsite(int id) async {
    final api = await ensureWebsiteApi();
    await api.deleteWebsite(id);
    await _invalidate();
  }

  /// Deletes multiple websites sequentially. Previously lived in
  /// WebsiteService; the 1Panel V2 API does not expose a batch-delete
  /// endpoint, so the loop is the canonical implementation.
  Future<void> batchDelete(List<int> ids) async {
    final api = await ensureWebsiteApi();
    for (final id in ids) {
      await api.deleteWebsite(id);
    }
    await _invalidate();
  }

  Future<void> batchOperate({
    required List<int> ids,
    required String operate,
  }) async {
    final api = await ensureWebsiteApi();
    await api.batchOperateWebsites(ids: ids, operate: operate);
    await _invalidate();
  }

  Future<void> batchSetGroup({
    required List<int> ids,
    required int groupId,
  }) async {
    final api = await ensureWebsiteApi();
    await api.batchSetWebsiteGroup(ids: ids, groupId: groupId);
    await _invalidate();
  }

  /// 批量设置 HTTPS。
  Future<void> batchSetHttps({
    required List<int> ids,
    int? sslId,
    bool enable = true,
    String httpConfig = 'HTTPToHTTPS',
  }) async {
    final api = await ensureWebsiteApi();
    await api.batchSetHttps(
      WebsiteBatchHttps(
        ids: ids,
        taskID: DateTime.now().millisecondsSinceEpoch.toString(),
        enable: enable,
        websiteSSLId: sslId,
        httpConfig: httpConfig,
      ),
    );
    await _invalidate();
  }


  Future<void> changeDefaultServer({required int id}) async {
    final api = await ensureWebsiteApi();
    await api.changeDefaultServer(id: id);
    await _invalidate();
  }

  Future<Map<String, dynamic>> getDefaultHtml(String type) async {
    final api = await ensureWebsiteApi();
    return api.getDefaultHtml(type);
  }

  Future<void> updateDefaultHtml({
    required String type,
    required String content,
  }) async {
    final api = await ensureWebsiteApi();
    await api.updateDefaultHtml(type: type, content: content);
    await _invalidate();
  }

  Future<List<Map<String, dynamic>>> preCheckWebsite(
    Map<String, dynamic> request,
  ) async {
    final api = await ensureWebsiteApi();
    return api.preCheckWebsite(request);
  }

  Future<List<Map<String, dynamic>>> getWebsiteOptions({
    String type = 'all',
  }) async {
    final api = await ensureWebsiteApi();
    return api.getWebsiteOptions({'type': type});
  }

  Future<List<RuntimeInfo>> listPhpRuntimes() async {
    final api = await _ensureRuntimeApi();
    final response = await api.getRuntimes(
      const RuntimeSearch(
        page: 1,
        pageSize: 100,
        type: 'php',
        status: 'Running',
      ),
    );
    return response.data?.items
            .map(
              (runtime) => RuntimeInfo(
                id: runtime.id,
                name: runtime.name,
                type: runtime.type,
                version: runtime.version,
                status: runtime.status,
              ),
            )
            .toList(growable: false) ??
        const <RuntimeInfo>[];
  }

  Future<List<WebsiteGroup>> listWebsiteGroups({
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<WebsiteGroup>>(
      key: _key(serverKey, 'groups'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async {
        final groupApi = await _ensureGroupApi();
        final response = await groupApi.searchGroups(
          const WebsiteGroupSearch(type: 'website', page: 1, pageSize: 100)
              .toJson(),
        );
        // 1Panel 该接口返回 data 为分组数组（含 host/website 等类型），
        // 部分版本再包一层分页对象；两种形状都要兼容，并按 type 过滤网站分组。
        final dynamic raw = response.data;
        final dynamic data =
            (raw is Map && raw.containsKey('data')) ? raw['data'] : raw;
        final List<dynamic> items;
        if (data is List) {
          items = data;
        } else if (data is Map && data['items'] is List) {
          items = data['items'] as List;
        } else {
          return const <WebsiteGroup>[];
        }
        return items
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .where((item) {
              final type = item['type'];
              return type == null || type == 'website';
            })
            .map(WebsiteGroup.fromJson)
            .toList();
      },
    );
  }

  // 网站模板与模板输出的数据访问。
  Future<PageResult<WebsiteTemplateDto>> searchTemplates({
    String? name,
    String? type,
    int page = 1,
    int pageSize = 20,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<PageResult<WebsiteTemplateDto>>(
      key: _key(
        serverKey,
        'templates|${name ?? ''}|${type ?? ''}|$page|$pageSize',
      ),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await ensureWebsiteApi();
        return api.searchWebsiteTemplates(
          WebsiteTemplateSearch(
            page: page,
            pageSize: pageSize,
            name: name,
            type: type,
          ),
        );
      },
    );
  }

  Future<WebsiteTemplateDto?> getTemplate(int id) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<WebsiteTemplateDto?>(
      key: _key(serverKey, 'template|$id'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await ensureWebsiteApi();
        return (await api.getWebsiteTemplate(WebsiteTemplateIdReq(id: id)))
            .data;
      },
    );
  }

  Future<void> createTemplate(WebsiteTemplateCreate request) async {
    final api = await ensureWebsiteApi();
    await api.createWebsiteTemplate(request);
    await _invalidate();
  }

  Future<void> updateTemplate(WebsiteTemplateUpdate request) async {
    final api = await ensureWebsiteApi();
    await api.updateWebsiteTemplate(request);
    await _invalidate();
  }

  Future<void> deleteTemplate(int id) async {
    final api = await ensureWebsiteApi();
    await api.deleteWebsiteTemplate(WebsiteTemplateIdReq(id: id));
    await _invalidate();
  }

  Future<String> previewTemplate(WebsitePreviewReq request) async {
    final api = await ensureWebsiteApi();
    return (await api.previewWebsiteTemplate(request)).data?.html ?? '';
  }

  Future<PageResult<WebsiteTemplateOutputDto>> searchOutputs({
    int? templateID,
    int page = 1,
    int pageSize = 20,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<PageResult<WebsiteTemplateOutputDto>>(
      key: _key(
        serverKey,
        'templateOutputs|${templateID ?? ''}|$page|$pageSize',
      ),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await ensureWebsiteApi();
        return api.searchWebsiteTemplateOutputs(
          WebsiteTemplateOutputSearch(
            page: page,
            pageSize: pageSize,
            templateID: templateID,
          ),
        );
      },
    );
  }

  Future<WebsiteTemplateOutputDto?> getOutput(int id) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<WebsiteTemplateOutputDto?>(
      key: _key(serverKey, 'templateOutput|$id'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await ensureWebsiteApi();
        return (await api.getWebsiteTemplateOutput(WebsiteTemplateIdReq(id: id)))
            .data;
      },
    );
  }

  Future<void> createOutput(WebsiteTemplateOutputCreate request) async {
    final api = await ensureWebsiteApi();
    await api.createWebsiteTemplateOutput(request);
    await _invalidate();
  }

  Future<void> updateWebsiteFavorite({
    required int id,
    required bool favorite,
  }) async {
    final api = await ensureWebsiteApi();
    await api.updateWebsiteFavorite(id: id, favorite: favorite);
    await _invalidate();
  }

  Future<void> updateWebsiteSort(List<int> ids) async {
    final api = await ensureWebsiteApi();
    await api.updateWebsiteSort(ids);
    await _invalidate();
  }

  Future<List<WebsiteBatchPhpVersionResult>> batchChangePhpVersion({
    required List<int> ids,
    required int runtimeId,
    bool createIndexFile = false,
  }) async {
    final api = await ensureWebsiteApi();
    final results = await api.batchChangeWebsitePhpVersion(
      WebsiteBatchPhpVersionRequest(
        ids: ids,
        runtimeID: runtimeId,
        createIndexFile: createIndexFile,
      ),
    );
    await _invalidate();
    return results;
  }

  Future<List<DnsZone>> listDnsZones(int accountId) async {
    final api = await ensureWebsiteApi();
    return api.listWebsiteDnsZones(DnsZoneSearch(accountId: accountId));
  }

  Future<List<DnsRecord>> listDnsRecords({
    required int accountId,
    required String zoneId,
    required String zoneName,
  }) async {
    final api = await ensureWebsiteApi();
    return api.listWebsiteDnsRecords(
      DnsRecordSearch(
        accountId: accountId,
        zoneId: zoneId,
        zoneName: zoneName,
      ),
    );
  }

  Future<void> createDnsRecord(DnsRecordOperate request) async {
    final api = await ensureWebsiteApi();
    await api.createWebsiteDnsRecord(request);
  }

  Future<void> updateDnsRecord(DnsRecordOperate request) async {
    final api = await ensureWebsiteApi();
    await api.updateWebsiteDnsRecord(request);
  }

  Future<void> deleteDnsRecord(DnsRecordDelete request) async {
    final api = await ensureWebsiteApi();
    await api.deleteWebsiteDnsRecord(request);
  }

  Future<void> deleteOutput(int id) async {
    final api = await ensureWebsiteApi();
    await api.deleteWebsiteTemplateOutput(WebsiteTemplateIdReq(id: id));
    await _invalidate();
  }
}
