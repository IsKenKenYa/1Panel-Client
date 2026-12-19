import 'package:dio/dio.dart';
import 'package:kenpanel_cache/read_query_cache.dart';
import 'package:onepanel_client/api/v2/ai_v2.dart';
import 'package:onepanel_client/core/cache/read_query_scope.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/data/models/ai_models.dart';
import 'package:onepanel_client/data/models/common_models.dart';

/// AI数据仓库类
class AIRepository {
  AIRepository({
    ApiClientManager? clientManager,
    ReadQueryCache? cache,
  })  : _clientManager = clientManager ?? ApiClientManager.instance,
        _cache = cache ?? ReadQueryCache.instance;

  final ApiClientManager _clientManager;
  final ReadQueryCache _cache;

  String _key(String serverKey, String resource) =>
      readQueryKey(serverKey, 'ai', resource);

  Future<void> _invalidate() async {
    _cache.invalidatePrefix(_key(await readQueryServerKey(), ''));
  }

  Future<AIV2Api> _getApi() => _clientManager.getAiApi();

  /// Public API accessor for direct API calls (R5 frontend alignment).
  Future<AIV2Api> getApi() => _getApi();

  /// 绑定域名
  ///
  /// 为AI服务绑定域名
  /// @param appInstallId 应用安装ID
  /// @param domain 域名
  /// @param ipList IP列表
  /// @param sslId SSL证书ID
  /// @param websiteId 网站ID
  /// @return 绑定结果
  Future<Response> bindDomain({
    required int appInstallID,
    required String domain,
    String? ipList,
    int? sslID,
    int? websiteID,
  }) async {
    final api = await _getApi();
    final request = OllamaBindDomain(
      appInstallID: appInstallID,
      domain: domain,
      ipList: ipList,
      sslID: sslID,
      websiteID: websiteID,
    );
    final result = await api.bindDomain(request);
    await _invalidate();
    return result;
  }

  /// 更新绑定域名
  ///
  /// 更新当前AI服务绑定的域名信息
  /// @param appInstallID 应用安装ID
  /// @param domain 域名
  /// @param ipList IP列表
  /// @param sslID SSL证书ID
  /// @param websiteID 网站ID
  /// @return 更新结果
  Future<Response> updateBindDomain({
    required int appInstallID,
    required String domain,
    String? ipList,
    int? sslID,
    int? websiteID,
  }) async {
    final api = await _getApi();
    final request = OllamaBindDomain(
      appInstallID: appInstallID,
      domain: domain,
      ipList: ipList,
      sslID: sslID,
      websiteID: websiteID,
    );
    final result = await api.updateBindDomain(request);
    await _invalidate();
    return result;
  }

  /// 获取绑定域名
  ///
  /// 获取当前AI服务绑定的域名信息
  /// @param appInstallID 应用安装ID
  /// @return 域名信息
  Future<OllamaBindDomainRes> getBindDomain({
    required int appInstallID,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<OllamaBindDomainRes>(
      key: _key(serverKey, 'bindDomain|$appInstallID'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await _getApi();
        final request = OllamaBindDomainReq(appInstallID: appInstallID);
        final response = await api.getBindDomain(request);
        return response.data!;
      },
    );
  }

  /// 加载GPU/XPU信息
  ///
  /// 获取系统中的GPU或XPU信息
  /// @return GPU/XPU信息列表
  Future<List<GpuInfo>> loadGpuInfo() async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<GpuInfo>>(
      key: _key(serverKey, 'gpuInfo'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await _getApi();
        final response = await api.loadGpuInfo();
        return response.data!;
      },
    );
  }

  /// 创建Ollama模型
  ///
  /// 创建一个新的Ollama模型
  /// @param name 模型名称
  /// @param taskID 任务ID
  /// @return 创建结果
  Future<Response> createOllamaModel({
    required String name,
    String? taskID,
  }) async {
    final api = await _getApi();
    final request = OllamaModelName(
      name: name,
      taskID: taskID,
    );
    final result = await api.createOllamaModel(request);
    await _invalidate();
    return result;
  }

  /// 关闭Ollama模型连接
  ///
  /// 关闭指定Ollama模型的连接
  /// @param name 模型名称
  /// @param taskID 任务ID
  /// @return 操作结果
  Future<Response> closeOllamaModel({
    required String name,
    String? taskID,
  }) async {
    final api = await _getApi();
    final request = OllamaModelName(
      name: name,
      taskID: taskID,
    );
    final result = await api.closeOllamaModel(request);
    await _invalidate();
    return result;
  }

  /// 删除Ollama模型
  ///
  /// 删除指定的Ollama模型
  /// @param ids 模型ID列表
  /// @param forceDelete 是否强制删除
  /// @return 删除结果
  Future<Response> deleteOllamaModel({
    required List<int> ids,
    bool forceDelete = false,
  }) async {
    final api = await _getApi();
    final request = ForceDelete(
      forceDelete: forceDelete,
      ids: ids,
    );
    final result = await api.deleteOllamaModel(request);
    await _invalidate();
    return result;
  }

  /// 加载Ollama模型
  ///
  /// 加载指定的Ollama模型
  /// @param name 模型名称
  /// @param taskID 任务ID
  /// @return 加载结果
  Future<String> loadOllamaModel({
    required String name,
    String? taskID,
  }) async {
    final api = await _getApi();
    final request = OllamaModelName(
      name: name,
      taskID: taskID,
    );
    final response = await api.loadOllamaModel(request);
    return response.data!;
  }

  /// 重新创建Ollama模型
  ///
  /// 重新创建指定的Ollama模型
  /// @param name 模型名称
  /// @param taskID 任务ID
  /// @return 创建结果
  Future<Response> recreateOllamaModel({
    required String name,
    String? taskID,
  }) async {
    final api = await _getApi();
    final request = OllamaModelName(
      name: name,
      taskID: taskID,
    );
    final result = await api.recreateOllamaModel(request);
    await _invalidate();
    return result;
  }

  /// 搜索Ollama模型
  ///
  /// 搜索Ollama模型列表
  /// @param page 页码
  /// @param pageSize 每页大小
  /// @param info 搜索信息
  /// @return 搜索结果
  Future<PageResult<OllamaModel>> searchOllamaModels({
    required int page,
    required int pageSize,
    String? info,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<PageResult<OllamaModel>>(
      key: _key(serverKey, 'models|$page|$pageSize|${info ?? ''}'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _getApi();
        final request = SearchWithPage(
          page: page,
          pageSize: pageSize,
          info: info,
        );
        final response = await api.searchOllamaModels(request);
        return response.data!;
      },
    );
  }

  /// 更新 Ollama 模型描述（1Panel v2.6.1）。
  Future<void> updateOllamaModelDescription(
    OllamaModelDescriptionUpdateReq request,
  ) async {
    final api = await _getApi();
    await api.updateOllamaModelDescription(request);
    await _invalidate();
  }

}
