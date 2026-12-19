import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:onepanel_client/api/v2/app_v2.dart';
import 'package:kenpanel_cache/read_query_cache.dart';
import 'package:onepanel_client/core/cache/read_query_scope.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/data/models/app_config_models.dart';
import 'package:onepanel_client/data/models/app_models.dart';
import 'package:onepanel_client/data/models/common_models.dart';

/// 应用模块的数据来源：应用商店、已安装应用、安装参数与配置。
///
/// 只读查询按服务器标识与参数缓存；写操作成功后按前缀失效本模块缓存。
class AppRepository {
  AppRepository({
    ApiClientManager? clientManager,
    AppV2Api? api,
    ReadQueryCache? cache,
  })  : _clientManager = clientManager ?? ApiClientManager.instance,
        _api = api,
        _cache = cache ?? ReadQueryCache.instance;

  final ApiClientManager _clientManager;
  final ReadQueryCache _cache;
  AppV2Api? _api;

  Future<AppV2Api> _ensureApi() async {
    _api ??= await _clientManager.getAppApi();
    return _api!;
  }

  void resetForServerChange() {
    _api = null;
  }

  String _key(String serverKey, String resource) =>
      readQueryKey(serverKey, 'apps', resource);

  Future<void> _invalidate() async {
    _cache.invalidatePrefix(_key(await readQueryServerKey(), ''));
  }

