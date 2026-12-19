import 'package:dio/dio.dart';

import '../../core/config/api_constants.dart';
import '../../core/network/dio_client.dart';
import '../../core/network/network_exceptions.dart';
import '../../data/models/common_models.dart';
import '../../data/models/disk_management_models.dart';
import '../../data/models/host_asset_models.dart';
import '../../data/models/host_models.dart';
import '../../data/models/host_tree_models.dart';
import 'api_response_parser.dart';

/// 1Panel host management API client.
///
/// Supports CRUD, connection testing, and tree queries. Host CRUD routes are
/// documented at `/hosts/*`（`agent/router/ro_host.go`），面板 core 把
/// `/api/v2/hosts/*` 转发到本地 agent；诊断接口优先走 core 路由
/// `/core/hosts/diagnostics/*`，旧服务端只有 agent 路由时回退。
class HostV2Api {
  HostV2Api(this._client);

  final DioClient _client;

  bool _shouldFallbackToLegacy(Object error) {
    if (error is EndpointNotFoundException) {
      return true;
    }
    int? statusCode;
    if (error is DioException) {
      statusCode = error.response?.statusCode;
    } else if (error is NetworkException) {
      // DioClient 统一将 DioException 转换为 NetworkException 子类抛出，
      // 404/405 场景实际以 HttpException 形态到达这里。
      statusCode = error.statusCode;
    }
    return statusCode == 404 || statusCode == 405;
  }

  /// POST 版本的主路径与旧路径回退，用于 core 与 agent 诊断路由的差异。
  Future<Response<T>> _postWithLegacyFallback<T>({
    required String primaryPath,
    required String legacyPath,
    Object? data,
  }) async {
    try {
      return await _client.post<T>(
        ApiConstants.buildApiPath(primaryPath),
        data: data,
      );
    } catch (error) {
      if (!_shouldFallbackToLegacy(error)) {
        rethrow;
      }
      return _client.post<T>(
        ApiConstants.buildApiPath(legacyPath),
        data: data,
      );
    }
  }

  /// GET 版本的主路径与旧路径回退，响应体交给调用方转换。
  Future<Response<T>> _getWithLegacyFallback<T>({
    required String primaryPath,
    required String legacyPath,
    required T Function(dynamic data) parse,
  }) async {
    Response<Map<String, dynamic>> raw;
    try {
      raw = await _client.get<Map<String, dynamic>>(
        ApiConstants.buildApiPath(primaryPath),
      );
    } catch (error) {
      if (!_shouldFallbackToLegacy(error)) {
        rethrow;
      }
      raw = await _client.get<Map<String, dynamic>>(
        ApiConstants.buildApiPath(legacyPath),
      );
    }
    return Response<T>(
      data: parse(raw.data),
      statusCode: raw.statusCode,
      statusMessage: raw.statusMessage,
      requestOptions: raw.requestOptions,
    );
  }

  Future<Response<void>> createHost(HostCreate request) {
    return createHostAsset(_toHostOperate(request));
  }

