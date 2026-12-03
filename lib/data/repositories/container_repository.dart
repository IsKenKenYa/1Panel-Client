import 'package:onepanel_client/api/v2/compose_v2.dart';
import 'package:onepanel_client/api/v2/container_v2.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/core/network/network_exceptions.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/docker_models.dart';

class ContainerRepository {
  ContainerRepository({
    ApiClientManager? clientManager,
    ContainerV2Api? api,
  })  : _clientManager = clientManager ?? ApiClientManager.instance,
        _api = api;

  final ApiClientManager _clientManager;
  ContainerV2Api? _api;
  ComposeV2Api? _composeApi;

  Future<ContainerV2Api> ensureApi() async {
    try {
      _api ??= await _clientManager.getContainerApi();
      return _api!;
    } catch (e) {
      if (e is StateError && e.message == 'No API config available') {
        throw const NetworkConnectionException('未配置服务器连接');
      }
      rethrow;
    }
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
    return response.data ?? PageResult<ComposeProject>(items: [], total: 0);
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

  void resetForServerChange() {
    _api = null;
    _composeApi = null;
  }
}
