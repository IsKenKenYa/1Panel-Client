import 'package:onepanel_client/api/v2/setting_v2.dart';
import 'package:onepanel_client/api/v2/xpack_model_downloader_v2.dart';
import 'package:onepanel_client/core/cache/read_query_cache.dart';
import 'package:onepanel_client/core/cache/read_query_scope.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/model_downloader_models.dart';
import 'package:onepanel_client/data/models/setting_models.dart';
import 'package:onepanel_client/data/repositories/page_result_fallbacks.dart';

/// 模型下载器仓库。
///
/// 推荐目录、市场搜索、本地模型与下载任务走 [XpackModelDownloaderV2Api]；
/// 下载设置端点位于 `setting_v2.dart`（`/xpack/model/downloader/settings`），
/// 复用同一个客户端实例。
///
/// 只读查询走 [ReadQueryCache]，写操作成功后按服务器前缀失效。
class ModelDownloaderRepository {
  ModelDownloaderRepository({
    ApiClientManager? clientManager,
    XpackModelDownloaderV2Api? api,
    SettingV2Api? settingApi,
    ReadQueryCache? cache,
  })  : _clientManager = clientManager ?? ApiClientManager.instance,
        _api = api,
        _settingApi = settingApi,
        _cache = cache ?? ReadQueryCache.instance;

  final ApiClientManager _clientManager;
  final ReadQueryCache _cache;
  XpackModelDownloaderV2Api? _api;
  SettingV2Api? _settingApi;

  Future<XpackModelDownloaderV2Api> ensureApi() async {
    return _api ??= await _clientManager.getXpackModelDownloaderApi();
  }

  Future<SettingV2Api> ensureSettingApi() async {
    return _settingApi ??= await _clientManager.getSettingApi();
  }

  void resetForServerChange() {
    _api = null;
    _settingApi = null;
  }

  String _key(String serverKey, String resource) =>
      readQueryKey(serverKey, 'modelDownloader', resource);

  Future<void> _invalidate() async {
    _cache.invalidatePrefix(_key(await readQueryServerKey(), ''));
  }

  // ==================== 推荐模型 ====================

