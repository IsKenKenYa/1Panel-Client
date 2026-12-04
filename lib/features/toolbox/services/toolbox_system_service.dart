import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/toolbox_models.dart';
import 'package:onepanel_client/data/repositories/toolbox_repository.dart';

/// 系统清理快照：可清理项、树形结构与历史记录。
class ToolboxSystemSnapshot {
  const ToolboxSystemSnapshot({
    required this.cleanData,
    required this.cleanTree,
    required this.cleanLogs,
  });

  final List<CleanData> cleanData;
  final List<CleanTree> cleanTree;
  final PageResult<CleanLog> cleanLogs;
}

/// 系统清理与系统扫描的业务服务。
class ToolboxSystemService {
  ToolboxSystemService({ToolboxRepository? repository})
      : _repository = repository ?? ToolboxRepository();

  final ToolboxRepository _repository;

  Future<ToolboxSystemSnapshot> loadSnapshot() async {
    final results = await Future.wait<dynamic>(<Future<dynamic>>[
      _repository.getCleanData(),
      _repository.getCleanTree(),
      _repository.getCleanLogs(const PageRequest(page: 1, pageSize: 20)),
    ]);
    return ToolboxSystemSnapshot(
      cleanData: results[0] as List<CleanData>,
      cleanTree: results[1] as List<CleanTree>,
      cleanLogs: results[2] as PageResult<CleanLog>,
    );
  }

  Future<PageResult<CleanLog>> loadLogs(PageRequest request) {
    return _repository.getCleanLogs(request);
  }

  Future<void> clean(List<String> paths) {
    return _repository.cleanSystem(<Clean>[Clean(cleanData: paths)]);
  }

  Future<void> scan() {
    return _repository.scanSystem();
  }
}
