import 'dart:convert';

import 'package:kenpanel_cache/read_query_cache.dart';
import 'package:onepanel_client/api/v2/openresty_v2.dart';
import 'package:onepanel_client/core/cache/read_query_scope.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/data/models/openresty_models.dart';

class OpenRestyRepository {
  OpenRestyRepository({
    OpenRestyV2Api? api,
    ReadQueryCache? cache,
  })  : _api = api,
        _cache = cache ?? ReadQueryCache.instance;

  final ReadQueryCache _cache;
  OpenRestyV2Api? _api;

  String _key(String serverKey, String resource) =>
      readQueryKey(serverKey, 'openresty', resource);

  Future<void> _invalidate() async {
    _cache.invalidatePrefix(_key(await readQueryServerKey(), ''));
  }

  Future<OpenRestyV2Api> _ensureApi() async {
    _api ??= await ApiClientManager.instance.getOpenRestyApi();
    return _api!;
  }

  Future<OpenrestyStatus?> getStatus() async {
    final serverKey = await readQueryServerKey();
    return _cache.run<OpenrestyStatus?>(
      key: _key(serverKey, 'status'),
      ttl: ReadQueryTtl.list,
      load: () async => (await (await _ensureApi()).getOpenRestyStatus()).data,
    );
  }

  Future<OpenrestyBuildConfig?> getModules() async {
    final serverKey = await readQueryServerKey();
    return _cache.run<OpenrestyBuildConfig?>(
      key: _key(serverKey, 'modules'),
      ttl: ReadQueryTtl.metadata,
      load: () async =>
          (await (await _ensureApi()).getOpenRestyModules()).data,
    );
  }

  Future<OpenrestyHttpsConfig?> getHttps() async {
    final serverKey = await readQueryServerKey();
    return _cache.run<OpenrestyHttpsConfig?>(
      key: _key(serverKey, 'https'),
      ttl: ReadQueryTtl.metadata,
      load: () async => (await (await _ensureApi()).getOpenRestyHttps()).data,
    );
  }

  Future<OpenrestyFile?> getConfig() async {
    final serverKey = await readQueryServerKey();
    return _cache.run<OpenrestyFile?>(
      key: _key(serverKey, 'config'),
      ttl: ReadQueryTtl.metadata,
      load: () async => (await (await _ensureApi()).getOpenRestyConfig()).data,
    );
  }

  Future<void> updateHttps(OpenrestyDefaultHttpsUpdateRequest request) async {
    final api = await _ensureApi();
    await api.updateOpenRestyHttps(request);
    await _invalidate();
  }

  Future<void> updateModules(OpenrestyModuleUpdateRequest request) async {
    final api = await _ensureApi();
    await api.updateOpenRestyModules(request);
    await _invalidate();
  }

  Future<void> updateConfig(OpenrestyConfigFileUpdateRequest request) async {
    final api = await _ensureApi();
    await api.updateOpenRestyConfigByFile(request);
    await _invalidate();
  }

  Future<void> build(OpenrestyBuildRequest request) async {
    final api = await _ensureApi();
    await api.buildOpenResty(request);
    await _invalidate();
  }

  Future<List<OpenrestyParam>> getScope(OpenrestyScopeRequest request) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<OpenrestyParam>>(
      key: _key(serverKey, 'scope|${jsonEncode(request.toJson())}'),
      ttl: ReadQueryTtl.metadata,
      load: () async =>
          (await (await _ensureApi()).getOpenRestyScope(request)).data ??
          const [],
    );
  }
}
