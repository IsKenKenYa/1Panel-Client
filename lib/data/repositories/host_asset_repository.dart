import 'dart:convert';

import 'package:onepanel_client/api/v2/host_v2.dart';
import 'package:kenpanel_cache/read_query_cache.dart';
import 'package:onepanel_client/core/cache/read_query_scope.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/host_asset_models.dart';
import 'package:onepanel_client/data/models/host_models.dart';
import 'package:onepanel_client/data/models/host_tree_models.dart';
import 'package:onepanel_client/data/repositories/page_result_fallbacks.dart';

class HostAssetRepository {
  HostAssetRepository({
    ApiClientManager? clientManager,
    HostV2Api? api,
    ReadQueryCache? cache,
  })  : _clientManager = clientManager ?? ApiClientManager.instance,
        _api = api,
        _cache = cache ?? ReadQueryCache.instance;

  final ApiClientManager _clientManager;
  final ReadQueryCache _cache;
  HostV2Api? _api;

  Future<HostV2Api> _ensureApi() async {
    return _api ??= await _clientManager.getHostApi();
  }

  Future<Map<String, dynamic>?> getDiagnosticsSummary() async {
    final api = await _ensureApi();
    return (await api.getDiagnosticsSummary()).data;
  }

  Future<String?> getDiagnosticsGoroutines() async {
    final api = await _ensureApi();
    return (await api.getDiagnosticsGoroutines()).data;
  }

  Future<void> createRuntimeProfile({
    required String type,
    int? duration,
  }) async {
    final api = await _ensureApi();
    await api.createRuntimeProfile(type: type, duration: duration);
    await _invalidate();
  }

  Future<String> _serverKey() => readQueryServerKey();

  String _key(String serverKey, String resource) =>
      readQueryKey(serverKey, 'hosts', resource);

  Future<void> _invalidate() async {
    _cache.invalidatePrefix(_key(await _serverKey(), ''));
  }

  Future<PageResult<HostInfo>> searchHosts(
    HostSearchRequest request, {
    bool forceRefresh = false,
  }) async {
    appLogger.dWithPackage(
      'data.repositories.host_asset',
      'searchHosts: ${request.toJson()}',
    );
    final serverKey = await _serverKey();
    return _cache.run<PageResult<HostInfo>>(
      key: _key(serverKey, 'search|${jsonEncode(request.toJson())}'),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async {
        final api = await _ensureApi();
        final response = await api.searchHostAssets(request);
        return response.data ?? emptyPageResult<HostInfo>();
      },
    );
  }

  Future<HostInfo> getHostById(int id) async {
    final api = await _ensureApi();
    final response = await api.getHostById(id);
    if (response.data == null) {
      throw Exception('Host not found');
    }
    return response.data!;
  }

  Future<List<HostTreeNode>> loadHostTree({
    String? info,
    bool forceRefresh = false,
  }) async {
    final serverKey = await _serverKey();
    return _cache.run<List<HostTreeNode>>(
      key: _key(serverKey, 'tree|${info ?? ''}'),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async {
        final api = await _ensureApi();
        final response = await api.getHostAssetTree(info: info);
        return response.data ?? const <HostTreeNode>[];
      },
    );
  }

  Future<bool> testHostById(int id) async {
    final api = await _ensureApi();
    final response = await api.testHostById(id);
    return response.data ?? false;
  }

  Future<bool> testHostByInfo(HostConnTest request) async {
    final api = await _ensureApi();
    final response = await api.testHostAssetByInfo(_encodeConnection(request));
    return response.data ?? false;
  }

  Future<void> createHost(HostOperate request) async {
    final api = await _ensureApi();
    await api.createHostAsset(_encodeOperate(request));
    await _invalidate();
  }

  Future<HostInfo> updateHost(HostOperate request) async {
    final api = await _ensureApi();
    final response = await api.updateHostAsset(_encodeOperate(request));
    if (response.data == null) {
      throw Exception('Update host failed');
    }
    await _invalidate();
    return response.data!;
  }

  Future<void> deleteHosts(List<int> ids) async {
    final api = await _ensureApi();
    await api.deleteHost(OperateByIDs(ids: ids));
    await _invalidate();
  }

  Future<void> updateHostGroup(HostGroupChange request) async {
    final api = await _ensureApi();
    await api.updateHostAssetGroup(request);
    await _invalidate();
  }

  Future<Map<String, dynamic>> getHostComponent(String name) async {
    final api = await _ensureApi();
    final response = await api.getHostComponent(name);
    return response.data ?? const <String, dynamic>{};
  }

  Future<List<String>> listHostUsers() async {
    final api = await _ensureApi();
    final response = await api.listHostUsers();
    return response.data ?? const <String>[];
  }

  Future<bool> hasPartitionDependencies() async {
    final api = await _ensureApi();
    final response = await api.getPartitionDependencies();
    return response.data?.installed ?? false;
  }

  HostOperate _encodeOperate(HostOperate request) {
    final encodedPassword = request.password?.isNotEmpty == true
        ? _encode(request.password!)
        : null;
    final encodedPrivateKey = request.privateKey?.isNotEmpty == true
        ? _encode(request.privateKey!)
        : null;
    return request.copyWith(
      password: encodedPassword,
      privateKey: encodedPrivateKey,
    );
  }

  HostConnTest _encodeConnection(HostConnTest request) {
    return request.copyWith(
      password: request.password?.isNotEmpty == true
          ? _encode(request.password!)
          : null,
      privateKey: request.privateKey?.isNotEmpty == true
          ? _encode(request.privateKey!)
          : null,
    );
  }

  String _encode(String input) => base64.encode(utf8.encode(input));
}
