import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:onepanel_client/data/models/system_group_models.dart';
import 'package:onepanel_client/data/repositories/group_repository.dart';
import 'package:onepanel_client/features/group/services/group_service.dart';

class _MockGroupRepository extends Mock implements GroupRepository {}

void main() {
  late _MockGroupRepository repository;
  late GroupService service;

  final group = GroupInfo(id: 1, name: 'Default', type: 'command');

  setUp(() {
    repository = _MockGroupRepository();
    service = GroupService(
      repository: repository,
      serverKeyProvider: () async => 'server-a',
    );
    // 缓存由所有实例共享，每个用例开始前清空，避免用例之间互相影响。
    service.invalidate();
  });

  test('listGroups caches results and only calls repo once', () async {
    when(() => repository.listGroups('command')).thenAnswer(
      (_) async => [group],
    );

    final first = await service.listGroups('command');
    final second = await service.listGroups('command');

    expect(first, same(second));
    verify(() => repository.listGroups('command')).called(1);
  });

  test('invalidate clears cache for type only', () async {
    when(() => repository.listGroups('command')).thenAnswer(
      (_) async => [group],
    );

    await service.listGroups('command');
    service.invalidate(type: 'command');
    await service.listGroups('command');

    verify(() => repository.listGroups('command')).called(2);
  });

  test('invalidate clears all cached types', () async {
    when(() => repository.listGroups('command')).thenAnswer(
      (_) async => [group],
    );
    when(() => repository.listGroups('agent')).thenAnswer(
      (_) async => [group],
    );

    await service.listGroups('command');
    await service.listGroups('agent');
    service.invalidate();
    await service.listGroups('command');

    verify(() => repository.listGroups('command')).called(2);
    verify(() => repository.listGroups('agent')).called(1);
  });

  test('多个实例共享同一份缓存', () async {
    when(() => repository.listGroups('command')).thenAnswer(
      (_) async => [group],
    );

    final other = GroupService(
      repository: repository,
      serverKeyProvider: () async => 'server-a',
    );
    final first = await service.listGroups('command');
    final second = await other.listGroups('command');

    expect(second, same(first));
    verify(() => repository.listGroups('command')).called(1);
  });

  test('一个实例创建分组后其他实例读到新结果', () async {
    final created = GroupInfo(id: 2, name: '新分组', type: 'command');
    final current = <GroupInfo>[group];
    when(() => repository.listGroups('command')).thenAnswer(
      (_) async => List<GroupInfo>.of(current),
    );
    when(
      () => repository.createGroup(
        type: 'command',
        name: '新分组',
        scope: GroupApiScope.core,
      ),
    ).thenAnswer((_) async {
      current.add(created);
    });

    final other = GroupService(
      repository: repository,
      serverKeyProvider: () async => 'server-a',
    );
    await service.listGroups('command');
    await other.createGroup(type: 'command', name: '新分组');

    final refreshed = await service.listGroups('command');
    expect(refreshed.map((item) => item.id), containsAll(<int>[1, 2]));
    // 首次读取、创建后的强制刷新两次请求；第三个实例读到的已经是刷新后的缓存。
    verify(() => repository.listGroups('command')).called(2);
  });

  test('不同服务器的分组缓存互相隔离', () async {
    final serverAGroups = <GroupInfo>[group];
    final serverBGroups = <GroupInfo>[
      GroupInfo(id: 9, name: '另一台服务器', type: 'command'),
    ];
    var currentServer = 'server-a';
    when(() => repository.listGroups('command')).thenAnswer(
      (_) async => currentServer == 'server-a' ? serverAGroups : serverBGroups,
    );

    final otherServer = GroupService(
      repository: repository,
      serverKeyProvider: () async => currentServer,
    );
    final first = await service.listGroups('command');
    currentServer = 'server-b';
    final second = await otherServer.listGroups('command');

    expect(first.map((item) => item.id), <int>[1]);
    expect(second.map((item) => item.id), <int>[9]);
    verify(() => repository.listGroups('command')).called(2);
  });
}
