import 'dart:typed_data';

import 'package:dio/dio.dart';
import '../../api/v2/app_v2.dart';
import '../../core/services/base_component.dart';
import '../../core/services/cache/app_icon_cache.dart';
import '../../data/models/app_models.dart';
import '../../data/models/common_models.dart';

import '../../data/models/app_config_models.dart';
import '../../data/repositories/app_repository.dart';

class AppIconPayload {
  const AppIconPayload({
    required this.bytes,
    this.contentType,
    this.panelScope,
  });

  final Uint8List bytes;
  final String? contentType;
  final String? panelScope;
}

class AppService extends BaseComponent {
  AppService({
    AppRepository? repository,
    AppV2Api? api,
    super.clientManager,
    super.permissionResolver,
  }) : _repository = repository ??
            AppRepository(
              clientManager: clientManager,
              api: api,
            );

  Future<Response<List<int>>> getAppIcon(String appKey) {
    return runGuarded(() => _repository.getAppIcon(appKey));
  }

  Future<AppIconPayload?> getAppIconPayload(
    String appKey, {
    bool allowSvg = false,
  }) async {
    final response = await getAppIcon(appKey);
    final raw = response.data;
    final contentType = response.headers.value('content-type')?.split(';').first.trim();
    if (allowSvg) {
      if (!AppIconCache.isValidImageContentType(contentType, allowSvg: true) ||
          raw == null ||
          raw.isEmpty) {
        return null;
      }
    } else if (!AppIconCache.isValidRasterResponse(
      contentType: contentType,
      bytes: raw,
    )) {
      return null;
    }
    final host = response.requestOptions.uri.authority;
    return AppIconPayload(
      bytes: Uint8List.fromList(raw!),
      contentType: contentType,
      panelScope: host.isEmpty ? null : host,
    );
  }

  Future<List<TagDTO>> getAppTags() {
    return runGuarded(() async {
      final raw = await _repository.getAppTags();
      return raw
          .whereType<Map>()
          .map((item) => TagDTO.fromJson(Map<String, dynamic>.from(item)))
          .toList(growable: false);
    });
  }

  final AppRepository _repository;

  void resetForServerChange() {
    _repository.resetForServerChange();
  }

  Future<AppSearchResponse> searchApps(
    AppSearchRequest request, {
    bool forceRefresh = false,
  }) {
    return runGuarded(
      () => _repository.searchApps(request, forceRefresh: forceRefresh),
    );
  }

  Future<List<AppInstallInfo>> getInstalledApps({bool forceRefresh = false}) {
    return runGuarded(
      () => _repository.getInstalledApps(forceRefresh: forceRefresh),
    );
  }

  Future<PageResult<AppInstallInfo>> searchInstalledApps(
    AppInstalledSearchRequest request, {
    bool forceRefresh = false,
  }) {
    return runGuarded(
      () => _repository.searchInstalledApps(
        request,
        forceRefresh: forceRefresh,
      ),
    );
  }

  Future<AppInstallInfo> installApp(AppInstallCreateRequest request) {
    return runGuarded(() => _repository.installApp(request));
  }

  Future<void> uninstallApp(String installId) {
    return runGuarded(() => _repository.uninstallApp(installId));
  }

  Future<void> operateApp(int installId, String operate) {
    return operateInstalledApp(AppInstalledOperateRequest(
      installId: installId,
      operate: operate,
    ));
  }

  Future<void> operateInstalledApp(AppInstalledOperateRequest request) {
    return runGuarded(() => _repository.operateApp(request));
  }

  Future<void> updateInstalledSort(List<int> installIds) {
    return runGuarded(() async {
      if (installIds.isEmpty) return;
      await _repository.updateInstalledAppSort(<String, dynamic>{
        'items': <Map<String, dynamic>>[
          for (var i = 0; i < installIds.length; i++)
            <String, dynamic>{'installID': installIds[i], 'sortOrder': i},
        ],
      });
    });
  }

  Future<void> ignoreAppVersion({required int appId, required String scope, int? detailId}) {
    return runGuarded(
      () => _repository.ignoreAppVersion(
        appId: appId,
        scope: scope,
        detailId: detailId,
      ),
    );
  }

