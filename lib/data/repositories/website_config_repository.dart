import 'dart:convert';

import 'package:kenpanel_cache/read_query_cache.dart';
import 'package:onepanel_client/api/v2/website_v2.dart';
import 'package:onepanel_client/core/cache/read_query_scope.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/data/models/file/file_info.dart';
import 'package:onepanel_client/data/models/openresty_models.dart';
import 'package:onepanel_client/data/models/ssl_models.dart';
import 'package:onepanel_client/data/models/website_models.dart';
import 'package:onepanel_client/data/models/website_log_models.dart';

class WebsiteConfigRepository {
  WebsiteConfigRepository({
    WebsiteV2Api? api,
    ReadQueryCache? cache,
  })  : _api = api,
        _cache = cache ?? ReadQueryCache.instance;

  final ReadQueryCache _cache;
  WebsiteV2Api? _api;

  String _key(String serverKey, String resource) =>
      readQueryKey(serverKey, 'website_config', resource);

  String _mapKey(Map<String, dynamic> request) {
    final keys = request.keys.toList()..sort();
    return jsonEncode(<String, dynamic>{for (final k in keys) k: request[k]});
  }

  Future<void> _invalidate({bool includeDomains = false}) async {
    final serverKey = await readQueryServerKey();
    _cache.invalidatePrefix(_key(serverKey, ''));
    if (includeDomains) {
      _cache.invalidatePrefix(readQueryKey(serverKey, 'website_domain', ''));
    }
  }

  Future<WebsiteV2Api> _ensureApi() async {
    _api ??= await ApiClientManager.instance.getWebsiteApi();
    return _api!;
  }

