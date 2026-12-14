import 'package:onepanel_client/api/v2/vm_v2.dart';
import 'package:onepanel_client/core/cache/read_query_cache.dart';
import 'package:onepanel_client/core/cache/read_query_scope.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/core/network/network_exceptions.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/vm/vm_models.dart';
import 'package:onepanel_client/data/models/vm/vm_resource_models.dart';

/// 虚拟机模块的数据来源：环境、实例、控制台、模板、快照、ISO、网络、
/// 存储池与孤儿数据。
///
/// 只读查询按服务器标识与参数缓存；写操作成功后按前缀失效本模块缓存。
class VMRepository {
  VMRepository({
    ApiClientManager? clientManager,
    VMV2Api? api,
    ReadQueryCache? cache,
  })  : _clientManager = clientManager ?? ApiClientManager.instance,
        _api = api,
        _cache = cache ?? ReadQueryCache.instance;

  final ApiClientManager _clientManager;
  final ReadQueryCache _cache;
  VMV2Api? _api;

  /// 取虚拟机客户端。未配置服务器时 [ApiClientManager] 抛出
  /// [NoServerConfiguredException]，调用方按类型处理即可。
  Future<VMV2Api> ensureApi() async {
    return _api ??= await _clientManager.getVMApi();
  }

  void resetForServerChange() {
    _api = null;
  }

  String _key(String serverKey, String resource) =>
      readQueryKey(serverKey, 'vm', resource);

  Future<void> _invalidate() async {
    _cache.invalidatePrefix(_key(await readQueryServerKey(), ''));
  }

  // ==================== 环境 ====================

  Future<VMEnvironment?> getVMEnvironment({bool forceRefresh = false}) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<VMEnvironment?>(
      key: _key(serverKey, 'environment'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async {
        final response = await (await ensureApi()).getVMEnvironment();
        return response.data;
      },
    );
  }

  Future<void> enableVMEnvironment() async {
    await (await ensureApi()).enableVMEnvironment();
    await _invalidate();
  }

  // ==================== 虚拟机实例 ====================

