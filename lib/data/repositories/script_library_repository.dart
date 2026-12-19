import 'dart:convert';

import 'package:kenpanel_cache/read_query_cache.dart';
import 'package:onepanel_client/api/v2/script_library_v2.dart';
import 'package:onepanel_client/core/cache/read_query_scope.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/core/network/script_run_ws_client.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/repositories/page_result_fallbacks.dart';
import 'package:onepanel_client/data/models/script_library_models.dart';

class ScriptLibraryRepository {
  ScriptLibraryRepository({
    ApiClientManager? clientManager,
    ScriptLibraryV2Api? api,
    ScriptRunWsClient? runWsClient,
    ReadQueryCache? cache,
  })  : _clientManager = clientManager ?? ApiClientManager.instance,
        _api = api,
        _runWsClient = runWsClient ?? ScriptRunWsClient(),
        _cache = cache ?? ReadQueryCache.instance;

  final ApiClientManager _clientManager;
  final ReadQueryCache _cache;
  ScriptLibraryV2Api? _api;
  final ScriptRunWsClient _runWsClient;

  String _key(String serverKey, String resource) =>
      readQueryKey(serverKey, 'script_library', resource);

  Future<void> _invalidate() async {
    _cache.invalidatePrefix(_key(await readQueryServerKey(), ''));
  }

  Future<ScriptLibraryV2Api> _ensureApi() async {
    return _api ??= await _clientManager.getScriptLibraryApi();
  }

  Future<PageResult<ScriptLibraryInfo>> searchScripts(
    ScriptLibraryQuery request,
  ) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<PageResult<ScriptLibraryInfo>>(
      key: _key(serverKey, 'search|${jsonEncode(request.toJson())}'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _ensureApi();
        final response = await api.searchScripts(request);
        return response.data ?? emptyPageResult<ScriptLibraryInfo>();
      },
    );
  }

  Future<void> syncScripts(String taskId) async {
    final api = await _ensureApi();
    await api.syncScripts(taskId);
    await _invalidate();
  }

  Future<void> deleteScripts(List<int> ids) async {
    final api = await _ensureApi();
    await api.deleteScripts(ScriptDeleteRequest(ids: ids));
    await _invalidate();
  }

  Stream<String> watchRunOutput() => _runWsClient.output;
  Stream<bool> watchRunState() => _runWsClient.runningState;

  Future<void> startRun(ScriptRunRequest request) {
    return _runWsClient.connect(
      scriptId: request.scriptId,
      cols: request.cols,
      rows: request.rows,
      operateNode: request.operateNode,
    );
  }

  Future<void> stopRun() => _runWsClient.close();
}
