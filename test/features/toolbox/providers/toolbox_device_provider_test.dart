import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/features/toolbox/providers/toolbox_device_issue.dart';
import 'package:onepanel_client/features/toolbox/providers/toolbox_device_provider.dart';
import 'package:onepanel_client/features/toolbox/services/toolbox_device_service.dart';
import 'package:onepanel_client/data/models/toolbox_models.dart';

class _FakeToolboxDeviceService extends ToolboxDeviceService {
  int loadSnapshotCallCount = 0;
  int saveConfigCallCount = 0;
  int verifyDnsCallCount = 0;
  int updatePasswordCallCount = 0;
  int updateSwapCallCount = 0;

  ({String hostname, String dns, String ntp})? lastSaveRequest;
  String? lastDns;
  String? lastOldPassword;
  String? lastNewPassword;
  String? lastSwap;
  SwapHelper? lastSwapRequest;

  bool failNextConfig = false;
  bool failNextDns = false;
  bool failNextPassword = false;
  bool failNextSwap = false;

  @override
  Future<ToolboxDeviceSnapshot> loadSnapshot() async {
    loadSnapshotCallCount += 1;
    return const ToolboxDeviceSnapshot(
      baseInfo: DeviceBaseInfo(
        dns: '1.1.1.1',
        hostname: 'panel-host',
        ntp: 'ntp.aliyun.com',
      ),
      conf: <String, dynamic>{
        'hostname': 'edge-host',
        'dns': '8.8.8.8',
        'ntp': '',
        'swap': '2048',
      },
      users: <String>['root', 'ubuntu'],
      zoneOptions: <String>['UTC', 'Asia/Shanghai'],
    );
  }

  @override
  Future<void> saveConfig({
    required String hostname,
    required String dns,
    required String ntp,
    DeviceBaseInfo? current,
  }) async {
    if (failNextConfig) {
      failNextConfig = false;
      throw Exception('mock device config update failure');
    }
    saveConfigCallCount += 1;
    lastSaveRequest = (hostname: hostname, dns: dns, ntp: ntp);
  }

  @override
  Future<void> verifyDns(String key, String value) async {
    if (failNextDns) {
      failNextDns = false;
      throw Exception('mock dns verify failure');
    }
    verifyDnsCallCount += 1;
    lastDns = value;
  }

  @override
  Future<void> updatePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    if (failNextPassword) {
      failNextPassword = false;
      throw Exception('mock password update failure');
    }
    updatePasswordCallCount += 1;
    lastOldPassword = oldPassword;
    lastNewPassword = newPassword;
  }

  @override
  Future<void> updateSwap(SwapHelper request) async {
    if (failNextSwap) {
      failNextSwap = false;
      throw Exception('mock swap update failure');
    }
    updateSwapCallCount += 1;
    lastSwapRequest = request;
  }
}

void main() {
  test('ToolboxDeviceProvider load reads conf with base fallback', () async {
    final service = _FakeToolboxDeviceService();
    final provider = ToolboxDeviceProvider(service: service);

    await provider.load();

    expect(provider.error, isNull);
    expect(provider.hostname, 'edge-host');
    expect(provider.dns, '8.8.8.8');
    expect(provider.ntp, 'ntp.aliyun.com');
    expect(provider.swap, '2048');
    expect(provider.users, hasLength(2));
    expect(provider.zoneOptions, hasLength(2));
    expect(service.loadSnapshotCallCount, 1);
  });

  test('ToolboxDeviceProvider checkDns validates empty and success path',
      () async {
    final service = _FakeToolboxDeviceService();
    final provider = ToolboxDeviceProvider(service: service);

    final invalid = await provider.checkDns('   ');
    expect(invalid, isFalse);
    expect(provider.issue, ToolboxDeviceIssue.dnsEmpty);
    expect(provider.error, isNull);

    final ok = await provider.checkDns('4.4.4.4');
    expect(ok, isTrue);
    expect(provider.error, isNull);
    expect(provider.issue, isNull);
    expect(service.verifyDnsCallCount, 1);
    expect(service.lastDns, '4.4.4.4');
  });

  test('ToolboxDeviceProvider changePassword enforces validations', () async {
    final provider = ToolboxDeviceProvider(service: _FakeToolboxDeviceService());

    final empty = await provider.changePassword(
      oldPassword: '',
      newPassword: '123456',
      confirmPassword: '123456',
    );
    expect(empty, isFalse);
    expect(provider.issue, ToolboxDeviceIssue.passwordEmpty);

    final tooShort = await provider.changePassword(
      oldPassword: 'old-pass',
      newPassword: '12345',
      confirmPassword: '12345',
    );
    expect(tooShort, isFalse);
    expect(provider.issue, ToolboxDeviceIssue.passwordTooShort);

    final mismatch = await provider.changePassword(
      oldPassword: 'old-pass',
      newPassword: '123456',
      confirmPassword: '654321',
    );
    expect(mismatch, isFalse);
    expect(provider.issue, ToolboxDeviceIssue.passwordMismatch);
  });

  test('ToolboxDeviceProvider changePassword calls service on success',
      () async {
    final service = _FakeToolboxDeviceService();
    final provider = ToolboxDeviceProvider(service: service);

    final ok = await provider.changePassword(
      oldPassword: 'old-pass',
      newPassword: 'new-pass-123',
      confirmPassword: 'new-pass-123',
    );

    expect(ok, isTrue);
    expect(service.updatePasswordCallCount, 1);
    expect(service.lastOldPassword, 'old-pass');
    expect(service.lastNewPassword, 'new-pass-123');
  });

  test('ToolboxDeviceProvider updateSwap 校验路径并带上任务标识', () async {
    final service = _FakeToolboxDeviceService();
    final provider = ToolboxDeviceProvider(service: service);

    final invalid = await provider.updateSwap(
      path: ' ',
      sizeMb: 4096,
      used: '0',
      isNew: false,
    );
    expect(invalid, isFalse);
    expect(provider.issue, ToolboxDeviceIssue.swapPathEmpty);

    await provider.load();
    final initialLoadCount = service.loadSnapshotCallCount;

    final ok = await provider.updateSwap(
      path: '/swapfile',
      sizeMb: 4096,
      used: '0',
      isNew: true,
    );

    expect(ok, isTrue);
    expect(service.updateSwapCallCount, 1);
    expect(service.lastSwapRequest?.path, '/swapfile');
    expect(service.lastSwapRequest?.size, 4096);
    expect(service.lastSwapRequest?.isNew, isTrue);
    expect(service.lastSwapRequest?.taskID, isNotEmpty);
    expect(service.loadSnapshotCallCount, initialLoadCount + 1);
  });

  test('ToolboxDeviceProvider saveConfig forwards values and refreshes',
      () async {
    final service = _FakeToolboxDeviceService();
    final provider = ToolboxDeviceProvider(service: service);

    await provider.load();
    final initialLoadCount = service.loadSnapshotCallCount;

    final ok = await provider.saveConfig(
      hostname: ' edge-host ',
      dns: '8.8.8.8',
      ntp: 'ntp.aliyun.com',
    );

    expect(ok, isTrue);
    expect(service.saveConfigCallCount, 1);
    expect(service.lastSaveRequest?.hostname, 'edge-host');
    expect(service.lastSaveRequest?.dns, '8.8.8.8');
    expect(service.lastSaveRequest?.ntp, 'ntp.aliyun.com');
    expect(service.loadSnapshotCallCount, initialLoadCount + 1);
  });
}