  Future<Response<void>> createHostAsset(HostOperate request) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/hosts'),
      data: request.toJson(),
    );
  }

  Future<Response<void>> deleteHost(OperateByIDs request) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/hosts/del'),
      data: request.toJson(),
    );
  }

  Future<Response<HostInfo>> updateHost(HostUpdate request) {
    return updateHostAsset(_toHostOperate(request, id: request.id));
  }

  Future<Response<HostInfo>> updateHostAsset(HostOperate request) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/hosts/update'),
      data: request.toJson(),
    );
    return Response<HostInfo>(
      data: HostInfo.fromJson(ApiResponseParser.asMap(response.data)),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  Future<Response<PageResult<HostInfo>>> searchHosts(HostSearch request) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/hosts/search'),
      data: request.toJson(),
    );
    return Response<PageResult<HostInfo>>(
      data: PageResult.fromJson(
        ApiResponseParser.asMap(response.data),
        (dynamic item) => HostInfo.fromJson(item as Map<String, dynamic>),
      ),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  Future<Response<PageResult<HostInfo>>> searchHostAssets(
    HostSearchRequest request,
  ) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/hosts/search'),
      data: request.toJson(),
    );
    return Response<PageResult<HostInfo>>(
      data: PageResult.fromJson(
        ApiResponseParser.asMap(response.data),
        (dynamic item) => HostInfo.fromJson(item as Map<String, dynamic>),
      ),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  Future<Response<HostInfo>> getHostById(int id) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/hosts/info'),
      data: OperateByID(id: id).toJson(),
    );
    return Response<HostInfo>(
      data: HostInfo.fromJson(ApiResponseParser.asMap(response.data)),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  Future<Response<List<Map<String, dynamic>>>> getHostTree(
    SearchWithPage request,
  ) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/hosts/tree'),
      data: request.toJson(),
    );
    final rawItems = ApiResponseParser.asList(response.data);
    return Response<List<Map<String, dynamic>>>(
      data: rawItems.whereType<Map<String, dynamic>>().toList(growable: false),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  Future<Response<List<HostTreeNode>>> getHostAssetTree({
    String? info,
  }) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/hosts/tree'),
      data: <String, dynamic>{'info': info ?? ''},
    );
    final rawItems = ApiResponseParser.asList(response.data);
    return Response<List<HostTreeNode>>(
      data: rawItems
          .whereType<Map<String, dynamic>>()
          .map(HostTreeNode.fromJson)
          .toList(growable: false),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  Future<Response<bool>> testHostByInfo(HostCreate request) {
    return testHostAssetByInfo(_toHostConnTest(request));
  }

  Future<Response<bool>> testHostAssetByInfo(HostConnTest request) async {
    try {
      final response = await _client.post<Map<String, dynamic>>(
        ApiConstants.buildApiPath('/hosts/test/byinfo'),
        data: request.toJson(),
      );
      return Response<bool>(
        data: ApiResponseParser.asPrimitive<bool>(response.data) ?? false,
        statusCode: response.statusCode,
        statusMessage: response.statusMessage,
        requestOptions: response.requestOptions,
      );
    } on DioException catch (error) {
      if (error.response?.statusCode == 500) {
        final message = _extractServerErrorMessage(error.response?.data);
        throw ServerException(
          message.isNotEmpty ? message : 'Host connection test failed',
          statusCode: 500,
          requestOptions: error.requestOptions,
        );
      }
      rethrow;
    }
  }

  /// 获取主机用户名列表（POST /hosts/users）。
  Future<Response<List<String>>> listHostUsers() async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/hosts/users'),
      data: const <String, dynamic>{},
    );
    final rawItems = ApiResponseParser.asList(response.data);
    return Response<List<String>>(
      data: rawItems
          .map((dynamic item) => item.toString())
          .toList(growable: false),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  /// 检查磁盘分区工具依赖（GET /hosts/disks/dependencies）。
  Future<Response<PartitionDependencies>> getPartitionDependencies() async {
    final response = await _client.get<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/hosts/disks/dependencies'),
    );
    return Response<PartitionDependencies>(
      data: PartitionDependencies.fromJson(
        ApiResponseParser.asMap(response.data),
      ),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  String _extractServerErrorMessage(dynamic data) {
    if (data is Map) {
      final msg = data['message']?.toString().trim() ?? '';
      if (msg.isNotEmpty) return msg;
      final err = data['err']?.toString().trim() ?? '';
      if (err.isNotEmpty) return err;
      final code = data['code']?.toString().trim() ?? '';
      if (code.isNotEmpty) return code;
    }
    return data?.toString().trim() ?? '';
  }

  Future<Response<bool>> testHostById(int id) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/hosts/test/byid'),
      data: OperateByID(id: id).toJson(),
    );
    return Response<bool>(
      data: ApiResponseParser.asPrimitive<bool>(response.data) ?? false,
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  Future<Response<void>> updateHostGroup({
    required int id,
    required int groupId,
  }) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/hosts/update/group'),
      data: <String, dynamic>{
        'id': id,
        'groupID': groupId,
      },
    );
  }

  Future<Response<void>> updateHostAssetGroup(HostGroupChange request) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/hosts/update/group'),
      data: request.toJson(),
    );
  }

  Future<Response<Map<String, dynamic>>> getHostComponent(String name) async {
    final response = await _client.get<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/hosts/components/$name'),
    );
    return Response<Map<String, dynamic>>(
      data: ApiResponseParser.asMap(response.data),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  // ── 诊断与 SSH 日志清理（V2 新增）──

  /// 获取诊断摘要（goroutine/内存等概览）。
  ///
  /// 2.x 主路径为 `/core/hosts/diagnostics/*`，旧服务端只暴露 `/hosts/*`。
  Future<Response<Map<String, dynamic>>> getDiagnosticsSummary() {
    return _getWithLegacyFallback<Map<String, dynamic>>(
      primaryPath: '/core/hosts/diagnostics/summary',
      legacyPath: '/hosts/diagnostics/summary',
      parse: ApiResponseParser.asMap,
    );
  }

  /// 获取 goroutine 转储。
  Future<Response<String>> getDiagnosticsGoroutines() {
    return _getWithLegacyFallback<String>(
      primaryPath: '/core/hosts/diagnostics/goroutines',
      legacyPath: '/hosts/diagnostics/goroutines',
      // goroutine 转储以纯文本返回，同时兼容 `{data: text}` 信封。
      parse: (dynamic payload) =>
          ApiResponseParser.asStringOrNull(payload) ?? payload?.toString() ?? '',
    );
  }

  /// 创建运行时性能剖析（type: heap|cpu|mutex|block|goroutine|trace）。
  Future<Response<void>> createRuntimeProfile({
    required String type,
    int? duration,
  }) {
    return _postWithLegacyFallback<void>(
      primaryPath: '/core/hosts/diagnostics/profiles',
      legacyPath: '/hosts/diagnostics/profiles',
      data: <String, dynamic>{
        'type': type,
        'duration': ?duration,
      },
    );
  }

  HostOperate _toHostOperate(HostCreate request, {int? id}) {
    final hasKeyAuth = request.privateKey?.isNotEmpty ?? false;
    return HostOperate(
      id: id,
      name: request.name,
      groupID: request.groupID == null ? null : int.tryParse(request.groupID!),
      addr: request.address ?? '',
      port: request.port ?? 22,
      user: request.username ?? '',
      authMode: hasKeyAuth ? 'key' : 'password',
      password: request.password,
      privateKey: request.privateKey,
      rememberPassword: !hasKeyAuth && (request.password?.isNotEmpty ?? false),
      description: request.description ?? '',
    );
  }

  HostConnTest _toHostConnTest(HostCreate request) {
    final hasKeyAuth = request.privateKey?.isNotEmpty ?? false;
    return HostConnTest(
      addr: request.address ?? '',
      port: request.port ?? 22,
      user: request.username ?? '',
      authMode: hasKeyAuth ? 'key' : 'password',
      password: request.password,
      privateKey: request.privateKey,
    );
  }
}
