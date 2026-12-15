import 'package:onepanel_client/data/models/toolbox_models.dart';
import 'package:onepanel_client/data/repositories/toolbox_repository.dart';

/// 系统清理快照：一次 `/toolbox/scan` 返回的六类清理树。
class ToolboxSystemSnapshot {
  const ToolboxSystemSnapshot({required this.cleanData});

  final CleanData cleanData;
}

/// 系统清理与系统扫描的业务服务。
class ToolboxSystemService {
  ToolboxSystemService({ToolboxRepository? repository})
      : _repository = repository ?? ToolboxRepository();

  final ToolboxRepository _repository;

  Future<ToolboxSystemSnapshot> loadSnapshot() async {
    return ToolboxSystemSnapshot(cleanData: await _repository.scanSystem());
  }

  Future<void> clean(List<Clean> items) {
    return _repository.cleanSystem(items);
  }

  Future<CleanData> scan() {
    return _repository.scanSystem();
  }
}
