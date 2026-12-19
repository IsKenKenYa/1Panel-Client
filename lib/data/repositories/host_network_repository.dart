import 'package:kenpanel_cache/read_query_cache.dart';
import 'package:onepanel_client/api/v2/host_network_v2.dart';
import 'package:onepanel_client/core/cache/read_query_scope.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/data/models/host_network_models.dart';

/// 主机网络数据仓库，封装 1Panel v2.6.1 `/hosts/network/*` 读写。
class HostNetworkRepository {
  HostNetworkRepository({
    ApiClientManager? clientManager,
    HostNetworkV2Api? api,
    ReadQueryCache? cache,
  })  : _clientManager = clientManager ?? ApiClientManager.instance,
        _api = api,
        _cache = cache ?? ReadQueryCache.instance;

  final ApiClientManager _clientManager;
  final ReadQueryCache _cache;
  HostNetworkV2Api? _api;

  String _key(String serverKey, String resource) =>
      readQueryKey(serverKey, 'host_network', resource);

  Future<void> _invalidate() async {
    _cache.invalidatePrefix(_key(await readQueryServerKey(), ''));
  }

  Future<HostNetworkV2Api> _ensureApi() async {
    return _api ??= HostNetworkV2Api(await _clientManager.getCurrentClient());
  }

  Future<HostNetworkOverview> getOverview() async {
    final serverKey = await readQueryServerKey();
    return _cache.run<HostNetworkOverview>(
      key: _key(serverKey, 'overview'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _ensureApi();
        final response = await api.getOverview();
        return response.data ?? const HostNetworkOverview();
      },
    );
  }

  Future<void> addAddress(HostNetworkAddressChange request) async {
    final api = await _ensureApi();
    await api.addAddress(request);
    await _invalidate();
  }

  Future<void> deleteAddress(HostNetworkAddressChange request) async {
    final api = await _ensureApi();
    await api.deleteAddress(request);
    await _invalidate();
  }

  Future<void> addRoute(HostNetworkRouteChange request) async {
    final api = await _ensureApi();
    await api.addRoute(request);
    await _invalidate();
  }

  Future<void> deleteRoute(HostNetworkRouteChange request) async {
    final api = await _ensureApi();
    await api.deleteRoute(request);
    await _invalidate();
  }

  Future<HostNetworkRouteCheck> checkRoute(HostNetworkRoute route) async {
    final api = await _ensureApi();
    final response = await api.checkRoute(route);
    return response.data ?? const HostNetworkRouteCheck();
  }

  Future<List<HostNetworkRouteCheck>> checkRoutesBatch(
    List<HostNetworkRoute> routes,
  ) async {
    final api = await _ensureApi();
    final response = await api.checkRoutesBatch(
      HostNetworkRouteBatchCheck(routes: routes),
    );
    return response.data ?? const <HostNetworkRouteCheck>[];
  }
}
