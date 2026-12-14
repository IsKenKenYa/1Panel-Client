import '../../api/v2/vm_v2.dart';
import '../../core/services/base_component.dart';
import '../../data/models/common_models.dart';
import '../../data/models/vm/vm_models.dart';
import '../../data/models/vm/vm_resource_models.dart';
import '../../data/repositories/vm_repository.dart';

/// 虚拟机业务服务。
///
/// 经 [VMRepository] 读写数据，并承担三处加工：异步任务句柄归一、ISO 导入记录
/// id 校验、消费者视图侧的图形控制台地址拼装。
class VMService extends BaseComponent {
  VMService({
    VMRepository? repository,
    VMV2Api? api,
    super.clientManager,
  }) : _repository = repository ??
            VMRepository(
              clientManager: clientManager,
              api: api,
            );

  final VMRepository _repository;

  void resetForServerChange() {
    _repository.resetForServerChange();
  }

  /// 任务句柄缺失时就地判定失败：异步操作没有 taskID 无法追踪结果。
  ///
  /// 上游 `dto.VMTaskResp` 的 taskID 是值类型字符串，服务端一定返回该键，
  /// 但排队失败等场景可能回空串，空串同样无法追踪，按失败处理。
  static VMTaskResp _requireTaskResp(VMTaskResp? data, String operation) {
    if (data == null || data.taskID.isEmpty) {
      throw StateError('服务端未返回$operation的任务编号');
    }
    return data;
  }

  // ==================== 环境 ====================

  Future<VMEnvironment> checkEnvironment({bool forceRefresh = false}) {
    return runGuarded(() async {
      final data = await _repository.getVMEnvironment(
        forceRefresh: forceRefresh,
      );
      if (data == null) {
        throw StateError('服务端未返回虚拟机环境检测结果');
      }
      return data;
    });
  }

  Future<void> enableEnvironment() {
    return runGuarded(() async {
      await _repository.enableVMEnvironment();
    });
  }

  // ==================== 实例 ====================

  Future<VMSearchResult> searchVMs({
    String? info,
    int page = 1,
    int pageSize = 100,
    bool forceRefresh = false,
  }) {
    return runGuarded(() async {
      final data = await _repository.searchVMs(
        SearchWithPage(
          info: info,
          page: page,
          pageSize: pageSize,
        ),
        forceRefresh: forceRefresh,
      );
      if (data == null) {
        throw StateError('服务端未返回虚拟机列表');
      }
      return data;
    });
  }

  Future<void> syncVMs() {
    return runGuarded(() async {
      await _repository.syncVMs();
    });
  }

  Future<VMItem> getVMInfo(
    String name, {
    bool checkDisks = false,
    bool forceRefresh = false,
  }) {
    return runGuarded(() async {
      final data = await _repository.getVMInfo(
        VMInfoReq(name: name, checkDisks: checkDisks),
        forceRefresh: forceRefresh,
      );
      if (data == null) {
        throw StateError('服务端未返回虚拟机 $name 的详情');
      }
      return data;
    });
  }

  Future<VMHealthCheckResult> healthCheck(String name) {
    return runGuarded(() async {
      final data =
          await _repository.healthCheckVM(OperationWithName(name: name));
      if (data == null) {
        throw StateError('服务端未返回虚拟机 $name 的健康检查结果');
      }
      return data;
    });
  }

  Future<VMStats> getVMStats(String name, {bool forceRefresh = false}) {
    return runGuarded(() async {
      final data = await _repository.getVMStats(
        OperationWithName(name: name),
        forceRefresh: forceRefresh,
      );
      if (data == null) {
        throw StateError('服务端未返回虚拟机 $name 的实时统计');
      }
      return data;
    });
  }

  Future<VMTaskResp> createVM(VMCreate request) {
    return runGuarded(() async {
      return _requireTaskResp(await _repository.createVM(request), '创建虚拟机');
    });
  }

  Future<VMTaskResp> updateVM(VMUpdate request) {
    return runGuarded(() async {
      return _requireTaskResp(await _repository.updateVM(request), '更新虚拟机');
    });
  }

  Future<void> operateVM(String name, String operate) {
    return runGuarded(() async {
      await _repository.operateVM(
        VMOperate(name: name, operate: operate),
      );
    });
  }

  Future<VMTaskResp> deleteVM(int id, {bool force = false}) {
    return runGuarded(() async {
      return _requireTaskResp(
        await _repository.deleteVM(VMDelete(id: id, force: force)),
        '删除虚拟机',
      );
    });
  }

