import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/data/models/setting_models.dart';
import 'package:onepanel_client/features/settings/providers/settings_provider.dart';
import 'package:onepanel_client/core/services/settings/settings_service.dart';

class _FakeSettingsService extends SettingsService {
  int? lastPort;
  String? lastBindAddress;
  bool failUpdate = false;
  bool? lastFileHistoryEnable;
  int? lastFileHistoryMaxPerPath;
  int? lastFileHistoryDiskQuotaMB;
  SystemSettingInfo? settings = const SystemSettingInfo(
    serverPort: '9090',
    bindAddress: '0.0.0.0',
  );

  @override
  Future<SystemSettingInfo?> getSystemSettings() async => settings;

  @override
  Future<Map<String, dynamic>?> getFileHistorySetting() async {
    return const <String, dynamic>{
      'enable': 'Disable',
      'maxPerPath': 5,
      'diskQuotaMB': 50,
    };
  }

  @override
  Future<void> updateFileHistorySetting({
    required bool enable,
    int? maxPerPath,
    int? diskQuotaMB,
  }) async {
    if (failUpdate) throw StateError('file history update failed');
    lastFileHistoryEnable = enable;
    lastFileHistoryMaxPerPath = maxPerPath;
    lastFileHistoryDiskQuotaMB = diskQuotaMB;
  }

  bool? lastTerminalAiEnable;
  String? lastTerminalAiAccountId;

  @override
  Future<Map<String, dynamic>?> getTerminalAiSetting() async {
    return const <String, dynamic>{
      'aiStatus': 'Disable',
      'aiAccountId': '1',
      'aiPrefix': '',
      'aiRiskCommands': 'rm',
    };
  }

  @override
  Future<void> updateTerminalAiSetting({
    required bool enable,
    String? accountId,
    String? prefix,
    String? riskCommands,
  }) async {
    if (failUpdate) throw StateError('terminal ai update failed');
    lastTerminalAiEnable = enable;
    lastTerminalAiAccountId = accountId;
  }

  bool localSshConnectionResult = true;

  @override
  Future<bool> checkLocalSshConnection() async {
    if (failUpdate) throw StateError('local ssh check failed');
    return localSshConnectionResult;
  }

  bool? lastFilesAiEnable;
  String? lastFilesAiAccountId;

  @override
  Future<Map<String, dynamic>?> getFilesAiSetting() async {
    return const <String, dynamic>{
      'aiStatus': 'Enable',
      'aiAccountId': '3',
    };
  }

  @override
  Future<void> updateFilesAiSetting({
    required bool enable,
    String? accountId,
  }) async {
    if (failUpdate) throw StateError('files ai update failed');
    lastFilesAiEnable = enable;
    lastFilesAiAccountId = accountId;
  }

  @override
  Future<void> updatePanelPort(int port) async {
    if (failUpdate) throw StateError('port update failed');
    lastPort = port;
  }

  @override
  Future<void> updateBindAddress(String? bindAddress) async {
    if (failUpdate) throw StateError('bind update failed');
    lastBindAddress = bindAddress;
  }
}

void main() {
  test('更新监听端口后重新加载设置', () async {
    final service = _FakeSettingsService();
    final provider = SettingsProvider(service: service);

    final ok = await provider.updatePanelPort(18080);

    expect(ok, isTrue);
    expect(service.lastPort, 18080);
    expect(provider.data.systemSettings?.serverPort, '9090');
  });

  test('更新绑定地址后重新加载设置', () async {
    final service = _FakeSettingsService();
    final provider = SettingsProvider(service: service);

    final ok = await provider.updateBindAddress('127.0.0.1');

    expect(ok, isTrue);
    expect(service.lastBindAddress, '127.0.0.1');
  });

  test('更新失败时返回 false', () async {
    final service = _FakeSettingsService()..failUpdate = true;
    final provider = SettingsProvider(service: service);

    expect(await provider.updatePanelPort(18080), isFalse);
    expect(await provider.updateBindAddress('127.0.0.1'), isFalse);
    expect(
      await provider.updateFileHistorySetting(
        enable: true,
        maxPerPath: 5,
        diskQuotaMB: 50,
      ),
      isFalse,
    );
  });

  test('加载文件历史设置填充字段', () async {
    final provider = SettingsProvider(service: _FakeSettingsService());

    expect(await provider.loadFileHistorySetting(), isTrue);
    expect(provider.fileHistoryEnabled, isFalse);
    expect(provider.fileHistoryMaxPerPath, 5);
    expect(provider.fileHistoryDiskQuotaMB, 50);
  });

  test('更新文件历史设置后重新加载', () async {
    final service = _FakeSettingsService();
    final provider = SettingsProvider(service: service);

    final ok = await provider.updateFileHistorySetting(
      enable: true,
      maxPerPath: 8,
      diskQuotaMB: 80,
    );

    expect(ok, isTrue);
    expect(service.lastFileHistoryEnable, isTrue);
    expect(service.lastFileHistoryMaxPerPath, 8);
    expect(service.lastFileHistoryDiskQuotaMB, 80);
    expect(provider.fileHistoryMaxPerPath, 5);
  });

  test('加载终端 AI 设置填充字段', () async {
    final provider = SettingsProvider(service: _FakeSettingsService());

    expect(await provider.loadTerminalAiSetting(), isTrue);
    expect(provider.terminalAiEnabled, isFalse);
    expect(provider.terminalAiAccountId, '1');
    expect(provider.terminalAiRiskCommands, 'rm');
  });

  test('更新终端 AI 设置后重新加载', () async {
    final service = _FakeSettingsService();
    final provider = SettingsProvider(service: service);

    final ok = await provider.updateTerminalAiSetting(
      enable: true,
      accountId: '2',
    );

    expect(ok, isTrue);
    expect(service.lastTerminalAiEnable, isTrue);
    expect(service.lastTerminalAiAccountId, '2');
    expect(provider.terminalAiAccountId, '1');
  });

  test('加载文件 AI 设置填充字段', () async {
    final provider = SettingsProvider(service: _FakeSettingsService());

    expect(await provider.loadFilesAiSetting(), isTrue);
    expect(provider.filesAiEnabled, isTrue);
    expect(provider.filesAiAccountId, '3');
  });

  test('更新文件 AI 设置后重新加载', () async {
    final service = _FakeSettingsService();
    final provider = SettingsProvider(service: service);

    final ok = await provider.updateFilesAiSetting(
      enable: false,
      accountId: '4',
    );

    expect(ok, isTrue);
    expect(service.lastFilesAiEnable, isFalse);
    expect(service.lastFilesAiAccountId, '4');
    expect(provider.filesAiAccountId, '3');
  });

  test('本地 SSH 连接检查返回服务层结果', () async {
    final service = _FakeSettingsService();
    final provider = SettingsProvider(service: service);

    expect(await provider.checkLocalSshConnection(), isTrue);
    service.localSshConnectionResult = false;
    expect(await provider.checkLocalSshConnection(), isFalse);
  });

  test('本地 SSH 连接检查失败时返回 false', () async {
    final service = _FakeSettingsService()
      ..failUpdate = true;
    final provider = SettingsProvider(service: service);

    expect(await provider.checkLocalSshConnection(), isFalse);
  });
}
