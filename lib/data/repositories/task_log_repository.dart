import 'package:onepanel_client/api/v2/task_log_v2.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/file/file_read_by_line.dart';
import 'package:onepanel_client/data/repositories/page_result_fallbacks.dart';
import 'package:onepanel_client/data/models/task_log_models.dart';

class TaskLogRepository {
  TaskLogRepository({
    ApiClientManager? clientManager,
    TaskLogV2Api? api,
  })  : _clientManager = clientManager ?? ApiClientManager.instance,
        _api = api;

  final ApiClientManager _clientManager;
  TaskLogV2Api? _api;

  Future<TaskLogV2Api> _ensureApi() async {
    return _api ??= await _clientManager.getTaskLogApi();
  }

  Future<PageResult<TaskLog>> searchTaskLogs(TaskLogSearch request) async {
    final api = await _ensureApi();
    final response = await api.searchTaskLogs(request);
    return response.data ?? emptyPageResult<TaskLog>();
  }

  Future<int> loadExecutingTaskCount() async {
    final api = await _ensureApi();
    final response = await api.getExecutingTaskCount();
    return response.data ?? 0;
  }

  Future<FileReadByLineResponse> readTaskLog(TaskLogReadRequest request) async {
    final api = await _ensureApi();
    final response = await api.readTaskLog(request);
    return response.data ?? const FileReadByLineResponse();
  }
}
