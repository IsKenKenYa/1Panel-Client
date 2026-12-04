import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/data/models/toolbox_models.dart';
import 'package:onepanel_client/data/repositories/toolbox_repository.dart';
import 'package:onepanel_client/features/toolbox/services/toolbox_device_service.dart';

class _FakeToolboxRepository extends ToolboxRepository {
  _FakeToolboxRepository({this.baseInfo = const DeviceBaseInfo()});

  final DeviceBaseInfo baseInfo;
  final List<DeviceConfUpdate> updates = <DeviceConfUpdate>[];
  final List<String> hostnames = <String>[];

  @override
  Future<DeviceBaseInfo> getDeviceBaseInfo() async => baseInfo;

  @override
  Future<void> updateDeviceConf(DeviceConfUpdate request) async {
    updates.add(request);
  }

  @override
  Future<void> updateDeviceHostname(String hostname) async {
    hostnames.add(hostname);
  }
}

void main() {
  test('saveConfig 按上游键名逐条提交变更项', () async {
    final repository = _FakeToolboxRepository(
      baseInfo: const DeviceBaseInfo(
        hostname: 'panel-host',
        dns: '1.1.1.1',
        ntp: 'ntp.aliyun.com',
      ),
    );
    final service = ToolboxDeviceService(repository: repository);

    await service.saveConfig(
      hostname: 'edge-host',
      dns: '1.1.1.1',
      ntp: 'ntp.example.com',
    );

    expect(repository.hostnames, <String>['edge-host']);
    expect(repository.updates, hasLength(1));
    expect(repository.updates.single.toJson(), equals(<String, dynamic>{
      'key': 'Ntp',
      'value': 'ntp.example.com',
    }));
  });

  test('saveConfig 跳过空值与未变化的项', () async {
    final repository = _FakeToolboxRepository(
      baseInfo: const DeviceBaseInfo(
        hostname: 'panel-host',
        dns: '1.1.1.1',
        ntp: 'ntp.aliyun.com',
      ),
    );
    final service = ToolboxDeviceService(repository: repository);

    await service.saveConfig(hostname: 'panel-host', dns: '', ntp: ' ');

    expect(repository.updates, isEmpty);
  });

  test('saveConfig 未传当前值时先取基础信息', () async {
    final repository = _FakeToolboxRepository(
      baseInfo: const DeviceBaseInfo(
        hostname: 'panel-host',
        dns: '-',
        ntp: 'ntp.aliyun.com',
      ),
    );
    final service = ToolboxDeviceService(repository: repository);

    await service.saveConfig(hostname: 'panel-host', dns: '9.9.9.9', ntp: '');

    expect(repository.updates, hasLength(1));
    expect(repository.updates.single.key, 'DNS');
    expect(repository.updates.single.value, '9.9.9.9');
  });
}
