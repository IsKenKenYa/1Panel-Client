import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/data/models/ai/agent_account_models.dart';
import 'package:onepanel_client/data/models/ai/agent_core_models.dart';
import 'package:onepanel_client/data/models/ai/agent_account_model_pool_models.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/features/ai/agents/agents_provider.dart';
import 'package:onepanel_client/features/ai/agents/agents_repository.dart';

class _FakeAgentsRepository extends AgentsRepository {
  int? lastResetTokenId;
  bool failReset = false;
  final List<AgentItem> agents = <AgentItem>[
    const AgentItem(id: 1, name: 'A1', agentType: 'agent', status: 'Running'),
  ];

  @override
  Future<List<ProviderInfo>> getAgentProviders() async =>
      const <ProviderInfo>[];

  @override
  Future<PageResult<AgentItem>> pageAgents({
    int page = 1,
    int pageSize = 20,
    String? keyword,
  }) async =>
      PageResult<AgentItem>(
        items: agents,
        total: agents.length,
        page: page,
        pageSize: pageSize,
        totalPages: 1,
      );

  @override
  Future<PageResult<AgentAccountItem>> pageAccounts({
    int page = 1,
    int pageSize = 100,
    String? provider,
    String? name,
  }) async =>
      const PageResult<AgentAccountItem>(
        items: <AgentAccountItem>[],
        total: 0,
        page: 1,
        pageSize: 100,
        totalPages: 0,
      );

  @override
  Future<void> resetAgentToken(int id) async {
    if (failReset) throw StateError('reset failed');
    lastResetTokenId = id;
  }
}

void main() {
  test('重置令牌调用仓库并重新加载列表', () async {
    final repository = _FakeAgentsRepository();
    final provider = AgentsProvider(repository: repository);
    await provider.loadInitial();

    final ok = await provider.resetAgentToken(1);

    expect(ok, isTrue);
    expect(repository.lastResetTokenId, 1);
    expect(provider.agents, isNotEmpty);
  });

  test('重置令牌失败返回 false', () async {
    final repository = _FakeAgentsRepository()..failReset = true;
    final provider = AgentsProvider(repository: repository);
    await provider.loadInitial();

    expect(await provider.resetAgentToken(1), isFalse);
  });
}
