import 'dart:convert';

import 'package:onepanel_client/api/v2/compose_v2.dart';
import 'package:onepanel_client/api/v2/container_v2.dart';
import 'package:onepanel_client/core/cache/read_query_cache.dart';
import 'package:onepanel_client/core/cache/read_query_scope.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/core/network/network_exceptions.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/container_models.dart';
import 'package:onepanel_client/data/models/docker_models.dart';
import 'package:onepanel_client/data/repositories/page_result_fallbacks.dart';

/// 容器模块的数据来源：容器、镜像、网络、卷、仓库与编排项目。
///
/// 配置类只读查询按服务器标识与参数缓存；写操作成功后按前缀失效本模块缓存。
class ContainerRepository {
  ContainerRepository({
    ApiClientManager? clientManager,
    ContainerV2Api? api,
    ReadQueryCache? cache,
  })  : _clientManager = clientManager ?? ApiClientManager.instance,
        _api = api,
        _cache = cache ?? ReadQueryCache.instance;

  final ApiClientManager _clientManager;
  final ReadQueryCache _cache;
  ContainerV2Api? _api;
  ComposeV2Api? _composeApi;

  String _key(String serverKey, String resource) =>
      readQueryKey(serverKey, 'containers', resource);

  Future<void> _invalidate() async {
    _cache.invalidatePrefix(_key(await readQueryServerKey(), ''));
  }

  /// 取容器客户端。未配置服务器时 [ApiClientManager] 抛出
  /// [NoServerConfiguredException]，调用方按类型处理即可。
  Future<ContainerV2Api> ensureApi() async {
    return _api ??= await _clientManager.getContainerApi();
  }

  /// Compose 项目管理接口与容器操作分属两个 API 模块，这里单独缓存客户端。
  Future<ComposeV2Api> _ensureComposeApi() async {
    return _composeApi ??= await _clientManager.getComposeApi();
  }

