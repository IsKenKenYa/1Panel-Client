import 'package:kenpanel_cache/read_query_cache.dart';
import 'package:onepanel_client/api/v2/ai_v2.dart';
import 'package:onepanel_client/core/cache/read_query_scope.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/data/models/mcp_models.dart';

class McpServerRepository {
  McpServerRepository({
    ApiClientManager? clientManager,
    AIV2Api? api,
    ReadQueryCache? cache,
  })  : _clientManager = clientManager ?? ApiClientManager.instance,
        _api = api,
        _cache = cache ?? ReadQueryCache.instance;

  final ApiClientManager _clientManager;
  final ReadQueryCache _cache;
  AIV2Api? _api;

  String _key(String serverKey, String resource) =>
      readQueryKey(serverKey, 'mcp_server', resource);

  Future<void> _invalidate() async {
    _cache.invalidatePrefix(_key(await readQueryServerKey(), ''));
  }

  Future<AIV2Api> _ensureApi() async {
    return _api ??= await _clientManager.getAiApi();
  }

  Future<List<McpServerDTO>> searchServers({String? name}) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<McpServerDTO>>(
      key: _key(serverKey, 'search|${name ?? ''}'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _ensureApi();
        final response = await api.searchMcpServers(
          McpServerSearch(
            page: 1,
            pageSize: 100,
            name: name,
          ),
        );
        return response.data?.items ?? const <McpServerDTO>[];
      },
    );
  }

  Future<void> createServer(McpServerCreate request) async {
    final api = await _ensureApi();
    await api.createMcpServer(request);
    await _invalidate();
  }

  Future<void> updateServer(McpServerUpdate request) async {
    final api = await _ensureApi();
    await api.updateMcpServer(request);
    await _invalidate();
  }

  Future<void> deleteServer(int id) async {
    final api = await _ensureApi();
    await api.deleteMcpServer(McpServerDelete(id: id));
    await _invalidate();
  }

  Future<void> operateServer({
    required int id,
    required String operate,
  }) async {
    final api = await _ensureApi();
    await api.operateMcpServer(McpServerOperate(id: id, operate: operate));
    await _invalidate();
  }

  Future<McpBindDomainRes> getDomainBinding() async {
    final serverKey = await readQueryServerKey();
    return _cache.run<McpBindDomainRes>(
      key: _key(serverKey, 'domainBinding'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await _ensureApi();
        final response = await api.getMcpBindDomain();
        return response.data ?? const McpBindDomainRes();
      },
    );
  }

  Future<void> bindDomain(McpBindDomain request) async {
    final api = await _ensureApi();
    await api.bindMcpDomain(request);
    await _invalidate();
  }

  Future<void> updateDomain(McpBindDomainUpdate request) async {
    final api = await _ensureApi();
    await api.updateMcpDomain(request);
    await _invalidate();
  }

  /// Get MCP server detail (R5 frontend alignment).
  Future<Map<String, dynamic>> getServerDetail(int serverId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<Map<String, dynamic>>(
      key: _key(serverKey, 'detail|$serverId'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await _ensureApi();
        final response = await api.getMcpServerDetail({'id': serverId});
        return response.data ?? const <String, dynamic>{};
      },
    );
  }

  /// Test MCP server connection (R5 frontend alignment).
  Future<Map<String, dynamic>> testConnection(int serverId) async {
    final api = await _ensureApi();
    final response = await api.testMcpServerConnection({'id': serverId});
    return response.data ?? const <String, dynamic>{};
  }

  /// Sync MCP server status (R5 frontend alignment).
  Future<void> syncStatus(int serverId) async {
    final api = await _ensureApi();
    await api.syncMcpServerStatus({'id': serverId});
    await _invalidate();
  }
}
