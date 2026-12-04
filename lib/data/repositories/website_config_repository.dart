import 'package:onepanel_client/api/v2/website_v2.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/data/models/file/file_info.dart';
import 'package:onepanel_client/data/models/openresty_models.dart';
import 'package:onepanel_client/data/models/ssl_models.dart';
import 'package:onepanel_client/data/models/website_models.dart';
import 'package:onepanel_client/data/models/website_log_models.dart';

class WebsiteConfigRepository {
  WebsiteConfigRepository({WebsiteV2Api? api}) : _api = api;

  WebsiteV2Api? _api;

  Future<WebsiteV2Api> _ensureApi() async {
    _api ??= await ApiClientManager.instance.getWebsiteApi();
    return _api!;
  }

  Future<Map<String, dynamic>> getWebsiteAuthConfig(
    Map<String, dynamic> request,
  ) async {
    final api = await _ensureApi();
    return api.getWebsiteAuthConfig(request);
  }

  Future<void> updateWebsiteAuthConfig(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsiteAuthConfig(request);
  }

  Future<List<Map<String, dynamic>>> getWebsiteLoadBalancers(int websiteId) async {
    final api = await _ensureApi();
    return api.getWebsiteLoadBalancers(websiteId);
  }

  Future<void> deleteWebsiteLoadBalancer(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.deleteWebsiteLoadBalancer(request);
  }

  Future<FileInfo> getConfigFile({
    required int websiteId,
    String type = 'nginx',
  }) async {
    final api = await _ensureApi();
    return api.getWebsiteConfigFile(id: websiteId, type: type);
  }

  Future<void> saveConfigFile({
    required int websiteId,
    required String content,
  }) async {
    final api = await _ensureApi();
    await api.updateWebsiteNginxConfig(id: websiteId, content: content);
  }

  Future<Map<String, dynamic>> loadScope({
    required int websiteId,
    required NginxKey scope,
  }) async {
    final api = await _ensureApi();
    return api.loadWebsiteNginxConfig({
      'scope': scope.value,
      'websiteId': websiteId,
    });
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
  }

  Future<Map<String, dynamic>> getRewrite({
    required int websiteId,
    required String name,
  }) async {
    final api = await _ensureApi();
    return api.getWebsiteRewrite(websiteId: websiteId, name: name);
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
  }

  /// 自定义伪静态名称列表。
  Future<List<String>> listCustomRewriteNames() async {
    final api = await _ensureApi();
    return (await api.listCustomRewrite()).data ?? const <String>[];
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
  }

  /// 删除自定义伪静态。
  Future<void> deleteCustomRewrite(String name) async {
    final api = await _ensureApi();
    await api.operateCustomRewrite(
      WebsiteCustomRewrite(operate: 'delete', name: name, content: ''),
    );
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
    final api = await _ensureApi();
    return api.getWebsiteProxy(id: websiteId);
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
  }

  Future<void> deleteProxy(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.deleteWebsiteProxy(request);
  }

  Future<void> updateProxyStatus(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsiteProxyStatus(request);
  }

  Future<void> updateRedirectFile(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsiteRedirectFile(request);
  }

  Future<void> updateLoadBalancerFile(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsiteLoadBalancerFile(request);
  }

  Future<List<WebsiteResource>> getResource(int websiteId) async {
    final api = await _ensureApi();
    return api.getWebsiteResource(websiteId);
  }

  Future<List<Map<String, dynamic>>> getDatabases() async {
    final api = await _ensureApi();
    return api.getWebsiteDatabases();
  }

  Future<void> changeDatabase(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.changeWebsiteDatabase(request);
  }

  Future<Map<String, dynamic>> getDirectoryConfig(
    Map<String, dynamic> request,
  ) async {
    final api = await _ensureApi();
    return api.getWebsiteDirectory(request);
  }

  Future<void> updateDirectory(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsiteDirectory(request);
  }

  Future<void> updateDirectoryPermission(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsiteDirectoryPermission(request);
  }

  Future<WebsiteHttpsConfig> getHttpsConfig(int websiteId) async {
    final api = await _ensureApi();
    return api.getWebsiteHttps(websiteId);
  }

