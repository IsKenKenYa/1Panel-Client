import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/data/models/setting_models.dart';
import 'package:onepanel_client/features/settings/settings_provider.dart';
import 'package:onepanel_client/features/settings/settings_service.dart';

class _FakeSettingsService extends SettingsService {
  int? lastPort;
  String? lastBindAddress;
  bool failUpdate = false;
  SystemSettingInfo? settings = const SystemSettingInfo(
    serverPort: '9090',
    bindAddress: '0.0.0.0',
  );

  @override
  Future<SystemSettingInfo?> getSystemSettings() async => settings;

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
  });
}
