import 'package:onepanel_client/data/models/toolbox_models.dart';
import 'package:onepanel_client/data/models/paged_query.dart';
import 'package:onepanel_client/data/repositories/toolbox_repository.dart';

class ToolboxClamSnapshot {
  const ToolboxClamSnapshot({
    required this.tasks,
    required this.records,
    required this.selectedTaskId,
  });

  final List<ClamBaseInfo> tasks;
  final List<ClamLogInfo> records;
  final int? selectedTaskId;
}

class ToolboxClamService {
  ToolboxClamService({String? serverId, ToolboxRepository? repository})
      : _repository = repository ?? ToolboxRepository(serverId: serverId);

  final ToolboxRepository _repository;

  Future<ToolboxClamSnapshot> loadSnapshot({
    int taskPage = 1,
    int taskPageSize = 20,
    int recordPage = 1,
    int recordPageSize = 20,
    int? selectedTaskId,
  }) async {
    var tasks = await _repository.searchClamTasks(
      page: taskPage,
      pageSize: taskPageSize,
    );
    if (tasks.isEmpty) {
      final fallback = await _repository.getClamBaseInfo();
      if (fallback.id != null ||
          (fallback.name != null && fallback.name!.isNotEmpty)) {
        tasks = [fallback];
      }
    }

    final taskId = selectedTaskId ?? (tasks.isNotEmpty ? tasks.first.id : null);
    final records = taskId == null
        ? const <ClamLogInfo>[]
        : await _repository.searchClamRecords(
            clamId: taskId,
            page: recordPage,
            pageSize: recordPageSize,
          );

    return ToolboxClamSnapshot(
      tasks: tasks,
      records: records,
      selectedTaskId: taskId,
    );
  }

  Future<List<ClamLogInfo>> loadRecords({
    required int clamId,
    int page = 1,
    int pageSize = PagedQuery.searchPageSize,
  }) {
    return _repository.searchClamRecords(
      clamId: clamId,
      page: page,
      pageSize: pageSize,
    );
  }

  Future<void> createTask(ClamCreate request) {
    return _repository.createClamTask(request);
  }

  Future<void> updateTask(ClamUpdate request) {
    return _repository.updateClamTask(request);
  }

  Future<void> deleteTasks({
    required List<int> ids,
    bool removeInfected = false,
  }) {
    return _repository.deleteClamTasks(
      ids: ids,
      removeInfected: removeInfected,
    );
  }

  Future<void> handleTask(int id) {
    return _repository.handleClam(id);
  }

  Future<void> operateService(String operation) {
    return _repository.operateClam(operation);
  }

  Future<void> cleanRecords(int taskId) {
    return _repository.cleanClamRecords(taskId);
  }

  Future<List<ClamFileInfo>> loadClamFileLines({
    required String name,
    String tail = '200',
  }) {
    return _repository.searchClamFileLines(name: name, tail: tail);
  }

  Future<void> saveClamFile({required String name, required String file}) {
    return _repository.updateClamFile(name: name, file: file);
  }

  /// 更新扫描状态：`id` 为任务标识，`status` 为目标状态。
  Future<void> updateStatus({required int id, required String status}) {
    return _repository.updateClamStatus(
      ClamUpdateStatus(id: id, status: status),
    );
  }
}
