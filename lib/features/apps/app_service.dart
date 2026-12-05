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
    return runGuarded(() async {
      final api = await _ensureApi();
      return api.getAppIcon(appKey);
    });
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
      final api = await _ensureApi();
      final response = await api.getAppTags();
      final raw = response.data ?? const <dynamic>[];
      return raw
          .whereType<Map>()
          .map((item) => TagDTO.fromJson(Map<String, dynamic>.from(item)))
          .toList(growable: false);
    });
  }

  final AppRepository _repository;

  Future<AppV2Api> _ensureApi() async {
    return _repository.ensureApi();
  }

  void resetForServerChange() {
    _repository.resetForServerChange();
  }

  Future<AppSearchResponse> searchApps(AppSearchRequest request) {
    return runGuarded(() async {
      final api = await _ensureApi();
      return api.searchApps(request);
    });
  }

  Future<List<AppInstallInfo>> getInstalledApps() {
    return runGuarded(() async {
      final api = await _ensureApi();
      return api.getInstalledApps();
    });
  }

  Future<PageResult<AppInstallInfo>> searchInstalledApps(
      AppInstalledSearchRequest request) {
    return runGuarded(() async {
      final api = await _ensureApi();
      return api.searchInstalledApps(request);
    });
  }

  Future<AppInstallInfo> installApp(AppInstallCreateRequest request) {
    return runGuarded(() async {
      final api = await _ensureApi();
      return api.installApp(request);
    });
  }

  Future<void> uninstallApp(String installId) {
    return runGuarded(() async {
      final api = await _ensureApi();
      await api.uninstallApp(installId);
    });
  }

  Future<void> operateApp(int installId, String operate) {
    return operateInstalledApp(AppInstalledOperateRequest(
      installId: installId,
      operate: operate,
    ));
  }

  Future<void> operateInstalledApp(AppInstalledOperateRequest request) {
    return runGuarded(() async {
      final api = await _ensureApi();
      await api.operateApp(request);
    });
  }

  Future<void> updateInstalledSort(List<int> installIds) {
    return runGuarded(() async {
      if (installIds.isEmpty) return;
      final api = await _ensureApi();
      await api.updateInstalledAppSort(<String, dynamic>{
        'items': <Map<String, dynamic>>[
          for (var i = 0; i < installIds.length; i++)
            <String, dynamic>{'installID': installIds[i], 'sortOrder': i},
        ],
      });
    });
  }

  Future<void> ignoreAppVersion({required int appId, required String scope, int? detailId}) {
    return runGuarded(() async {
      final api = await _ensureApi();
      await api.ignoreAppVersion(appId: appId, scope: scope, detailId: detailId);
    });
  }

  Future<void> syncInstalledApps() {
    return runGuarded(() async {
      final api = await _ensureApi();
      await api.syncAppStatus();
    });
  }

  Future<AppItem> getAppByKey(String key) {
    return runGuarded(() async {
      final api = await _ensureApi();
      return api.getAppByKey(key);
    });
  }

  Future<AppItem> getAppDetail(String appId, String version, String type) {
    return runGuarded(() async {
      final api = await _ensureApi();
      return api.getAppDetail(appId, version, type);
    });
  }

  Future<AppDetailSimple> getAppDetailNode(String appKey, String version) {
    return runGuarded(() async {
      final api = await _ensureApi();
      return api.getAppDetailNode(appKey, version);
    });
  }

  Future<AppInstallInfo> getAppInstallInfo(String appInstallId) {
    return runGuarded(() async {
      final api = await _ensureApi();
      return api.getAppInstallInfo(appInstallId);
    });
  }

  Future<Map<String, dynamic>> getAppInstallConfig(String name, String key) {
    return runGuarded(() async {
      final api = await _ensureApi();
      return api.getAppInstallConfig(name, key);
    });
  }

  Future<AppConfig> getAppInstallParams(String appInstallId) {
    return runGuarded(() async {
      final api = await _ensureApi();
      return api.getAppInstallParams(int.parse(appInstallId));
    });
  }

  Future<AppstoreConfigResponse> getAppstoreConfig() {
    return runGuarded(() async {
      final api = await _ensureApi();
      return api.getAppstoreConfig();
    });
  }

  Future<void> updateAppstoreConfig(AppstoreUpdateRequest request) {
    return runGuarded(() async {
      final api = await _ensureApi();
      await api.updateAppstoreConfig(request);
    });
  }

  Future<void> updateAppInstallConfig(AppConfigUpdateRequest config) {
    return runGuarded(() async {
      final api = await _ensureApi();
      await api.updateAppInstallConfig(config);
    });
  }

  Future<void> syncRemoteApps() {
    return runGuarded(() async {
      final api = await _ensureApi();
      await api.syncRemoteApps();
    });
  }

  Future<void> syncLocalApps() {
    return runGuarded(() async {
      final api = await _ensureApi();
      await api.syncLocalApps();
    });
  }

  Future<List<AppInstallInfo>> getIgnoredAppDetails() {
    return runGuarded(() async {
      final api = await _ensureApi();
      return api.getIgnoredAppDetails();
    });
  }

  Future<void> ignoreAppUpdate(AppInstalledIgnoreUpgradeRequest request) {
    return runGuarded(() async {
      final api = await _ensureApi();
      await api.ignoreAppUpdate(request);
    });
  }

  Future<void> cancelIgnoreAppUpdate(AppInstalledIgnoreUpgradeRequest request) {
    return runGuarded(() async {
      final api = await _ensureApi();
      await api.cancelIgnoreAppUpdate(request);
    });
  }

  Future<AppInstalledCheckResponse> checkAppInstall(
      AppInstalledCheckRequest request) {
    return runGuarded(() async {
      final api = await _ensureApi();
      return api.checkAppInstall(request);
    });
  }

  Future<Map<String, dynamic>> checkAppUninstall(String appInstallId) {
    return runGuarded(() async {
      final api = await _ensureApi();
      return api.checkAppUninstall(appInstallId);
    });
  }

  Future<int> loadAppPort(Map<String, dynamic> request) {
    return runGuarded(() async {
      final api = await _ensureApi();
      return api.loadAppPort(request);
    });
  }

  Future<AppUpdateResponse> checkAppUpdate() {
    return runGuarded(() async {
      final api = await _ensureApi();
      return api.checkAppUpdate();
    });
  }

  Future<List<AppVersion>> getAppUpdateVersions(String appInstallId) {
    return runGuarded(() async {
      final api = await _ensureApi();
      return api.getAppUpdateVersions(appInstallId);
    });
  }

  Future<List<AppServiceResponse>> getAppServices(String key) {
    return runGuarded(() async {
      final api = await _ensureApi();
      return api.getAppServices(key);
    });
  }

  Future<void> updateApp(String appInstallId) {
    return runGuarded(() async {
      final api = await _ensureApi();
      await api.updateApp(appInstallId);
    });
  }

  Future<void> updateAppParams(AppInstalledParamsUpdateRequest request) {
    return runGuarded(() async {
      final api = await _ensureApi();
      await api.updateAppParams(request);
    });
  }

  Future<void> changeAppPort(AppPortUpdateRequest request) {
    return runGuarded(() async {
      final api = await _ensureApi();
      await api.changeAppPort(request);
    });
  }

  Future<Map<String, dynamic>> getAppConnInfo(String name, String key) {
    return runGuarded(() async {
      final api = await _ensureApi();
      return api.getAppConnInfo(name, key);
    });
  }
}