  Future<FeaturedModelPage> searchFeatured({
    int page = 1,
    int pageSize = 20,
    String? family,
    String? info,
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<FeaturedModelPage>(
      key: _key(
        serverKey,
        'featured|${family ?? ''}|${info ?? ''}|$page|$pageSize',
      ),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async {
        final response = await (await ensureApi()).searchFeaturedModels(
          FeaturedModelSearch(
            page: page,
            pageSize: pageSize,
            family: family,
            info: info,
          ),
        );
        final data = response.data;
        if (data == null) {
          throw StateError('服务端未返回推荐模型列表');
        }
        return data;
      },
    );
  }

  Future<void> syncFeatured() async {
    await (await ensureApi()).syncFeaturedModels();
    await _invalidate();
  }

  Future<void> updateFeaturedSyncStatus(bool enabled) async {
    await (await ensureApi()).updateFeaturedSyncStatus(
      ModelDownloaderSyncSetting(value: enabled ? 'Enable' : 'Disable'),
    );
    await _invalidate();
  }

  // ==================== 市场搜索 ====================

  Future<PageResult<ModelItem>> searchHuggingFace({
    int page = 1,
    int pageSize = 20,
    String? query,
    String? sort,
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<PageResult<ModelItem>>(
      key: _key(
        serverKey,
        'hfSearch|${query ?? ''}|${sort ?? ''}|$page|$pageSize',
      ),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async {
        final response = await (await ensureApi()).searchHuggingFaceModels(
          ModelSearch(page: page, pageSize: pageSize, query: query, sort: sort),
        );
        return response.data ?? emptyPageResult<ModelItem>();
      },
    );
  }

  Future<ModelInfo> getHuggingFaceInfo(
    String repoID, {
    String? revision,
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<ModelInfo>(
      key: _key(serverKey, 'hfInfo|$repoID|${revision ?? ''}'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async {
        final response = await (await ensureApi()).getHuggingFaceModelInfo(
          ModelInfoReq(repoID: repoID, revision: revision),
        );
        final data = response.data;
        if (data == null) {
          throw StateError('服务端未返回 Hugging Face 模型 $repoID 的详情');
        }
        return data;
      },
    );
  }

  Future<void> downloadHuggingFace({
    required String repoID,
    String? revision,
    String downloadType = 'all',
  }) async {
    await (await ensureApi()).downloadHuggingFaceModel(
      ModelDownload(
        repoID: repoID,
        revision: revision,
        downloadType: downloadType,
      ),
    );
    await _invalidate();
  }

  Future<PageResult<ModelItem>> searchModelScope({
    int page = 1,
    int pageSize = 20,
    String? query,
    String? sort,
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<PageResult<ModelItem>>(
      key: _key(
        serverKey,
        'modelScopeSearch|${query ?? ''}|${sort ?? ''}|$page|$pageSize',
      ),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async {
        final response = await (await ensureApi()).searchModelScopeModels(
          ModelSearch(page: page, pageSize: pageSize, query: query, sort: sort),
        );
        return response.data ?? emptyPageResult<ModelItem>();
      },
    );
  }

  Future<ModelInfo> getModelScopeInfo(
    String repoID, {
    String? revision,
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<ModelInfo>(
      key: _key(serverKey, 'modelScopeInfo|$repoID|${revision ?? ''}'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async {
        final response = await (await ensureApi()).getModelScopeModelInfo(
          ModelInfoReq(repoID: repoID, revision: revision),
        );
        final data = response.data;
        if (data == null) {
          throw StateError('服务端未返回 ModelScope 模型 $repoID 的详情');
        }
        return data;
      },
    );
  }

  Future<void> downloadModelScope({
    required String repoID,
    String? revision,
    String downloadType = 'all',
  }) async {
    await (await ensureApi()).downloadModelScopeModel(
      ModelDownload(
        repoID: repoID,
        revision: revision,
        downloadType: downloadType,
      ),
    );
    await _invalidate();
  }

  // ==================== 本地模型 ====================

  Future<PageResult<LocalModelItem>> searchLocal({
    int page = 1,
    int pageSize = 20,
    String? info,
    String? downloadType,
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<PageResult<LocalModelItem>>(
      key: _key(
        serverKey,
        'local|${info ?? ''}|${downloadType ?? ''}|$page|$pageSize',
      ),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async {
        final response = await (await ensureApi()).searchLocalModels(
          LocalModelSearch(
            page: page,
            pageSize: pageSize,
            info: info,
            downloadType: downloadType,
          ),
        );
        return response.data ?? emptyPageResult<LocalModelItem>();
      },
    );
  }

  Future<void> deleteLocalModel({
    required String name,
    String? downloadType,
    bool withFile = true,
  }) async {
    await (await ensureApi()).deleteLocalModel(
      LocalModelDelete(
        name: name,
        downloadType: downloadType,
        withFile: withFile,
      ),
    );
    await _invalidate();
  }

  // ==================== 下载任务 ====================

  Future<PageResult<ModelDownloadTaskItem>> searchTasks({
    int page = 1,
    int pageSize = 20,
    String? status,
    bool includeLocal = false,
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<PageResult<ModelDownloadTaskItem>>(
      key: _key(
        serverKey,
        'tasks|${status ?? ''}|$includeLocal|$page|$pageSize',
      ),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async {
        final response = await (await ensureApi()).searchDownloadTasks(
          ModelDownloadTaskSearch(
            page: page,
            pageSize: pageSize,
            status: status,
            includeLocal: includeLocal,
          ),
        );
        return response.data ?? emptyPageResult<ModelDownloadTaskItem>();
      },
    );
  }

  Future<void> cancelTask(int id, {bool withFile = false}) async {
    await (await ensureApi()).cancelDownloadTask(
      ModelDownloadTaskOperate(id: id, withFile: withFile),
    );
    await _invalidate();
  }

  Future<void> removeTask(int id, {bool? withFile}) async {
    await (await ensureApi()).removeDownloadTask(
      ModelDownloadTaskOperate(id: id, withFile: withFile),
    );
    await _invalidate();
  }

  Future<void> retryTask(int id) async {
    await (await ensureApi()).retryDownloadTask(OperateByID(id: id));
    await _invalidate();
  }

  // ==================== 设置 ====================

  Future<ModelDownloaderSetting> getSettings({bool forceRefresh = false}) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<ModelDownloaderSetting>(
      key: _key(serverKey, 'settings'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async {
        final response =
            await (await ensureSettingApi()).getModelDownloaderSettings();
        return response.data ?? const ModelDownloaderSetting(modelDir: '');
      },
    );
  }

  Future<void> updateSettings(ModelDownloaderSetting setting) async {
    await (await ensureSettingApi()).updateModelDownloaderSettings(setting);
    await _invalidate();
  }
}
