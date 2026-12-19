import 'package:kenpanel_cache/read_query_cache.dart';
import 'package:onepanel_client/core/cache/read_query_scope.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/system_group_models.dart'
    as group_models;

enum GroupApiScope {
  core,
  agent,
}

class GroupRepository {
  GroupRepository({
    ApiClientManager? clientManager,
    ReadQueryCache? cache,
  })  : _clientManager = clientManager ?? ApiClientManager.instance,
        _cache = cache ?? ReadQueryCache.instance;

  final ApiClientManager _clientManager;
  final ReadQueryCache _cache;

  String _key(String serverKey, String resource) =>
      readQueryKey(serverKey, 'group', resource);

  Future<void> _invalidate() async {
    _cache.invalidatePrefix(_key(await readQueryServerKey(), ''));
  }

  Future<List<group_models.GroupInfo>> listGroups(
    String type, {
    GroupApiScope scope = GroupApiScope.core,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<group_models.GroupInfo>>(
      key: _key(serverKey, '${scope.name}|$type'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _clientManager.getSystemGroupApi();
        final request = group_models.GroupSearch(type: type);
        final response = switch (scope) {
          GroupApiScope.core => await api.searchCoreGroups(request),
          GroupApiScope.agent => await api.searchAgentGroups(request),
        };
        return response.data ?? const <group_models.GroupInfo>[];
      },
    );
  }

  Future<void> createGroup({
    required String type,
    required String name,
    GroupApiScope scope = GroupApiScope.core,
  }) async {
    final api = await _clientManager.getSystemGroupApi();
    final request = group_models.GroupCreate(name: name, type: type);
    switch (scope) {
      case GroupApiScope.core:
        await api.createCoreGroup(request);
      case GroupApiScope.agent:
        await api.createAgentGroup(request);
    }
    await _invalidate();
  }

  Future<void> updateGroup({
    required int id,
    required String type,
    required String name,
    bool isDefault = false,
    GroupApiScope scope = GroupApiScope.core,
  }) async {
    final api = await _clientManager.getSystemGroupApi();
    final request = group_models.GroupUpdate(
      id: id,
      name: name,
      type: type,
      isDefault: isDefault,
    );
    switch (scope) {
      case GroupApiScope.core:
        await api.updateCoreGroup(request);
      case GroupApiScope.agent:
        await api.updateAgentGroup(request);
    }
    await _invalidate();
  }

  Future<void> deleteGroup(
    int id, {
    GroupApiScope scope = GroupApiScope.core,
  }) async {
    final api = await _clientManager.getSystemGroupApi();
    final request = OperateByID(id: id);
    switch (scope) {
      case GroupApiScope.core:
        await api.deleteCoreGroup(request);
      case GroupApiScope.agent:
        await api.deleteAgentGroup(request);
    }
    await _invalidate();
  }
}
