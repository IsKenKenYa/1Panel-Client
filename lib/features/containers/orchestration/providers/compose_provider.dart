import 'package:onepanel_client/core/services/orchestration/orchestration_service.dart';
import 'package:onepanel_client/data/models/container_models.dart';
import 'package:onepanel_client/data/models/docker_models.dart';
import 'package:onepanel_client/data/models/paged_query.dart';
import 'orchestration_provider_base.dart';

class ComposeProvider extends OrchestrationProviderBase {
  ComposeProvider({OrchestrationService? service})
      : _service = service ?? OrchestrationService();

  final OrchestrationService _service;

  List<ComposeProject> _composes = [];
  int _loadRequestId = 0;

  List<ComposeProject> get composes => _composes;

  Future<void> onServerChanged({bool reload = false}) async {
    _composes = [];
    resetStateForServer();
    if (reload) {
      await loadComposes();
    }
  }

  /// 列表加载带请求序号，慢返回的旧请求不能覆盖新请求的结果。
  Future<void> loadComposes({
    int page = 1,
    int pageSize = PagedQuery.defaultPageSize,
  }) async {
    final requestId = ++_loadRequestId;
    beginLoad();

    try {
      final loaded =
          await _service.loadComposes(page: page, pageSize: pageSize);
      if (requestId != _loadRequestId) {
        return;
      }
      _composes = loaded;
    } catch (e) {
      if (requestId != _loadRequestId) {
        return;
      }
      setLoadError(e);
    } finally {
      if (requestId == _loadRequestId) {
        finishLoad();
      }
    }
  }

  Future<bool> createCompose(ContainerComposeCreate compose) {
    return runMutation(
      action: () => _service.createCompose(compose),
      reload: loadComposes,
    );
  }

  Future<bool> upCompose(ComposeProject compose) {
    return _operateCompose(compose, _service.upCompose);
  }

  Future<bool> downCompose(ComposeProject compose) {
    return _operateCompose(compose, _service.downCompose);
  }

  Future<bool> startCompose(ComposeProject compose) {
    return _operateCompose(compose, _service.startCompose);
  }

  Future<bool> stopCompose(ComposeProject compose) {
    return _operateCompose(compose, _service.stopCompose);
  }

  Future<bool> restartCompose(ComposeProject compose) {
    return _operateCompose(compose, _service.restartCompose);
  }

  Future<bool> pinCompose(ComposeProject compose, {required bool pinned}) {
    return runMutation(
      action: () => _service.pinCompose(compose.name, pinned: pinned),
      reload: loadComposes,
    );
  }

  Future<bool> deleteCompose(
    ComposeProject compose, {
    bool force = false,
    bool withFile = false,
  }) {
    return runMutation(
      action: () =>
          _service.deleteCompose(compose, force: force, withFile: withFile),
      reload: loadComposes,
    );
  }

  Future<bool> _operateCompose(
    ComposeProject compose,
    Future<void> Function(ComposeProject compose) operation,
  ) {
    return runMutation(
      action: () => operation(compose),
      reload: loadComposes,
    );
  }

  Future<bool> updateCompose(ContainerComposeUpdateRequest request) {
    return runMutation(
      action: () => _service.updateCompose(request),
      reload: loadComposes,
      showLoading: false,
    );
  }

  Future<bool> testCompose(ContainerComposeCreate request) {
    return runMutation(
      action: () => _service.testCompose(request),
      showLoading: false,
    );
  }

  Future<bool> cleanComposeLog(ContainerComposeLogCleanRequest request) {
    return runMutation(
      action: () => _service.cleanComposeLog(request),
      showLoading: false,
    );
  }
}