  Future<VMSearchResult?> searchVMs(
    SearchWithPage request, {
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<VMSearchResult?>(
      key: _key(
        serverKey,
        'search|${request.info ?? ''}|${request.page}|${request.pageSize}',
      ),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async {
        final response = await (await ensureApi()).searchVMs(request);
        return response.data;
      },
    );
  }

  Future<void> syncVMs() async {
    await (await ensureApi()).syncVMs();
    await _invalidate();
  }

  Future<VMItem?> getVMInfo(
    VMInfoReq request, {
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<VMItem?>(
      key: _key(serverKey, 'info|${request.name}|${request.checkDisks}'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async {
        final response = await (await ensureApi()).getVMInfo(request);
        return response.data;
      },
    );
  }

  /// 健康检查由服务端现场执行，不走缓存。
  Future<VMHealthCheckResult?> healthCheckVM(OperationWithName request) async {
    final response = await (await ensureApi()).healthCheckVM(request);
    return response.data;
  }

  Future<VMStats?> getVMStats(
    OperationWithName request, {
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<VMStats?>(
      key: _key(serverKey, 'stats|${request.name}'),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async {
        final response = await (await ensureApi()).getVMStats(request);
        return response.data;
      },
    );
  }

  Future<VMTaskResp?> createVM(VMCreate request) async {
    final response = await (await ensureApi()).createVM(request);
    await _invalidate();
    return response.data;
  }

  Future<VMTaskResp?> updateVM(VMUpdate request) async {
    final response = await (await ensureApi()).updateVM(request);
    await _invalidate();
    return response.data;
  }

  Future<void> operateVM(VMOperate request) async {
    await (await ensureApi()).operateVM(request);
    await _invalidate();
  }

  Future<VMTaskResp?> deleteVM(VMDelete request) async {
    final response = await (await ensureApi()).deleteVM(request);
    await _invalidate();
    return response.data;
  }

  Future<VMTaskResp?> resizeVMDisk(VMDiskResize request) async {
    final response = await (await ensureApi()).resizeVMDisk(request);
    await _invalidate();
    return response.data;
  }

  Future<VMTaskResp?> renameVM(VMRename request) async {
    final response = await (await ensureApi()).renameVM(request);
    await _invalidate();
    return response.data;
  }

  Future<VMGraphics?> getVMConsole(
    OperationWithName request, {
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<VMGraphics?>(
      key: _key(serverKey, 'console|${request.name}'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async {
        final response = await (await ensureApi()).getVMConsole(request);
        return response.data;
      },
    );
  }

  // ==================== 模板 ====================

  Future<List<VMTemplateItem>?> listVMTemplates({
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<VMTemplateItem>?>(
      key: _key(serverKey, 'templates'),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async {
        final response = await (await ensureApi()).listVMTemplates();
        return response.data;
      },
    );
  }

  Future<VMTaskResp?> createVMTemplate(VMTemplateCreate request) async {
    final response = await (await ensureApi()).createVMTemplate(request);
    await _invalidate();
    return response.data;
  }

  Future<VMTaskResp?> deleteVMTemplate(VMTemplateDelete request) async {
    final response = await (await ensureApi()).deleteVMTemplate(request);
    await _invalidate();
    return response.data;
  }

  // ==================== 快照 ====================

  Future<List<VMSnapshotItem>?> listVMSnapshots(
    OperationWithName request, {
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<VMSnapshotItem>?>(
      key: _key(serverKey, 'snapshots|${request.name}'),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async {
        final response = await (await ensureApi()).listVMSnapshots(request);
        return response.data;
      },
    );
  }

  Future<VMTaskResp?> createVMSnapshot(VMSnapshotReq request) async {
    final response = await (await ensureApi()).createVMSnapshot(request);
    await _invalidate();
    return response.data;
  }

  Future<VMTaskResp?> recoverVMSnapshot(VMSnapshotReq request) async {
    final response = await (await ensureApi()).recoverVMSnapshot(request);
    await _invalidate();
    return response.data;
  }

  Future<VMTaskResp?> deleteVMSnapshot(VMSnapshotReq request) async {
    final response = await (await ensureApi()).deleteVMSnapshot(request);
    await _invalidate();
    return response.data;
  }

  // ==================== ISO ====================

  Future<List<VMIsoItem>?> listVMIso({bool forceRefresh = false}) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<VMIsoItem>?>(
      key: _key(serverKey, 'iso'),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async {
        final response = await (await ensureApi()).listVMIso();
        return response.data;
      },
    );
  }

  Future<PageResult<VMIsoItem>?> searchVMIso(
    SearchWithPage request, {
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<PageResult<VMIsoItem>?>(
      key: _key(
        serverKey,
        'isoSearch|${request.info ?? ''}|${request.page}|${request.pageSize}',
      ),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async {
        final response = await (await ensureApi()).searchVMIso(request);
        return response.data;
      },
    );
  }

  Future<void> createVMIso(VMIsoCreate request) async {
    await (await ensureApi()).createVMIso(request);
    await _invalidate();
  }

  Future<void> updateVMIso(VMIsoUpdate request) async {
    await (await ensureApi()).updateVMIso(request);
    await _invalidate();
  }

  Future<void> deleteVMIso(VMIsoDelete request) async {
    await (await ensureApi()).deleteVMIso(request);
    await _invalidate();
  }

  Future<int> startVMIsoImport(VMIsoImportStart request) async {
    final response = await (await ensureApi()).startVMIsoImport(request);
    await _invalidate();
    return response.data ?? 0;
  }

  Future<void> updateVMIsoImport(VMIsoImportUpdate request) async {
    await (await ensureApi()).updateVMIsoImport(request);
    await _invalidate();
  }

  // ==================== 网络 ====================

  Future<List<VMNetworkItem>?> listVMNetworks({
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<VMNetworkItem>?>(
      key: _key(serverKey, 'networks'),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async {
        final response = await (await ensureApi()).listVMNetworks();
        return response.data;
      },
    );
  }

  Future<List<VMNetworkBridgeItem>?> listVMNetworkBridges({
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<VMNetworkBridgeItem>?>(
      key: _key(serverKey, 'networkBridges'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async {
        final response = await (await ensureApi()).listVMNetworkBridges();
        return response.data;
      },
    );
  }

  Future<List<VMNetworkInterfaceItem>?> listVMNetworkInterfaces({
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<VMNetworkInterfaceItem>?>(
      key: _key(serverKey, 'networkInterfaces'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async {
        final response = await (await ensureApi()).listVMNetworkInterfaces();
        return response.data;
      },
    );
  }

  Future<void> createVMNetwork(VMNetworkCreate request) async {
    await (await ensureApi()).createVMNetwork(request);
    await _invalidate();
  }

  Future<void> updateVMNetwork(VMNetworkUpdate request) async {
    await (await ensureApi()).updateVMNetwork(request);
    await _invalidate();
  }

  Future<void> deleteVMNetwork(VMResourceDelete request) async {
    await (await ensureApi()).deleteVMNetwork(request);
    await _invalidate();
  }

  // ==================== 存储池 ====================

  Future<List<VMStorageItem>?> listVMStorages({
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<VMStorageItem>?>(
      key: _key(serverKey, 'storages'),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async {
        final response = await (await ensureApi()).listVMStorages();
        return response.data;
      },
    );
  }

  Future<void> createVMStorage(VMStorageCreate request) async {
    await (await ensureApi()).createVMStorage(request);
    await _invalidate();
  }

  Future<void> updateVMStorage(VMStorageUpdate request) async {
    await (await ensureApi()).updateVMStorage(request);
    await _invalidate();
  }

  Future<void> deleteVMStorage(VMResourceDelete request) async {
    await (await ensureApi()).deleteVMStorage(request);
    await _invalidate();
  }

  // ==================== 孤儿数据 ====================

  /// 孤儿数据由服务端现场扫描，不走缓存。
  Future<List<VMOrphanItem>?> scanVMOrphans() async {
    final response = await (await ensureApi()).scanVMOrphans();
    return response.data;
  }

  Future<List<VMOrphanItem>?> cleanVMOrphans(VMOrphanClean request) async {
    final response = await (await ensureApi()).cleanVMOrphans(request);
    await _invalidate();
    return response.data;
  }
}