  Future<VMTaskResp> resizeDisk({
    required String name,
    required String target,
    required int sizeGiB,
  }) {
    return runGuarded(() async {
      return _requireTaskResp(
        await _repository.resizeVMDisk(
          VMDiskResize(name: name, target: target, sizeGiB: sizeGiB),
        ),
        '扩容磁盘',
      );
    });
  }

  Future<VMTaskResp> renameVM(String name, String newName) {
    return runGuarded(() async {
      return _requireTaskResp(
        await _repository.renameVM(VMRename(name: name, newName: newName)),
        '重命名虚拟机',
      );
    });
  }

  /// 加载图形控制台信息。
  Future<VMGraphics> getConsole(String name, {bool forceRefresh = false}) {
    return runGuarded(() async {
      final data = await _repository.getVMConsole(
        OperationWithName(name: name),
        forceRefresh: forceRefresh,
      );
      if (data == null) {
        throw StateError('服务端未返回虚拟机 $name 的控制台信息');
      }
      return data;
    });
  }

  /// 组装面板网页端 VNC 控制台地址。
  ///
  /// 服务端 `GET /vms/console/ws` 为 WebSocket 升级端点，需要面板认证请求头；
  /// 客户端不实现 RFB 渲染，用面板自身的网页控制台承载。
  /// 返回 [VMGraphics.url] 已给出时优先使用该地址，否则由 [baseUrl] 拼装。
  Future<String> buildConsoleUrl({
    required String name,
    required String baseUrl,
  }) {
    return runGuarded(() async {
      final graphics =
          await _repository.getVMConsole(OperationWithName(name: name));
      if (graphics == null) {
        throw StateError('服务端未返回虚拟机 $name 的控制台信息');
      }
      final explicit = graphics.url;
      if (explicit != null && explicit.isNotEmpty) {
        return explicit;
      }
      return composeConsoleUrl(baseUrl: baseUrl, name: name);
    });
  }

  /// 由面板地址拼装控制台网页路径。
  ///
  /// 面板的 VNC 控制台页位于 `/vm/list`，查询参数 `name` 选中目标虚拟机。
  static String composeConsoleUrl({
    required String baseUrl,
    required String name,
  }) {
    final base = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final query = Uri(queryParameters: <String, String>{'name': name}).query;
    return '$base/vm/list?$query';
  }

  // ==================== 模板 ====================

  Future<List<VMTemplateItem>> listTemplates({bool forceRefresh = false}) {
    return runGuarded(() async {
      final data = await _repository.listVMTemplates(
        forceRefresh: forceRefresh,
      );
      return data ?? const <VMTemplateItem>[];
    });
  }

  Future<VMTaskResp> createTemplate(VMTemplateCreate request) {
    return runGuarded(() async {
      return _requireTaskResp(
        await _repository.createVMTemplate(request),
        '创建模板',
      );
    });
  }

  Future<VMTaskResp> deleteTemplate(int id, {bool deleteDisk = false}) {
    return runGuarded(() async {
      return _requireTaskResp(
        await _repository.deleteVMTemplate(
          VMTemplateDelete(id: id, deleteDisk: deleteDisk),
        ),
        '删除模板',
      );
    });
  }

  // ==================== 快照 ====================

  Future<List<VMSnapshotItem>> listSnapshots(
    String name, {
    bool forceRefresh = false,
  }) {
    return runGuarded(() async {
      final data = await _repository.listVMSnapshots(
        OperationWithName(name: name),
        forceRefresh: forceRefresh,
      );
      return data ?? const <VMSnapshotItem>[];
    });
  }

  Future<VMTaskResp> createSnapshot(VMSnapshotReq request) {
    return runGuarded(() async {
      return _requireTaskResp(
        await _repository.createVMSnapshot(request),
        '创建快照',
      );
    });
  }

  Future<VMTaskResp> recoverSnapshot(VMSnapshotReq request) {
    return runGuarded(() async {
      return _requireTaskResp(
        await _repository.recoverVMSnapshot(request),
        '恢复快照',
      );
    });
  }

  Future<VMTaskResp> deleteSnapshot(VMSnapshotReq request) {
    return runGuarded(() async {
      return _requireTaskResp(
        await _repository.deleteVMSnapshot(request),
        '删除快照',
      );
    });
  }

  // ==================== ISO ====================

  Future<List<VMIsoItem>> listIso({bool forceRefresh = false}) {
    return runGuarded(() async {
      final data = await _repository.listVMIso(forceRefresh: forceRefresh);
      return data ?? const <VMIsoItem>[];
    });
  }

