import 'package:onepanel_client/data/models/host_network_models.dart';
import 'package:onepanel_client/data/repositories/host_network_repository.dart';

/// 主机网络业务服务：封装批量可达性检查（按 16 条分批）与参数校验。
class HostNetworkService {
  HostNetworkService({HostNetworkRepository? repository})
      : _repository = repository ?? HostNetworkRepository();

  final HostNetworkRepository _repository;

  Future<HostNetworkOverview> getOverview() => _repository.getOverview();

  Future<void> addAddress(HostNetworkAddressChange request) =>
      _repository.addAddress(request);

  Future<void> deleteAddress(HostNetworkAddressChange request) =>
      _repository.deleteAddress(request);

  Future<void> addRoute(HostNetworkRouteChange request) =>
      _repository.addRoute(request);

  Future<void> deleteRoute(HostNetworkRouteChange request) =>
      _repository.deleteRoute(request);

  Future<HostNetworkRouteCheck> checkRoute(HostNetworkRoute route) =>
      _repository.checkRoute(route);

  /// 批量检测路由可达性，超过服务端单次 16 条上限时自动分段请求。
  Future<List<HostNetworkRouteCheck>> checkRoutes(
    List<HostNetworkRoute> routes,
  ) async {
    if (routes.isEmpty) {
      return const <HostNetworkRouteCheck>[];
    }
    const maxBatch = HostNetworkRouteBatchCheck.maxBatchSize;
    final results = <HostNetworkRouteCheck>[];
    for (var offset = 0; offset < routes.length; offset += maxBatch) {
      final end = (offset + maxBatch < routes.length)
          ? offset + maxBatch
          : routes.length;
      final chunk = routes.sublist(offset, end);
      final chunkResults = await _repository.checkRoutesBatch(chunk);
      results.addAll(chunkResults);
    }
    return results;
  }
}
