import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/data/models/toolbox_models.dart';
import 'package:onepanel_client/data/repositories/toolbox_repository.dart';
import 'package:onepanel_client/features/toolbox/services/toolbox_fail2ban_service.dart';

class _FakeToolboxRepository extends ToolboxRepository {
  _FakeToolboxRepository({this.baseInfo = const Fail2banBaseInfo()});

  final Fail2banBaseInfo baseInfo;
  final List<Fail2banUpdate> updates = <Fail2banUpdate>[];
  final List<String> operations = <String>[];

  @override
  Future<Fail2banBaseInfo> getFail2banBaseInfo() async => baseInfo;

  @override
  Future<void> updateFail2ban(Fail2banUpdate request) async {
    updates.add(request);
  }

  @override
  Future<void> operateFail2ban(String operation) async {
    operations.add(operation);
  }
}

void main() {
  test('saveConfig 只提交与当前值不同的项，每项单独发送', () async {
    final repository = _FakeToolboxRepository(
      baseInfo: const Fail2banBaseInfo(
        bantime: '10m',
        findtime: '10m',
        maxretry: '5',
        port: 'ssh',
        isEnable: true,
      ),
    );
    final service = ToolboxFail2banService(repository: repository);

    await service.saveConfig(
      bantime: '10m',
      findtime: '20m',
      maxretry: '5',
      port: '2222',
      isEnable: true,
    );

    expect(repository.updates, hasLength(2));
    expect(repository.updates.first.toJson(),
        equals(<String, dynamic>{'key': 'findtime', 'value': '20m'}));
    expect(repository.updates.last.toJson(),
        equals(<String, dynamic>{'key': 'port', 'value': '2222'}));
    expect(repository.operations, isEmpty);
  });

  test('saveConfig 启用状态变化时调用 operate', () async {
    final repository = _FakeToolboxRepository(
      baseInfo: const Fail2banBaseInfo(
        bantime: '10m',
        findtime: '10m',
        maxretry: '5',
        port: 'ssh',
        isEnable: false,
      ),
    );
    final service = ToolboxFail2banService(repository: repository);

    await service.saveConfig(
      bantime: '10m',
      findtime: '10m',
      maxretry: '5',
      port: 'ssh',
      isEnable: true,
    );

    expect(repository.updates, isEmpty);
    expect(repository.operations, equals(<String>['enable']));
  });

  test('saveConfig 未传当前值时先取基础信息', () async {
    final repository = _FakeToolboxRepository(
      baseInfo: const Fail2banBaseInfo(
        bantime: '10m',
        findtime: '10m',
        maxretry: '5',
        port: 'ssh',
        isEnable: false,
      ),
    );
    final service = ToolboxFail2banService(repository: repository);

    await service.saveConfig(
      bantime: '30m',
      findtime: '10m',
      maxretry: '5',
      port: 'ssh',
      isEnable: false,
    );

    expect(repository.updates, hasLength(1));
    expect(repository.updates.single.key, 'bantime');
    expect(repository.updates.single.value, '30m');
  });
}
