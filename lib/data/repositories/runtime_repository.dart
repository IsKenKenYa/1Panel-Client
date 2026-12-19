import 'dart:convert';

import 'package:kenpanel_cache/read_query_cache.dart';
import 'package:onepanel_client/api/v2/runtime_v2.dart';
import 'package:onepanel_client/core/cache/read_query_scope.dart';
import 'package:onepanel_client/data/models/paged_query.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/repositories/page_result_fallbacks.dart';
import 'package:onepanel_client/data/models/runtime_models.dart';

class RuntimeRepository {
  RuntimeRepository({
    ApiClientManager? clientManager,
    RuntimeV2Api? api,
    ReadQueryCache? cache,
  })  : _clientManager = clientManager ?? ApiClientManager.instance,
        _api = api,
        _cache = cache ?? ReadQueryCache.instance;

  final ApiClientManager _clientManager;
  final ReadQueryCache _cache;
  RuntimeV2Api? _api;

  String _key(String serverKey, String resource) =>
      readQueryKey(serverKey, 'runtime', resource);

  Future<void> _invalidate() async {
    _cache.invalidatePrefix(_key(await readQueryServerKey(), ''));
  }

  Future<RuntimeV2Api> _ensureApi() async {
    return _api ??= await _clientManager.getRuntimeApi();
  }

