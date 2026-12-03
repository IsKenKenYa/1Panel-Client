import 'package:dio/dio.dart';

import '../../core/config/api_constants.dart';
import '../../core/network/dio_client.dart';
import '../../data/models/common_models.dart';
import '../../data/models/logs_models.dart';
import '../../data/models/system_log_models.dart';
import 'api_response_parser.dart';

/// 1Panel 日志查询客户端。
///
/// 覆盖登录日志、操作日志、系统日志文件与系统日志读取。容器日志、编排日志与定时
/// 任务记录日志由各自的客户端负责，这里不再重复实现。
class LogsV2Api {
  LogsV2Api(this._client);

  final DioClient _client;

  Future<Response<PageResult<LoginLogEntry>>> searchLoginLogs(
    LoginLogSearchRequest request,
  ) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/core/logs/login'),
      data: request.toJson(),
    );
    return Response<PageResult<LoginLogEntry>>(
      data: PageResult.fromJson(
        ApiResponseParser.asMap(response.data),
        (dynamic item) => LoginLogEntry.fromJson(item as Map<String, dynamic>),
      ),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  Future<Response<PageResult<OperationLogEntry>>> searchOperationLogs(
    OperationLogSearchRequest request,
  ) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/core/logs/operation'),
      data: request.toJson(),
    );
    return Response<PageResult<OperationLogEntry>>(
      data: PageResult.fromJson(
        ApiResponseParser.asMap(response.data),
        (dynamic item) =>
            OperationLogEntry.fromJson(item as Map<String, dynamic>),
      ),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  Future<Response<void>> cleanLogs(LogsCleanRequest request) {
    return _client.post<void>(
      ApiConstants.buildApiPath('/core/logs/clean'),
      data: request.toJson(),
    );
  }

  Future<Response<List<String>>> getSystemLogFiles() async {
    final response = await _client.get<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/logs/system/files'),
    );
    final rawItems = ApiResponseParser.asList(response.data);
    return Response<List<String>>(
      data: rawItems.map((dynamic item) => item.toString()).toList(
            growable: false,
          ),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  /// `GET /logs/system/status`：日志来源、版本与关键字筛选能力。
  Future<Response<SystemLogStatus>> getSystemLogStatus() async {
    final response = await _client.get<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/logs/system/status'),
    );
    return Response<SystemLogStatus>(
      data: SystemLogStatus.fromJson(
        ApiResponseParser.asMap(response.data),
      ),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  /// `GET /logs/system/services`：正在运行的服务名，用于筛选下拉。
  Future<Response<List<String>>> getRunningServices() async {
    final response = await _client.get<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/logs/system/services'),
    );
    final rawItems = ApiResponseParser.asList(response.data);
    return Response<List<String>>(
      data: rawItems.map((dynamic item) => item.toString()).toList(
            growable: false,
          ),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }

  /// `POST /logs/system/read`：游标分页读取宿主系统日志。
  Future<Response<SystemLogPage>> readSystemLogs(
    SystemLogSearch request,
  ) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiConstants.buildApiPath('/logs/system/read'),
      data: request.toJson(),
    );
    return Response<SystemLogPage>(
      data: SystemLogPage.fromJson(
        ApiResponseParser.asMap(response.data),
      ),
      statusCode: response.statusCode,
      statusMessage: response.statusMessage,
      requestOptions: response.requestOptions,
    );
  }
}