  Future<Map<String, dynamic>> getWebsiteAuthConfig(
    Map<String, dynamic> request,
  ) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<Map<String, dynamic>>(
      key: _key(serverKey, 'auth|${_mapKey(request)}'),
      ttl: ReadQueryTtl.metadata,
      load: () async => (await _ensureApi()).getWebsiteAuthConfig(request),
    );
  }

  Future<void> updateWebsiteAuthConfig(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsiteAuthConfig(request);
    await _invalidate();
  }

  Future<List<Map<String, dynamic>>> getWebsiteLoadBalancers(int websiteId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<Map<String, dynamic>>>(
      key: _key(serverKey, 'lb|$websiteId'),
      ttl: ReadQueryTtl.list,
      load: () async => (await _ensureApi()).getWebsiteLoadBalancers(websiteId),
    );
  }

  Future<void> deleteWebsiteLoadBalancer(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.deleteWebsiteLoadBalancer(request);
    await _invalidate();
  }

  Future<FileInfo> getConfigFile({
    required int websiteId,
    String type = 'nginx',
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<FileInfo>(
      key: _key(serverKey, 'cfg|$websiteId|$type'),
      ttl: ReadQueryTtl.metadata,
      load: () async =>
          (await _ensureApi()).getWebsiteConfigFile(id: websiteId, type: type),
    );
  }

  Future<void> saveConfigFile({
    required int websiteId,
    required String content,
  }) async {
    final api = await _ensureApi();
    await api.updateWebsiteNginxConfig(id: websiteId, content: content);
    await _invalidate();
  }

  Future<Map<String, dynamic>> loadScope({
    required int websiteId,
    required NginxKey scope,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<Map<String, dynamic>>(
      key: _key(serverKey, 'scope|$websiteId|${scope.value}'),
      ttl: ReadQueryTtl.metadata,
      load: () async => (await _ensureApi()).loadWebsiteNginxConfig({
        'scope': scope.value,
        'websiteId': websiteId,
      }),
    );
  }

  Future<void> updateScope({
    required int websiteId,
    required NginxKey scope,
    required List<WebsiteNginxParam> params,
  }) async {
    final api = await _ensureApi();
    await api.updateWebsiteNginxConfigByRequest({
      'operate': 'update',
      'scope': scope.value,
      'websiteId': websiteId,
      'params': params.map((e) => e.toJson()).toList(),
    });
    await _invalidate();
  }

  Future<void> updatePhpVersion({
    required int websiteId,
    int? runtimeId,
  }) async {
    final api = await _ensureApi();
    await api.updateWebsitePhpVersion(
      websiteId: websiteId,
      runtimeId: runtimeId,
    );
    await _invalidate();
  }

  Future<Map<String, dynamic>> getRewrite({
    required int websiteId,
    required String name,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<Map<String, dynamic>>(
      key: _key(serverKey, 'rewrite|$websiteId|$name'),
      ttl: ReadQueryTtl.metadata,
      load: () async =>
          (await _ensureApi()).getWebsiteRewrite(websiteId: websiteId, name: name),
    );
  }

  Future<void> updateRewrite({
    required int websiteId,
    required String name,
    required String content,
  }) async {
    final api = await _ensureApi();
    await api.updateWebsiteRewrite(
      websiteId: websiteId,
      name: name,
      content: content,
    );
    await _invalidate();
  }

  /// 自定义伪静态名称列表。
  Future<List<String>> listCustomRewriteNames() async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<String>>(
      key: _key(serverKey, 'customRewriteNames'),
      ttl: ReadQueryTtl.metadata,
      load: () async =>
          (await (await _ensureApi()).listCustomRewrite()).data ??
          const <String>[],
    );
  }

  /// 新建自定义伪静态。
  Future<void> createCustomRewrite({
    required String name,
    required String content,
  }) async {
    final api = await _ensureApi();
    await api.operateCustomRewrite(
      WebsiteCustomRewrite(
        operate: 'create',
        name: name,
        content: content,
      ),
    );
    await _invalidate();
  }

  /// 删除自定义伪静态。
  Future<void> deleteCustomRewrite(String name) async {
    final api = await _ensureApi();
    await api.operateCustomRewrite(
      WebsiteCustomRewrite(operate: 'delete', name: name, content: ''),
    );
    await _invalidate();
  }

  /// 开关防跨站攻击。
  Future<void> changeCrossSiteAccess({
    required int websiteId,
    required bool enabled,
  }) async {
    final api = await _ensureApi();
    await api.changeCrossSiteAccess(
      WebsiteCrossSiteOp(
        websiteID: websiteId,
        operation: enabled ? 'Enable' : 'Disable',
      ),
    );
    await _invalidate();
  }

  /// 执行 Composer 命令。
  Future<void> executeComposer({
    required int websiteId,
    required String command,
    required String dir,
    required String user,
    String? extCommand,
    String mirror = 'https://mirrors.aliyun.com/composer/',
  }) async {
    final api = await _ensureApi();
    await api.executeComposer(
      WebsiteExecuteComposer(
        websiteID: websiteId,
        command: command,
        mirror: mirror,
        dir: dir,
        user: user,
        taskID: DateTime.now().millisecondsSinceEpoch.toString(),
        extCommand: extCommand,
      ),
    );
  }

  Future<Map<String, dynamic>> getProxy({
    required int websiteId,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<Map<String, dynamic>>(
      key: _key(serverKey, 'proxy|$websiteId'),
      ttl: ReadQueryTtl.metadata,
      load: () async => (await _ensureApi()).getWebsiteProxy(id: websiteId),
    );
  }

  Future<void> updateProxy({
    required int websiteId,
    required String name,
    required String content,
  }) async {
    final api = await _ensureApi();
    await api.updateWebsiteProxyFile(<String, dynamic>{
      'websiteID': websiteId,
      'name': name,
      'content': content,
    });
    await _invalidate();
  }

  Future<void> deleteProxy(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.deleteWebsiteProxy(request);
    await _invalidate();
  }

  Future<void> updateProxyStatus(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsiteProxyStatus(request);
    await _invalidate();
  }

  Future<void> updateRedirectFile(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsiteRedirectFile(request);
    await _invalidate();
  }

  Future<void> updateLoadBalancerFile(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsiteLoadBalancerFile(request);
    await _invalidate();
  }

  Future<List<WebsiteResource>> getResource(int websiteId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<WebsiteResource>>(
      key: _key(serverKey, 'resource|$websiteId'),
      ttl: ReadQueryTtl.metadata,
      load: () async => (await _ensureApi()).getWebsiteResource(websiteId),
    );
  }

  Future<List<Map<String, dynamic>>> getDatabases() async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<Map<String, dynamic>>>(
      key: _key(serverKey, 'databases'),
      ttl: ReadQueryTtl.list,
      load: () async => (await _ensureApi()).getWebsiteDatabases(),
    );
  }

  Future<void> changeDatabase(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.changeWebsiteDatabase(request);
    await _invalidate();
  }

  Future<Map<String, dynamic>> getDirectoryConfig(
    Map<String, dynamic> request,
  ) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<Map<String, dynamic>>(
      key: _key(serverKey, 'dir|${_mapKey(request)}'),
      ttl: ReadQueryTtl.metadata,
      load: () async => (await _ensureApi()).getWebsiteDirectory(request),
    );
  }

  Future<void> updateDirectory(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsiteDirectory(request);
    await _invalidate();
  }

  Future<void> updateDirectoryPermission(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsiteDirectoryPermission(request);
    await _invalidate();
  }

  Future<WebsiteHttpsConfig> getHttpsConfig(int websiteId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<WebsiteHttpsConfig>(
      key: _key(serverKey, 'https|$websiteId'),
      ttl: ReadQueryTtl.metadata,
      load: () async => (await _ensureApi()).getWebsiteHttps(websiteId),
    );
  }

  Future<WebsiteHttpsConfig> updateHttpsConfig({
    required int websiteId,
    required WebsiteHttpsUpdateRequest request,
  }) async {
    final api = await _ensureApi();
    final result =
        await api.updateWebsiteHttps(websiteId: websiteId, request: request);
    await _invalidate();
    return result;
  }

  // ==================== New config endpoints (R5 frontend alignment) ====================

  /// Get redirect rules for a website.
  Future<List<Map<String, dynamic>>> getRedirectRules(int websiteId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<Map<String, dynamic>>>(
      key: _key(serverKey, 'redirect|$websiteId'),
      ttl: ReadQueryTtl.list,
      load: () async =>
          (await _ensureApi()).getWebsiteRedirectConfig({'websiteId': websiteId}),
    );
  }

  /// 更新重定向规则。请求体自带 `websiteID`，与上游 `/websites/redirect/update` 一致。
  Future<void> updateRedirectRules(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsiteRedirectConfig(request);
    await _invalidate();
  }

  /// Get CORS config for a website.
  Future<Map<String, dynamic>> getCorsConfig(int websiteId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<Map<String, dynamic>>(
      key: _key(serverKey, 'cors|$websiteId'),
      ttl: ReadQueryTtl.metadata,
      load: () async => (await _ensureApi()).getWebsiteCorsConfig(websiteId),
    );
  }

  /// Update CORS config.
  Future<void> updateCorsConfig(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsiteCorsConfig(request);
    await _invalidate();
  }

  /// Get anti-leech config for a website.
  Future<Map<String, dynamic>> getLeechConfig(int websiteId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<Map<String, dynamic>>(
      key: _key(serverKey, 'leech|$websiteId'),
      ttl: ReadQueryTtl.metadata,
      load: () async =>
          (await _ensureApi()).getWebsiteLeechConfig({'websiteId': websiteId}),
    );
  }

  /// Update anti-leech config.
  Future<void> updateLeechConfig(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsiteLeechConfig(request);
    await _invalidate();
  }

  /// Get real IP config for a website.
  Future<Map<String, dynamic>> getRealIpConfig(int websiteId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<Map<String, dynamic>>(
      key: _key(serverKey, 'realip|$websiteId'),
      ttl: ReadQueryTtl.metadata,
      load: () async => (await _ensureApi()).getWebsiteRealIpConfig(websiteId),
    );
  }

  /// Update real IP config.
  Future<void> updateRealIpConfig(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsiteRealIpConfig(request);
    await _invalidate();
  }

  /// 读取网站日志。上游请求体为 `{id, logType, page, pageSize}`，
  /// 返回的 `content` 是行文本而不是日志行数组。
  Future<WebsiteLogContent> loadWebsiteLog({
    required int websiteId,
    required String logType,
    int page = 1,
    int pageSize = 50,
  }) async {
    final api = await _ensureApi();
    final response = await api.loadWebsiteLog(
      websiteId: websiteId,
      logType: logType,
      page: page,
      pageSize: pageSize,
    );
    return response.data ?? const WebsiteLogContent();
  }

  /// Operate website log (download/clear).
  Future<void> operateWebsiteLog(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.operateWebsiteLog(request);
  }

  /// 网站路径 BasicAuth 列表。
  Future<List<Map<String, dynamic>>> getPathAuthConfig(
    Map<String, dynamic> request,
  ) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<Map<String, dynamic>>>(
      key: _key(serverKey, 'pathAuth|${_mapKey(request)}'),
      ttl: ReadQueryTtl.metadata,
      load: () async => (await _ensureApi()).getWebsitePathAuthConfig(request),
    );
  }

  /// 网站反向代理缓存配置。
  Future<Map<String, dynamic>> getProxyCacheConfig(int websiteId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<Map<String, dynamic>>(
      key: _key(serverKey, 'proxyCache|$websiteId'),
      ttl: ReadQueryTtl.metadata,
      load: () async =>
          (await _ensureApi()).getWebsiteProxyCacheConfig(websiteId),
    );
  }

  /// 网站详情（转发配置与站点信息都从这里取）。
  Future<WebsiteInfo> getWebsiteDetail(int websiteId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<WebsiteInfo>(
      key: _key(serverKey, 'detail|$websiteId'),
      ttl: ReadQueryTtl.metadata,
      load: () async => (await _ensureApi()).getWebsiteDetail(websiteId),
    );
  }

  /// 网站域名列表。
  Future<List<WebsiteDomain>> getWebsiteDomains(int websiteId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<WebsiteDomain>>(
      key: _key(serverKey, 'domains|$websiteId'),
      ttl: ReadQueryTtl.list,
      load: () async => (await _ensureApi()).getWebsiteDomains(websiteId),
    );
  }

  Future<void> updatePathAuthConfig(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsitePathAuthConfig(request);
    await _invalidate();
  }

  Future<void> updateProxyCacheConfig(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsiteProxyCacheConfig(request);
    await _invalidate();
  }

  Future<void> clearProxyCache(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.clearWebsiteProxyCache(request);
    await _invalidate();
  }

  Future<void> updateStreamConfig(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsiteStreamConfig(request);
    await _invalidate();
  }

  Future<void> createLoadBalancer(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.createWebsiteLoadBalancer(request);
    await _invalidate();
  }

  Future<void> updateLoadBalancer(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsiteLoadBalancer(request);
    await _invalidate();
  }

  Future<void> saveLoadBalancerFile(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsiteLoadBalancerFile(request);
    await _invalidate();
  }

  Future<void> addDomains({
    required int websiteId,
    required List<Map<String, dynamic>> domains,
  }) async {
    final api = await _ensureApi();
    await api.addWebsiteDomains(websiteId: websiteId, domains: domains);
    await _invalidate(includeDomains: true);
  }

  Future<void> deleteDomain(int id) async {
    final api = await _ensureApi();
    await api.deleteWebsiteDomain(id: id);
    await _invalidate(includeDomains: true);
  }
}