  Future<PageResult<RuntimeInfo>> searchRuntimes(RuntimeSearch request) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<PageResult<RuntimeInfo>>(
      key: _key(serverKey, 'search|${jsonEncode(request.toJson())}'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _ensureApi();
        final response = await api.getRuntimes(request);
        return response.data ?? emptyPageResult<RuntimeInfo>();
      },
    );
  }

  Future<RuntimeInfo?> getRuntime(int id) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<RuntimeInfo?>(
      key: _key(serverKey, 'detail|$id'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await _ensureApi();
        final response = await api.getRuntime(id);
        return response.data;
      },
    );
  }

  Future<RuntimeInfo?> createRuntime(RuntimeCreate request) async {
    final api = await _ensureApi();
    final response = await api.createRuntime(request);
    await _invalidate();
    return response.data;
  }

  Future<void> updateRuntime(RuntimeUpdate request) async {
    final api = await _ensureApi();
    await api.updateRuntime(request);
    await _invalidate();
  }

  Future<void> deleteRuntime(RuntimeDelete request) async {
    final api = await _ensureApi();
    await api.deleteRuntime(request);
    await _invalidate();
  }

  Future<List<Map<String, dynamic>>> checkRuntimeDeleteDependency(
    int runtimeId,
  ) async {
    final api = await _ensureApi();
    final response = await api.checkRuntimeDeleteDependency(runtimeId);
    return response.data ?? const <Map<String, dynamic>>[];
  }

  Future<void> operateRuntime(RuntimeOperate request) async {
    final api = await _ensureApi();
    await api.operateRuntime(request);
    await _invalidate();
  }

  Future<void> syncRuntimeStatus() async {
    final api = await _ensureApi();
    await api.syncRuntimeStatus();
    await _invalidate();
  }

  Future<void> updateRuntimeRemark(RuntimeRemarkUpdate request) async {
    final api = await _ensureApi();
    await api.updateRuntimeRemark(request);
    await _invalidate();
  }

  Future<PHPExtensionsRes> getPhpExtensions(int runtimeId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<PHPExtensionsRes>(
      key: _key(serverKey, 'phpExt|$runtimeId'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await _ensureApi();
        final response = await api.getPhpExtensions(runtimeId);
        return response.data ?? const PHPExtensionsRes();
      },
    );
  }

  Future<PageResult<PHPExtensionRecord>> searchPhpExtensionRecords({
    int page = 1,
    int pageSize = PagedQuery.searchPageSize,
    bool all = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<PageResult<PHPExtensionRecord>>(
      key: _key(serverKey, 'phpExtRec|$page|$pageSize|$all'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _ensureApi();
        final response = await api.searchPhpExtensionRecords(
          PHPExtensionRecordSearch(
            page: page,
            pageSize: pageSize,
            all: all,
          ),
        );
        return response.data ?? emptyPageResult<PHPExtensionRecord>();
      },
    );
  }

  Future<void> createPhpExtensionRecord(
    PHPExtensionRecordCreate request,
  ) async {
    final api = await _ensureApi();
    await api.createPhpExtensionRecord(request);
    await _invalidate();
  }

  Future<void> updatePhpExtensionRecord(
    PHPExtensionRecordUpdate request,
  ) async {
    final api = await _ensureApi();
    await api.updatePhpExtensionRecord(request);
    await _invalidate();
  }

  Future<void> deletePhpExtensionRecord(
    PHPExtensionRecordDelete request,
  ) async {
    final api = await _ensureApi();
    await api.deletePhpExtensionRecord(request);
    await _invalidate();
  }

  Future<void> installPhpExtension(PHPExtensionInstallRequest request) async {
    final api = await _ensureApi();
    await api.installPhpExtension(request);
    await _invalidate();
  }

  Future<void> uninstallPhpExtension(
    PHPExtensionInstallRequest request,
  ) async {
    final api = await _ensureApi();
    await api.uninstallPhpExtension(request);
    await _invalidate();
  }

  Future<PHPConfig?> loadPhpConfig(int runtimeId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<PHPConfig?>(
      key: _key(serverKey, 'phpCfg|$runtimeId'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await _ensureApi();
        final response = await api.loadPhpConfig(runtimeId);
        return response.data;
      },
    );
  }

  Future<void> updatePhpConfig(PHPConfigUpdate request) async {
    final api = await _ensureApi();
    await api.updatePhpConfig(request);
    await _invalidate();
  }

  Future<PHPConfigFileContent> loadPhpConfigFile(
    PHPConfigFileRequest request,
  ) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<PHPConfigFileContent>(
      key: _key(serverKey, 'phpCfgFile|${jsonEncode(request.toJson())}'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await _ensureApi();
        final response = await api.loadPhpConfigFile(request);
        return response.data ?? const PHPConfigFileContent();
      },
    );
  }

  Future<void> updatePhpConfigFile(PHPConfigFileUpdate request) async {
    final api = await _ensureApi();
    await api.updatePhpConfigFile(request);
    await _invalidate();
  }

  Future<PHPFpmConfig> loadPhpFpmConfig(int runtimeId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<PHPFpmConfig>(
      key: _key(serverKey, 'phpFpm|$runtimeId'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await _ensureApi();
        final response = await api.loadPhpFpmConfig(runtimeId);
        return response.data ?? PHPFpmConfig(id: runtimeId);
      },
    );
  }

  Future<void> updatePhpFpmConfig(PHPFpmConfig request) async {
    final api = await _ensureApi();
    await api.updatePhpFpmConfig(request);
    await _invalidate();
  }

  Future<PHPContainerConfig> loadPhpContainerConfig(int runtimeId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<PHPContainerConfig>(
      key: _key(serverKey, 'phpContainer|$runtimeId'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await _ensureApi();
        final response = await api.loadPhpContainerConfig(runtimeId);
        return response.data ?? PHPContainerConfig(id: runtimeId);
      },
    );
  }

  Future<void> updatePhpContainerConfig(PHPContainerConfig request) async {
    final api = await _ensureApi();
    await api.updatePhpContainerConfig(request);
    await _invalidate();
  }

  Future<List<SupervisorProcessInfo>> getSupervisorProcesses(
    int runtimeId,
  ) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<SupervisorProcessInfo>>(
      key: _key(serverKey, 'supervisor|$runtimeId'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _ensureApi();
        final response = await api.getSupervisorProcesses(runtimeId);
        return response.data ?? const <SupervisorProcessInfo>[];
      },
    );
  }

  Future<void> operateSupervisorProcess(
    SupervisorProcessOperateRequest request,
  ) async {
    final api = await _ensureApi();
    await api.operateSupervisorProcess(request);
    await _invalidate();
  }

  Future<void> upsertSupervisorProcess(
    SupervisorProcessUpsertRequest request,
  ) async {
    final api = await _ensureApi();
    await api.upsertSupervisorProcess(request);
    await _invalidate();
  }

  Future<String> operateSupervisorProcessFile(
    SupervisorProcessFileRequest request,
  ) async {
    final api = await _ensureApi();
    final response = await api.operateSupervisorProcessFile(request);
    await _invalidate();
    return response.data ?? '';
  }

  Future<List<FpmStatusItem>> getPhpStatus(int runtimeId) async {
    final api = await _ensureApi();
    final response = await api.getPhpStatus(runtimeId);
    return response.data ?? const <FpmStatusItem>[];
  }

  Future<List<NodeModuleInfo>> getNodeModules(NodeModuleRequest request) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<NodeModuleInfo>>(
      key: _key(serverKey, 'nodeModules|${jsonEncode(request.toJson())}'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _ensureApi();
        final response = await api.getNodeModules(request);
        return response.data ?? const <NodeModuleInfo>[];
      },
    );
  }

  Future<void> operateNodeModule(NodeModuleRequest request) async {
    final api = await _ensureApi();
    await api.operateNodeModule(request);
    await _invalidate();
  }

  Future<List<NodeScriptInfo>> getNodePackageScripts(
    NodePackageRequest request,
  ) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<NodeScriptInfo>>(
      key: _key(serverKey, 'nodeScripts|${jsonEncode(request.toJson())}'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await _ensureApi();
        final response = await api.getNodePackageScripts(request);
        return response.data ?? const <NodeScriptInfo>[];
      },
    );
  }
}