  Future<WebsiteHttpsConfig> updateHttpsConfig({
    required int websiteId,
    required WebsiteHttpsUpdateRequest request,
  }) async {
    final api = await _ensureApi();
    return api.updateWebsiteHttps(websiteId: websiteId, request: request);
  }

  // ==================== New config endpoints (R5 frontend alignment) ====================

  /// Get redirect rules for a website.
  Future<List<Map<String, dynamic>>> getRedirectRules(int websiteId) async {
    final api = await _ensureApi();
    return api.getWebsiteRedirectConfig({'websiteId': websiteId});
  }

  /// 更新重定向规则。请求体自带 `websiteID`，与上游 `/websites/redirect/update` 一致。
  Future<void> updateRedirectRules(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsiteRedirectConfig(request);
  }

  /// Delete a redirect rule (via update with filtered list).
  Future<void> deleteRedirectRule({
    required int websiteId,
    required int ruleId,
  }) async {
    final rules = await getRedirectRules(websiteId);
    final filtered = rules.where((r) => r['id'] != ruleId).toList();
    final api = await _ensureApi();
    await api.updateWebsiteRedirectConfig({
      'websiteId': websiteId,
      'redirectRules': filtered,
    });
  }

  /// Get CORS config for a website.
  Future<Map<String, dynamic>> getCorsConfig(int websiteId) async {
    final api = await _ensureApi();
    return api.getWebsiteCorsConfig(websiteId);
  }

  /// Update CORS config.
  Future<void> updateCorsConfig(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsiteCorsConfig(request);
  }

  /// Get anti-leech config for a website.
  Future<Map<String, dynamic>> getLeechConfig(int websiteId) async {
    final api = await _ensureApi();
    return api.getWebsiteLeechConfig({'websiteId': websiteId});
  }

  /// Update anti-leech config.
  Future<void> updateLeechConfig(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsiteLeechConfig(request);
  }

  /// Get real IP config for a website.
  Future<Map<String, dynamic>> getRealIpConfig(int websiteId) async {
    final api = await _ensureApi();
    return api.getWebsiteRealIpConfig(websiteId);
  }

  /// Update real IP config.
  Future<void> updateRealIpConfig(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsiteRealIpConfig(request);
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
    final api = await _ensureApi();
    return api.getWebsitePathAuthConfig(request);
  }

  /// 网站反向代理缓存配置。
  Future<Map<String, dynamic>> getProxyCacheConfig(int websiteId) async {
    final api = await _ensureApi();
    return api.getWebsiteProxyCacheConfig(websiteId);
  }

  /// 网站详情（转发配置与站点信息都从这里取）。
  Future<WebsiteInfo> getWebsiteDetail(int websiteId) async {
    final api = await _ensureApi();
    return api.getWebsiteDetail(websiteId);
  }

  /// 网站域名列表。
  Future<List<WebsiteDomain>> getWebsiteDomains(int websiteId) async {
    final api = await _ensureApi();
    return api.getWebsiteDomains(websiteId);
  }

  Future<void> updatePathAuthConfig(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsitePathAuthConfig(request);
  }

  Future<void> updateProxyCacheConfig(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsiteProxyCacheConfig(request);
  }

  Future<void> clearProxyCache(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.clearWebsiteProxyCache(request);
  }

  Future<void> updateStreamConfig(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsiteStreamConfig(request);
  }

  Future<void> createLoadBalancer(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.createWebsiteLoadBalancer(request);
  }

  Future<void> updateLoadBalancer(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsiteLoadBalancer(request);
  }

  Future<void> saveLoadBalancerFile(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    await api.updateWebsiteLoadBalancerFile(request);
  }

  Future<void> addDomains({
    required int websiteId,
    required List<Map<String, dynamic>> domains,
  }) async {
    final api = await _ensureApi();
    await api.addWebsiteDomains(websiteId: websiteId, domains: domains);
  }

  Future<void> deleteDomain(int id) async {
    final api = await _ensureApi();
    await api.deleteWebsiteDomain(id: id);
  }
}
