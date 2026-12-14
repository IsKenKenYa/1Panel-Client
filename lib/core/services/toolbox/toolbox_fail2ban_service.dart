import 'package:onepanel_client/data/models/toolbox_models.dart';
import 'package:onepanel_client/data/repositories/toolbox_repository.dart';

class ToolboxFail2banSnapshot {
  const ToolboxFail2banSnapshot({
    required this.baseInfo,
    required this.configText,
    required this.records,
  });

  final Fail2banBaseInfo baseInfo;
  final String configText;
  final List<Fail2banRecord> records;
}

class ToolboxFail2banService {
  ToolboxFail2banService({String? serverId, ToolboxRepository? repository})
      : _repository = repository ?? ToolboxRepository(serverId: serverId);

  final ToolboxRepository _repository;

  Future<ToolboxFail2banSnapshot> loadSnapshot() async {
    final results = await Future.wait<dynamic>([
      _repository.getFail2banBaseInfo(),
      _repository.loadFail2banConf(),
      _repository.searchFail2banRecords(page: 1, pageSize: 20),
    ]);

    return ToolboxFail2banSnapshot(
      baseInfo: results[0] as Fail2banBaseInfo,
      configText: results[1] as String,
      records: results[2] as List<Fail2banRecord>,
    );
  }

  /// 保存 Fail2ban 配置。
  ///
  /// 上游一次只接受一个键值对，所以只提交与当前值不同的项；启用与停用另走
  /// `operate`。[current] 为空时由服务自己取一次基础信息。
  Future<void> saveConfig({
    required String bantime,
    required String findtime,
    required String maxretry,
    required String port,
    required bool isEnable,
    Fail2banBaseInfo? current,
  }) async {
    final base = current ?? await _repository.getFail2banBaseInfo();
    final changes = <String, String>{
      if (_isChanged(bantime, base.bantime)) 'bantime': bantime.trim(),
      if (_isChanged(findtime, base.findtime)) 'findtime': findtime.trim(),
      if (_isChanged(maxretry, base.maxretry)) 'maxretry': maxretry.trim(),
      if (_isChanged(port, base.port)) 'port': port.trim(),
    };
    for (final entry in changes.entries) {
      await _repository.updateFail2ban(
        Fail2banUpdate(key: entry.key, value: entry.value),
      );
    }
    final wasEnabled = base.isEnable ?? false;
    if (isEnable != wasEnabled) {
      await operate(isEnable ? 'enable' : 'disable');
    }
  }

  bool _isChanged(String value, String? currentValue) {
    final trimmed = value.trim();
    return trimmed.isNotEmpty && trimmed != (currentValue ?? '').trim();
  }

  Future<void> operate(String operation) {
    return _repository.operateFail2ban(operation);
  }

  Future<void> operateSshd({
    required String operate,
    List<String> ips = const <String>[],
  }) {
    return _repository.operateFail2banSshd(
      operate: operate,
      ips: ips,
    );
  }

  /// 按配置文件原文保存 Fail2ban 配置。
  Future<void> saveConfigText(String conf) {
    return _repository.updateFail2banByConf(conf);
  }
}