  Future<void> syncInstalledApps() {
    return runGuarded(() => _repository.syncAppStatus());
  }

  Future<AppItem> getAppByKey(String key) {
    return runGuarded(() => _repository.getAppByKey(key));
  }

  Future<AppItem> getAppDetail(
    String appId,
    String version,
    String type, {
    bool forceRefresh = false,
  }) {
    return runGuarded(
      () => _repository.getAppDetail(
        appId,
        version,
        type,
        forceRefresh: forceRefresh,
      ),
    );
  }

  Future<AppDetailSimple> getAppDetailNode(String appKey, String version) {
    return runGuarded(() => _repository.getAppDetailNode(appKey, version));
  }

  Future<AppInstallInfo> getAppInstallInfo(
    String appInstallId, {
    bool forceRefresh = false,
  }) {
    return runGuarded(
      () => _repository.getAppInstallInfo(
        appInstallId,
        forceRefresh: forceRefresh,
      ),
    );
  }

  Future<Map<String, dynamic>> getAppInstallConfig(String name, String key) {
    return runGuarded(() => _repository.getAppInstallConfig(name, key));
  }

  Future<AppConfig> getAppInstallParams(
    String appInstallId, {
    bool forceRefresh = false,
  }) {
    return runGuarded(
      () => _repository.getAppInstallParams(
        int.parse(appInstallId),
        forceRefresh: forceRefresh,
      ),
    );
  }

  Future<AppstoreConfigResponse> getAppstoreConfig() {
    return runGuarded(() => _repository.getAppstoreConfig());
  }

  Future<void> updateAppstoreConfig(AppstoreUpdateRequest request) {
    return runGuarded(() => _repository.updateAppstoreConfig(request));
  }

  Future<void> updateAppInstallConfig(AppConfigUpdateRequest config) {
    return runGuarded(() => _repository.updateAppInstallConfig(config));
  }

  Future<void> syncRemoteApps() {
    return runGuarded(() => _repository.syncRemoteApps());
  }

  Future<void> syncLocalApps() {
    return runGuarded(() => _repository.syncLocalApps());
  }

  Future<List<AppInstallInfo>> getIgnoredAppDetails() {
    return runGuarded(() => _repository.getIgnoredAppDetails());
  }

  Future<void> ignoreAppUpdate(AppInstalledIgnoreUpgradeRequest request) {
    return runGuarded(() => _repository.ignoreAppUpdate(request));
  }

  Future<void> cancelIgnoreAppUpdate(AppInstalledIgnoreUpgradeRequest request) {
    return runGuarded(() => _repository.cancelIgnoreAppUpdate(request));
  }

  Future<AppInstalledCheckResponse> checkAppInstall(
      AppInstalledCheckRequest request) {
    return runGuarded(() => _repository.checkAppInstall(request));
  }

  Future<Map<String, dynamic>> checkAppUninstall(String appInstallId) {
    return runGuarded(() => _repository.checkAppUninstall(appInstallId));
  }

  Future<int> loadAppPort(Map<String, dynamic> request) {
    return runGuarded(() => _repository.loadAppPort(request));
  }

  Future<AppUpdateResponse> checkAppUpdate() {
    return runGuarded(() => _repository.checkAppUpdate());
  }

  Future<List<AppVersion>> getAppUpdateVersions(String appInstallId) {
    return runGuarded(() => _repository.getAppUpdateVersions(appInstallId));
  }

  Future<List<AppServiceResponse>> getAppServices(
    String key, {
    bool forceRefresh = false,
  }) {
    return runGuarded(
      () => _repository.getAppServices(key, forceRefresh: forceRefresh),
    );
  }

  Future<void> updateApp(String appInstallId) {
    return runGuarded(() => _repository.updateApp(appInstallId));
  }

  Future<void> updateAppParams(AppInstalledParamsUpdateRequest request) {
    return runGuarded(() => _repository.updateAppParams(request));
  }

  Future<void> changeAppPort(AppPortUpdateRequest request) {
    return runGuarded(() => _repository.changeAppPort(request));
  }

  Future<Map<String, dynamic>> getAppConnInfo(String name, String key) {
    return runGuarded(() => _repository.getAppConnInfo(name, key));
  }
}
