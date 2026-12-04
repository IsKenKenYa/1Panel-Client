import 'package:onepanel_client/data/models/toolbox_models.dart';
import 'package:onepanel_client/data/repositories/toolbox_repository.dart';

class ToolboxDeviceSnapshot {
  const ToolboxDeviceSnapshot({
    required this.baseInfo,
    required this.conf,
    required this.users,
    required this.zoneOptions,
  });

  final DeviceBaseInfo baseInfo;
  final Map<String, dynamic> conf;
  final List<String> users;
  final List<String> zoneOptions;
}

class ToolboxDeviceService {
  ToolboxDeviceService({ToolboxRepository? repository})
      : _repository = repository ?? ToolboxRepository();

  final ToolboxRepository _repository;

  Future<ToolboxDeviceSnapshot> loadSnapshot() async {
    final results = await Future.wait<dynamic>([
      _repository.getDeviceBaseInfo(),
      _repository.getDeviceConf(),
      _repository.getDeviceUsers(),
      _repository.getDeviceZoneOptions(),
    ]);

    return ToolboxDeviceSnapshot(
      baseInfo: results[0] as DeviceBaseInfo,
      conf: results[1] as Map<String, dynamic>,
      users: results[2] as List<String>,
      zoneOptions: results[3] as List<String>,
    );
  }

  /// 保存设备配置。
  ///
  /// 上游一次只接受一个键值对，且键名是全大写开头的固定集合，所以只提交与当前
  /// 值不同、且非空的项。[current] 为空时由服务自己取一次基础信息。
  Future<void> saveConfig({
    required String hostname,
    required String dns,
    required String ntp,
    DeviceBaseInfo? current,
  }) async {
    final base = current ?? await _repository.getDeviceBaseInfo();
    if (_isChanged(hostname, base.hostname)) {
      await _repository.updateDeviceHostname(hostname.trim());
    }
    final changes = <String, String>{
      if (_isChanged(dns, base.dns)) 'DNS': dns.trim(),
      if (_isChanged(ntp, base.ntp)) 'Ntp': ntp.trim(),
    };
    for (final entry in changes.entries) {
      await _repository.updateDeviceConf(
        DeviceConfUpdate(key: entry.key, value: entry.value),
      );
    }
  }

  /// 按配置文件原文保存设备配置。
  Future<void> saveConfigText(String conf) {
    return _repository.updateDeviceByConf(conf);
  }

  bool _isChanged(String value, String? currentValue) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return false;
    }
    return trimmed != (currentValue ?? '').trim();
  }

  Future<void> updatePassword({
    required String oldPassword,
    required String newPassword,
  }) {
    return _repository.updateDevicePassword(
      DevicePasswdUpdate(
        oldPasswd: oldPassword,
        newPasswd: newPassword,
      ),
    );
  }

  /// 提交一条交换分区设置。
  ///
  /// 上游按任务执行，请求体需要路径与大小（单位 MB），`size` 为 0 表示关闭并
  /// 移除该分区。任务标识由调用方生成，用于在面板的任务记录里定位。
  Future<void> updateSwap(SwapHelper request) {
    return _repository.updateDeviceSwap(request);
  }

  Future<void> verifyDns(String key, String value) async {
    await _repository.checkDns(key, value);
  }

  String readConfigValue(Map<String, dynamic> conf, List<String> keys) {
    for (final key in keys) {
      final value = conf[key];
      if (value == null) {
        continue;
      }
      final text = value.toString().trim();
      if (text.isNotEmpty) {
        return text;
      }
    }
    return '-';
  }
}