  Future<AppSearchResponse> searchApps(
    AppSearchRequest request, {
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<AppSearchResponse>(
      key: _key(serverKey, 'search|${jsonEncode(request.toJson())}'),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async => (await _ensureApi()).searchApps(request),
    );
  }

  Future<List<AppInstallInfo>> getInstalledApps({
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<AppInstallInfo>>(
      key: _key(serverKey, 'installed'),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async => (await _ensureApi()).getInstalledApps(),
    );
  }

  Future<PageResult<AppInstallInfo>> searchInstalledApps(
    AppInstalledSearchRequest request, {
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<PageResult<AppInstallInfo>>(
      key: _key(
        serverKey,
        'installedSearch|${jsonEncode(request.toJson())}',
      ),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async => (await _ensureApi()).searchInstalledApps(request),
    );
  }

  Future<List<dynamic>> getAppTags({bool forceRefresh = false}) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<dynamic>>(
      key: _key(serverKey, 'tags'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async {
        final response = await (await _ensureApi()).getAppTags();
        return response.data ?? const <dynamic>[];
      },
    );
  }

  Future<AppItem> getAppByKey(String key, {bool forceRefresh = false}) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<AppItem>(
      key: _key(serverKey, 'byKey|$key'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async => (await _ensureApi()).getAppByKey(key),
    );
  }

  Future<AppItem> getAppDetail(
    String appId,
    String version,
    String type, {
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<AppItem>(
      key: _key(serverKey, 'detail|$appId|$version|$type'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async => (await _ensureApi()).getAppDetail(appId, version, type),
    );
  }

  Future<AppDetailSimple> getAppDetailNode(
    String appKey,
    String version, {
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<AppDetailSimple>(
      key: _key(serverKey, 'detailNode|$appKey|$version'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async => (await _ensureApi()).getAppDetailNode(appKey, version),
    );
  }

  Future<AppInstallInfo> getAppInstallInfo(
    String appInstallId, {
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<AppInstallInfo>(
      key: _key(serverKey, 'installInfo|$appInstallId'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async => (await _ensureApi()).getAppInstallInfo(appInstallId),
    );
  }

  Future<List<AppServiceResponse>> getAppServices(
    String key, {
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<AppServiceResponse>>(
      key: _key(serverKey, 'services|$key'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async => (await _ensureApi()).getAppServices(key),
    );
  }

  Future<Map<String, dynamic>> getAppInstallConfig(
    String name,
    String key, {
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<Map<String, dynamic>>(
      key: _key(serverKey, 'installConfig|$name|$key'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async => (await _ensureApi()).getAppInstallConfig(name, key),
    );
  }

  Future<AppConfig> getAppInstallParams(
    int appInstallId, {
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<AppConfig>(
      key: _key(serverKey, 'installParams|$appInstallId'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async => (await _ensureApi()).getAppInstallParams(appInstallId),
    );
  }

  Future<AppstoreConfigResponse> getAppstoreConfig({
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<AppstoreConfigResponse>(
      key: _key(serverKey, 'storeConfig'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async => (await _ensureApi()).getAppstoreConfig(),
    );
  }

  Future<Map<String, dynamic>> getAppConnInfo(
    String name,
    String key, {
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<Map<String, dynamic>>(
      key: _key(serverKey, 'connInfo|$name|$key'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async => (await _ensureApi()).getAppConnInfo(name, key),
    );
  }

  Future<AppInstallInfo> installApp(AppInstallCreateRequest request) async {
    final installed = await (await _ensureApi()).installApp(request);
    await _invalidate();
    return installed;
  }

  Future<void> uninstallApp(String appInstallId) async {
    await (await _ensureApi()).uninstallApp(appInstallId);
    await _invalidate();
  }

  Future<void> operateApp(AppInstalledOperateRequest request) async {
    await (await _ensureApi()).operateApp(request);
    await _invalidate();
  }

  Future<void> updateInstalledAppSort(Map<String, dynamic> request) async {
    await (await _ensureApi()).updateInstalledAppSort(request);
    await _invalidate();
  }

  Future<void> ignoreAppVersion({
    required int appId,
    required String scope,
    int? detailId,
  }) async {
    await (await _ensureApi()).ignoreAppVersion(
      appId: appId,
      scope: scope,
      detailId: detailId,
    );
    await _invalidate();
  }

  Future<void> syncAppStatus() async {
    await (await _ensureApi()).syncAppStatus();
    await _invalidate();
  }

  Future<void> updateApp(String appInstallId) async {
    await (await _ensureApi()).updateApp(appInstallId);
    await _invalidate();
  }

  Future<void> updateAppParams(
    AppInstalledParamsUpdateRequest request,
  ) async {
    await (await _ensureApi()).updateAppParams(request);
    await _invalidate();
  }

  Future<void> changeAppPort(AppPortUpdateRequest request) async {
    await (await _ensureApi()).changeAppPort(request);
    await _invalidate();
  }

  Future<void> updateAppInstallConfig(AppConfigUpdateRequest request) async {
    await (await _ensureApi()).updateAppInstallConfig(request);
    await _invalidate();
  }

  Future<void> updateAppstoreConfig(AppstoreUpdateRequest request) async {
    await (await _ensureApi()).updateAppstoreConfig(request);
    await _invalidate();
  }

  Future<void> ignoreAppUpdate(
    AppInstalledIgnoreUpgradeRequest request,
  ) async {
    await (await _ensureApi()).ignoreAppUpdate(request);
    await _invalidate();
  }

  Future<void> cancelIgnoreAppUpdate(
    AppInstalledIgnoreUpgradeRequest request,
  ) async {
    await (await _ensureApi()).cancelIgnoreAppUpdate(request);
    await _invalidate();
  }

  Future<void> syncLocalApps() async {
    await (await _ensureApi()).syncLocalApps();
    await _invalidate();
  }

  Future<void> syncRemoteApps() async {
    await (await _ensureApi()).syncRemoteApps();
    await _invalidate();
  }

  Future<void> syncAppStore({String? taskID}) async {
    await (await _ensureApi()).syncAppStore(taskID: taskID);
    await _invalidate();
  }

  Future<Response<List<int>>> getAppIcon(String appKey) async {
    final api = await _ensureApi();
    return api.getAppIcon(appKey);
  }

  Future<List<AppInstallInfo>> getIgnoredAppDetails() async {
    final api = await _ensureApi();
    return api.getIgnoredAppDetails();
  }

  Future<AppInstalledCheckResponse> checkAppInstall(
    AppInstalledCheckRequest request,
  ) async {
    final api = await _ensureApi();
    return api.checkAppInstall(request);
  }

  Future<Map<String, dynamic>> checkAppUninstall(String appInstallId) async {
    final api = await _ensureApi();
    return api.checkAppUninstall(appInstallId);
  }

  Future<int> loadAppPort(Map<String, dynamic> request) async {
    final api = await _ensureApi();
    return api.loadAppPort(request);
  }

  Future<AppUpdateResponse> checkAppUpdate() async {
    final api = await _ensureApi();
    return api.checkAppUpdate();
  }

  Future<List<AppVersion>> getAppUpdateVersions(String appInstallId) async {
    final api = await _ensureApi();
    return api.getAppUpdateVersions(appInstallId);
  }
}
