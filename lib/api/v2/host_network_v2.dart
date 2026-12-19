import 'package:dio/dio.dart';

import '../../core/config/api_constants.dart';
import '../../core/network/dio_client.dart';
import '../../data/models/host_network_models.dart';
import 'api_response_parser.dart';

/// 1Panel v2.6.1 主机网络接口客户端（`/hosts/network/*`）。
class HostNetworkV2Api {
  HostNetworkV2Api(this._client);

  final DioClient _client;

  /// 获取主机网卡、地址与路由总览（GET /hosts/network）。
  Future<Response<HostNetworkOverview>> getOverview() async {
    final response = await _client.get<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/hosts/network'),
    );
    return Response<HostNetworkOverview>(
      data: HostNetworkOverview.fromJson(
        ApiResponseParser.asMap(response.data),
      ),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  /// 为指定网卡添加地址（POST /hosts/network/address）。
  Future<Response<void>> addAddress(HostNetworkAddressChange request) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/hosts/network/address'),
      data: request.toJson(),
    );
  }

  /// 从指定网卡移除地址（POST /hosts/network/address/del）。
  Future<Response<void>> deleteAddress(HostNetworkAddressChange request) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/hosts/network/address/del'),
      data: request.toJson(),
    );
  }

  /// 添加静态路由（POST /hosts/network/routes）。
  Future<Response<void>> addRoute(HostNetworkRouteChange request) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/hosts/network/routes'),
      data: request.toJson(),
    );
  }

  /// 移除静态路由（POST /hosts/network/routes/del）。
  Future<Response<void>> deleteRoute(HostNetworkRouteChange request) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/hosts/network/routes/del'),
      data: request.toJson(),
    );
  }

  /// 检查单条路由可达性（POST /hosts/network/routes/check）。
  Future<Response<HostNetworkRouteCheck>> checkRoute(
    HostNetworkRoute route,
  ) async {
    route.validate();
    final response = await _client.post<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/hosts/network/routes/check'),
      data: route.toJson(),
    );
    return Response<HostNetworkRouteCheck>(
      data: HostNetworkRouteCheck.fromJson(
        ApiResponseParser.asMap(response.data),
      ),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  /// 批量检查路由可达性（POST /hosts/network/routes/check/batch，最多 16 条）。
  Future<Response<List<HostNetworkRouteCheck>>> checkRoutesBatch(
    HostNetworkRouteBatchCheck request,
  ) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/hosts/network/routes/check/batch'),
      data: request.toJson(),
    );
    final rawItems = ApiResponseParser.asList(response.data);
    return Response<List<HostNetworkRouteCheck>>(
      data: rawItems
          .whereType<Map>()
          .map(
            (item) => HostNetworkRouteCheck.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(growable: false),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }
}
