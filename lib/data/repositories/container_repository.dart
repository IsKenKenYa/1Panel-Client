import 'package:onepanel_client/api/v2/compose_v2.dart';
import 'package:onepanel_client/api/v2/container_v2.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/core/network/network_exceptions.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/container_models.dart';
import 'package:onepanel_client/data/models/docker_models.dart';
import 'package:onepanel_client/data/repositories/page_result_fallbacks.dart';

class ContainerRepository {
  ContainerRepository({
    ApiClientManager? clientManager,
    ContainerV2Api? api,
  })  : _clientManager = clientManager ?? ApiClientManager.instance,
        _api = api;

  final ApiClientManager _clientManager;
  ContainerV2Api? _api;
  ComposeV2Api? _composeApi;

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
  }) async {
    final api = await _ensureComposeApi();
    final response = await api.listComposes(page: page, pageSize: pageSize);
    return response.data ?? emptyPageResult<ComposeProject>();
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
    return response.data;
  }

  /// 容器镜像列表（原始映射，供原生通道整形）。
  Future<List<Map<String, dynamic>>> listContainerImages() async {
    final api = await ensureApi();
    final response = await api.getAllImages();
    return response.data ?? const <Map<String, dynamic>>[];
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
  }) async {
    final api = await ensureApi();
    final response = await api.searchNetworks(
      SearchWithPage(page: page, pageSize: pageSize, info: info),
    );
    return response.data ?? emptyPageResult<Map<String, dynamic>>();
  }

  /// 容器存储卷列表（分页）。
  Future<PageResult<Map<String, dynamic>>> searchContainerVolumes({
    int page = 1,
    int pageSize = 50,
    String? info,
  }) async {
    final api = await ensureApi();
    final response = await api.searchVolumes(
      SearchWithPage(page: page, pageSize: pageSize, info: info),
    );
    return response.data ?? emptyPageResult<Map<String, dynamic>>();
  }

  /// 读取容器表单，保留上游未建模的字段。
  Future<Map<String, dynamic>> loadContainerForm(String name) async {
    final api = await ensureApi();
    final response = await api.getContainerForm(name);
    return response.data?.toJson() ?? const <String, dynamic>{};
  }

  /// 以表单字段创建容器。表单里未建模的可选项经 `ContainerOperate.extra` 透传。
  Future<void> createContainerFromForm(Map<String, dynamic> payload) async {
    final api = await ensureApi();
    await api.createContainer(ContainerOperate.fromJson(payload));
  }

  /// 以表单字段更新容器。
  Future<void> updateContainerFromForm(Map<String, dynamic> payload) async {
    final api = await ensureApi();
    await api.updateContainer(ContainerOperate.fromJson(payload));
  }

  Future<void> tagImage(ImageTag request) async {
    final api = await ensureApi();
    await api.tagImage(request);
  }

  Future<void> saveImage(ImageSave request) async {
    final api = await ensureApi();
    await api.saveImage(request);
  }

  Future<void> loadImage(ImageLoad request) async {
    final api = await ensureApi();
    await api.loadImage(request);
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
    SearchWithPage request,
  ) async {
    final api = await ensureApi();
    return (await api.searchContainerRepos(request)).data ??
        emptyPageResult<ContainerRepo>();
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