  /// 按关键字分页搜索 ISO 记录。
  Future<PageResult<VMIsoItem>> searchIso({
    String? keyword,
    int page = 1,
    int pageSize = 20,
    bool forceRefresh = false,
  }) {
    return runGuarded(() async {
      final data = await _repository.searchVMIso(
        SearchWithPage(
          info: keyword,
          page: page,
          pageSize: pageSize,
        ),
        forceRefresh: forceRefresh,
      );
      return data ??
          const PageResult<VMIsoItem>(
            items: <VMIsoItem>[],
            total: 0,
            page: 1,
            pageSize: 20,
            totalPages: 0,
          );
    });
  }

  Future<void> createIso(VMIsoCreate request) {
    return runGuarded(() async {
      await _repository.createVMIso(request);
    });
  }

  Future<void> updateIso(VMIsoUpdate request) {
    return runGuarded(() async {
      await _repository.updateVMIso(request);
    });
  }

  Future<void> deleteIso(int id, {bool deleteFile = false}) {
    return runGuarded(() async {
      await _repository.deleteVMIso(
        VMIsoDelete(id: id, deleteFile: deleteFile),
      );
    });
  }

  /// 启动 ISO 导入，返回导入记录 id。
  ///
  /// 服务端在 `data.id` 缺失时客户端无法追踪进度，就地判定失败。
  Future<int> startIsoImport(VMIsoImportStart request) {
    return runGuarded(() async {
      final id = await _repository.startVMIsoImport(request);
      if (id <= 0) {
        throw StateError('服务端未返回 ISO 导入记录 id');
      }
      return id;
    });
  }

  Future<void> updateIsoImport(VMIsoImportUpdate request) {
    return runGuarded(() async {
      await _repository.updateVMIsoImport(request);
    });
  }

  // ==================== 网络 ====================

  Future<List<VMNetworkItem>> listNetworks({bool forceRefresh = false}) {
    return runGuarded(() async {
      final data = await _repository.listVMNetworks(forceRefresh: forceRefresh);
      return data ?? const <VMNetworkItem>[];
    });
  }

  Future<List<VMNetworkBridgeItem>> listNetworkBridges({
    bool forceRefresh = false,
  }) {
    return runGuarded(() async {
      final data = await _repository.listVMNetworkBridges(
        forceRefresh: forceRefresh,
      );
      return data ?? const <VMNetworkBridgeItem>[];
    });
  }

  Future<List<VMNetworkInterfaceItem>> listNetworkInterfaces({
    bool forceRefresh = false,
  }) {
    return runGuarded(() async {
      final data = await _repository.listVMNetworkInterfaces(
        forceRefresh: forceRefresh,
      );
      return data ?? const <VMNetworkInterfaceItem>[];
    });
  }

  Future<void> createNetwork(VMNetworkCreate request) {
    return runGuarded(() async {
      await _repository.createVMNetwork(request);
    });
  }

  Future<void> updateNetwork(VMNetworkUpdate request) {
    return runGuarded(() async {
      await _repository.updateVMNetwork(request);
    });
  }

  Future<void> deleteNetwork(int id) {
    return runGuarded(() async {
      await _repository.deleteVMNetwork(VMResourceDelete(id: id));
    });
  }

  // ==================== 存储池 ====================

  Future<List<VMStorageItem>> listStorages({bool forceRefresh = false}) {
    return runGuarded(() async {
      final data = await _repository.listVMStorages(
        forceRefresh: forceRefresh,
      );
      return data ?? const <VMStorageItem>[];
    });
  }

  Future<void> createStorage(VMStorageCreate request) {
    return runGuarded(() async {
      await _repository.createVMStorage(request);
    });
  }

  Future<void> updateStorage(VMStorageUpdate request) {
    return runGuarded(() async {
      await _repository.updateVMStorage(request);
    });
  }

  Future<void> deleteStorage(int id) {
    return runGuarded(() async {
      await _repository.deleteVMStorage(VMResourceDelete(id: id));
    });
  }

  // ==================== 孤儿数据 ====================

  Future<List<VMOrphanItem>> scanOrphans() {
    return runGuarded(() async {
      final data = await _repository.scanVMOrphans();
      return data ?? const <VMOrphanItem>[];
    });
  }

  Future<List<VMOrphanItem>> cleanOrphans(List<VMOrphanItem> items) {
    return runGuarded(() async {
      final data =
          await _repository.cleanVMOrphans(VMOrphanClean(items: items));
      return data ?? const <VMOrphanItem>[];
    });
  }
}