  /// 列出 Compose 项目（分页），供容器总览统计项目数量。
  Future<PageResult<ComposeProject>> listComposeProjectsPage({
    int page = 1,
    int pageSize = 100,
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<PageResult<ComposeProject>>(
      key: _key(
        serverKey,
        'composePage|${jsonEncode(<String, int>{'page': page, 'pageSize': pageSize})}',
      ),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async {
        final api = await _ensureComposeApi();
        final response =
            await api.listComposes(page: page, pageSize: pageSize);
        return response.data ?? emptyPageResult<ComposeProject>();
      },
    );
  }

  /// 新建 Compose 项目。
  ///
  /// 容器模块的「新建 Compose」入口最终也落在编排客户端的同一个端点上，所以经
  /// 仓库统一取 `ComposeV2Api`，容器客户端不再重复实现该端点。
  Future<ComposeProject?> createComposeProject(
    ContainerComposeCreate request,
  ) async {
    final api = await _ensureComposeApi();
    final response = await api.createCompose(request);
    await _invalidate();
    return response.data;
  }

  /// 容器镜像列表（原始映射，供原生通道整形）。
  Future<List<Map<String, dynamic>>> listContainerImages({
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<Map<String, dynamic>>>(
      key: _key(serverKey, 'images'),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async {
        final api = await ensureApi();
        final response = await api.getAllImages();
        return response.data ?? const <Map<String, dynamic>>[];
      },
    );
  }

  /// 推送镜像到仓库。
  Future<void> pushImage(ImagePush request) async {
    final api = await ensureApi();
    await api.pushImage(request);
  }

  /// 容器网络列表（分页）。
  Future<PageResult<Map<String, dynamic>>> searchContainerNetworks({
    int page = 1,
    int pageSize = 50,
    String? info,
    bool forceRefresh = false,
  }) async {
    final request = SearchWithPage(page: page, pageSize: pageSize, info: info);
    final serverKey = await readQueryServerKey();
    return _cache.run<PageResult<Map<String, dynamic>>>(
      key: _key(serverKey, 'networks|${jsonEncode(request.toJson())}'),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async {
        final api = await ensureApi();
        final response = await api.searchNetworks(request);
        return response.data ?? emptyPageResult<Map<String, dynamic>>();
      },
    );
  }

  /// 容器存储卷列表（分页）。
  Future<PageResult<Map<String, dynamic>>> searchContainerVolumes({
    int page = 1,
    int pageSize = 50,
    String? info,
    bool forceRefresh = false,
  }) async {
    final request = SearchWithPage(page: page, pageSize: pageSize, info: info);
    final serverKey = await readQueryServerKey();
    return _cache.run<PageResult<Map<String, dynamic>>>(
      key: _key(serverKey, 'volumes|${jsonEncode(request.toJson())}'),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async {
        final api = await ensureApi();
        final response = await api.searchVolumes(request);
        return response.data ?? emptyPageResult<Map<String, dynamic>>();
      },
    );
  }

  /// 读取容器表单，保留上游未建模的字段。
  Future<Map<String, dynamic>> loadContainerForm(
    String name, {
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<Map<String, dynamic>>(
      key: _key(serverKey, 'form|$name'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async {
        final api = await ensureApi();
        final response = await api.getContainerForm(name);
        return response.data?.toJson() ?? const <String, dynamic>{};
      },
    );
  }

  /// 以表单字段创建容器。表单里未建模的可选项经 `ContainerOperate.extra` 透传。
  Future<void> createContainerFromForm(Map<String, dynamic> payload) async {
    final api = await ensureApi();
    await api.createContainer(ContainerOperate.fromJson(payload));
    await _invalidate();
  }

  /// 以表单字段更新容器。
  Future<void> updateContainerFromForm(Map<String, dynamic> payload) async {
    final api = await ensureApi();
    await api.updateContainer(ContainerOperate.fromJson(payload));
    await _invalidate();
  }

  Future<void> tagImage(ImageTag request) async {
    final api = await ensureApi();
    await api.tagImage(request);
    await _invalidate();
  }

  Future<void> saveImage(ImageSave request) async {
    final api = await ensureApi();
    await api.saveImage(request);
  }

  Future<void> loadImage(ImageLoad request) async {
    final api = await ensureApi();
    await api.loadImage(request);
    await _invalidate();
  }

  /// 查看容器或 Compose 项目内容（上游 `/containers/inspect` 返回文本）。
  Future<String> inspectContainerContent(InspectReq request) async {
    final api = await ensureApi();
    final response = await api.inspectContainer(request);
    return response.data ?? '';
  }

  /// 订阅容器日志流。服务端以 SSE 帧推送，取消经取消令牌传到网络层。
  Stream<String> streamContainerLogs(
    String containerName, {
    String? since,
    String? tail,
    bool follow = true,
    bool timestamps = false,
  }) async* {
    final api = await _clientManager.getContainerLogStreamApi();
    yield* api.streamContainerLogs(
      container: containerName,
      since: since,
      tail: tail,
      follow: follow,
      timestamps: timestamps,
    );
  }

  /// 更新 Daemon 配置。
  Future<void> updateDaemonJson(Map<String, dynamic> request) async {
    final api = await ensureApi();
    await api.updateDaemonJson(request);
  }

  Future<void> updateIpv6Option(Ipv6Option request) async {
    final api = await ensureApi();
    await api.updateIpv6Option(request);
  }

  Future<void> updateLogOption(LogOption request) async {
    final api = await ensureApi();
    await api.updateLogOption(request);
  }

  Future<ContainerResourceLimit> loadResourceLimit() async {
    final api = await ensureApi();
    return (await api.getResourceLimit()).data ??
        const ContainerResourceLimit();
  }

  Future<PageResult<ContainerRepo>> searchContainerRepos(
    SearchWithPage request, {
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<PageResult<ContainerRepo>>(
      key: _key(serverKey, 'repos|${jsonEncode(request.toJson())}'),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async {
        final api = await ensureApi();
        return (await api.searchContainerRepos(request)).data ??
            emptyPageResult<ContainerRepo>();
      },
    );
  }

  Future<Map<String, dynamic>> loadRepoStatus(int id) async {
    final api = await ensureApi();
    return (await api.getRepoStatus(OperateByID(id: id))).data ??
        const <String, dynamic>{};
  }

  Future<void> batchCreateTemplates(ComposeTemplateBatch request) async {
    final api = await ensureApi();
    await api.batchCreateTemplates(request);
  }

  void resetForServerChange() {
    _api = null;
    _composeApi = null;
  }
}
