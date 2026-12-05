import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../api/v2/api_response_parser.dart';
import '../../api/v2/monitor_v2.dart' as monitor_api;
import '../../core/network/dio_client.dart';
import '../models/monitor_models.dart';
import '../models/monitoring_runtime_models.dart';
import '../../core/services/logger/logger_service.dart';

const String _monitorRepoPackage = 'data.repositories.monitor_repository';

/// Unified monitoring data repository.
///
/// Provides a single entry point for monitoring data retrieval, avoiding
/// code duplication. Data model classes and parse functions live in
/// `lib/data/models/monitor_models.dart` (architecture review candidate
/// ㉑ -- model responsibility was previously inlined in this repository).
class MonitorRepository {
  const MonitorRepository();

  /// Fetches the current monitoring metrics snapshot.
  Future<MonitorMetricsSnapshot> getCurrentMetrics(DioClient client) async {
    try {
      final now = DateTime.now();
      final startTime = now.subtract(const Duration(hours: 1));

      final response = await monitor_api.MonitorV2Api(client).searchRaw(
        monitor_api.MonitorSearch(
          param: 'all',
          startTime: startTime.toUtc().toIso8601String(),
          endTime: now.toUtc().toIso8601String(),
        ),
      );

      return parseMetricsResponse(response.data, now);
    } catch (e, stack) {
      appLogger.eWithPackage(
        _monitorRepoPackage,
        'getCurrentMetrics failed',
        error: e,
        stackTrace: stack,
      );
      return const MonitorMetricsSnapshot();
    }
  }

  /// Fetches a time series for [param]/[valueKey] over [duration].
  Future<MonitorTimeSeries> getTimeSeries(
    DioClient client,
    String param,
    String valueKey, {
    String? io,
    String? network,
    Duration duration = const Duration(hours: 1),
  }) async {
    try {
      final now = DateTime.now();
      final startTime = now.subtract(duration);

      final response = await monitor_api.MonitorV2Api(client).searchRaw(
        monitor_api.MonitorSearch(
          param: 'all',
          io: io,
          network: network,
          startTime: startTime.toUtc().toIso8601String(),
          endTime: now.toUtc().toIso8601String(),
        ),
      );

      return parseTimeSeriesResponse(response.data, param, valueKey);
    } catch (e, stack) {
      appLogger.eWithPackage(
        _monitorRepoPackage,
        'getTimeSeries failed: param=$param valueKey=$valueKey',
        error: e,
        stackTrace: stack,
      );
      return MonitorTimeSeries.empty(param);
    }
  }

  /// Batch-fetches all monitoring data (current metrics + time series).
  Future<MonitorDataPackage> getMonitorData(
    DioClient client, {
    CancelToken? cancelToken,
    String? io,
    String? network,
    Duration duration = const Duration(hours: 1),
    DateTime? startTime,
    DateTime? endTime,
  }) async {
    final now = endTime ?? DateTime.now();
    final start = startTime ?? now.subtract(duration);

    final response = await monitor_api.MonitorV2Api(client).searchRaw(
      monitor_api.MonitorSearch(
        param: 'all',
        io: io,
        network: network,
        startTime: start.toUtc().toIso8601String(),
        endTime: now.toUtc().toIso8601String(),
      ),
      cancelToken: cancelToken,
    );

    final body = response.data;
    if (body is! Map<String, dynamic> ||
        !body.containsKey('data') ||
        (body['data'] != null && body['data'] is! List)) {
      throw const FormatException('Invalid monitor history response');
    }
    final args = MonitorDataParseArgs(body, now);
    final groups = body['data'] as List?;
    if (groups == null ||
        groups.every((group) =>
            group is Map && ((group['value'] as List?)?.length ?? 0) <= 16)) {
      return parseMonitorDataPackage(args);
    }
    return compute(parseMonitorDataPackage, args);
  }

  /// Fetches GPU information.
  ///
  /// V2 契约：POST /ai/gpu/search 的 data 为 MonitorGPUData Map（时间序列
  /// 数组，见上游 frontend/src/api/interface/ai.ts MonitorGPUData），并非
  /// GPU 列表；旧实现按 List 解析必然失败。这里取各序列最后一个采样点
  /// 还原当前 GPU 状态，并兼容 data 为空 / 字段缺失。
  ///
  /// 上游 service 要求 search 必须携带设备（deviceID/productName），先经
  /// GET /ai/gpu/options 取设备列表；无 GPU 设备时直接返回空，不再发起
  /// 必然 500 的历史查询。
  Future<List<MonitorGpuInfo>> getGPUInfo(DioClient client) async {
    String? deviceId;
    String? productName;
    bool legacy = false;
    final api = monitor_api.MonitorV2Api(client);
    final optionsResponse = await api.getGpuOptionsRaw();
    final optionsPayload = ApiResponseParser.asMap(
      optionsResponse.data,
      fallbackToRootMap: true,
    );
    final chartHide = optionsPayload['chartHide'];
    if (chartHide is List && chartHide.isNotEmpty) {
      final first = Map<String, dynamic>.from(chartHide.first as Map);
      deviceId = (first['deviceID'] as String?)?.trim();
      productName = (first['productName'] as String?)?.trim();
      legacy = first['legacy'] == true;
    }
    if ((deviceId == null || deviceId.isEmpty) &&
        (productName == null || productName.isEmpty)) {
      return [];
    }

    final now = DateTime.now();
    final startTime = now.subtract(const Duration(hours: 1));

    final response = await api.searchGpuRaw({
      'startTime': startTime.toUtc().toIso8601String(),
      'endTime': now.toUtc().toIso8601String(),
      'deviceID': deviceId ?? '',
      'productName': productName ?? '',
      'legacy': legacy,
    });

    if (response.data is Map) {
      final payload = ApiResponseParser.asMap(
        response.data,
        fallbackToRootMap: true,
      );
      return MonitorGpuInfo.listFromGpuSearchData(payload);
    }
    throw const FormatException('Invalid GPU history response');
  }

  /// 读取 GPU 设备选项原始对象。
  Future<Map<String, dynamic>> getGpuOptionsRaw(DioClient client) async {
    final response =
        await monitor_api.MonitorV2Api(client).getGpuOptionsRaw();
    return ApiResponseParser.asMap(response, fallbackToRootMap: true);
  }

  /// 按设备与时间窗读取 GPU 采样序列原始对象。
  Future<Map<String, dynamic>> searchGpuRaw(
    DioClient client,
    Map<String, dynamic> request,
  ) async {
    final response =
        await monitor_api.MonitorV2Api(client).searchGpuRaw(request);
    return ApiResponseParser.asMap(response, fallbackToRootMap: true);
  }

  /// 解析设备选项里的第一台 GPU，没有设备时返回空。
  static ({String deviceId, String productName, bool legacy})? firstGpuDevice(
    Map<String, dynamic> options,
  ) {
    final chartHide = options['chartHide'];
    if (chartHide is! List || chartHide.isEmpty) return null;
    final first = chartHide.first;
    if (first is! Map) return null;
    final deviceId = (first['deviceID'] as String? ?? '').trim();
    final productName = (first['productName'] as String? ?? '').trim();
    if (deviceId.isEmpty && productName.isEmpty) return null;
    return (
      deviceId: deviceId,
      productName: productName,
      legacy: first['legacy'] == true,
    );
  }

  /// Fetches monitoring settings.
  Future<MonitorSetting?> getSetting(DioClient client,
      {bool requireResponse = false}) async {
    try {
      final response = await monitor_api.MonitorV2Api(client).getSettingRaw();
      if (response.data is Map) {
        final payload = ApiResponseParser.asMap(
          response.data,
          fallbackToRootMap: true,
        );
        return MonitorSetting.fromJson(payload);
      }
      if (requireResponse) {
        throw const FormatException('Invalid monitor settings response');
      }
      return null;
    } catch (e, stack) {
      appLogger.eWithPackage(
        _monitorRepoPackage,
        'getSetting failed',
        error: e,
        stackTrace: stack,
      );
      if (requireResponse) rethrow;
      return null;
    }
  }

  /// Updates monitoring settings.
  Future<bool> updateSetting(
    DioClient client, {
    int? interval,
    int? retention,
    bool? enabled,
    String? defaultIO,
    String? defaultNetwork,
  }) async {
    try {
      final updates = <Map<String, dynamic>>[];
      if (interval != null) {
        updates.add({'key': 'MonitorInterval', 'value': interval.toString()});
      }
      if (retention != null) {
        updates.add({'key': 'MonitorStoreDays', 'value': retention.toString()});
      }
      if (enabled != null) {
        updates.add({
          'key': 'MonitorStatus',
          'value': enabled ? 'Enable' : 'Disable',
        });
      }
      if (defaultIO != null) {
        updates.add({'key': 'DefaultIO', 'value': defaultIO});
      }
      if (defaultNetwork != null) {
        updates.add({'key': 'DefaultNetwork', 'value': defaultNetwork});
      }

      final api = monitor_api.MonitorV2Api(client);
      for (final update in updates) {
        await api.updateSettingItem(update);
      }
      return true;
    } catch (e, stack) {
      appLogger.eWithPackage(
        _monitorRepoPackage,
        'updateSetting failed',
        error: e,
        stackTrace: stack,
      );
      rethrow;
    }
  }

  /// Cleans monitoring data.
  Future<bool> cleanData(DioClient client) async {
    try {
      await monitor_api.MonitorV2Api(client).clean();
      return true;
    } catch (e, stack) {
      appLogger.eWithPackage(
        _monitorRepoPackage,
        'cleanData failed',
        error: e,
        stackTrace: stack,
      );
      rethrow;
    }
  }

  /// Fetches the list of network interfaces.
  Future<List<String>> getNetworkOptions(DioClient client,
      {bool requireResponse = false}) async {
    try {
      final response = await monitor_api.MonitorV2Api(client).getNetworkOptions();
      return response.data ?? const ['all'];
    } catch (e, stack) {
      appLogger.eWithPackage(
        _monitorRepoPackage,
        'Failed to load monitor network options',
        error: e,
        stackTrace: stack,
      );
      if (requireResponse) rethrow;
      return const ['all'];
    }
  }

  /// Fetches the list of IO devices.
  Future<List<String>> getIOOptions(DioClient client,
      {bool requireResponse = false}) async {
    try {
      final response = await monitor_api.MonitorV2Api(client).getIoOptions();
      return response.data ?? const ['all'];
    } catch (e, stack) {
      appLogger.eWithPackage(
        _monitorRepoPackage,
        'Failed to load monitor IO options',
        error: e,
        stackTrace: stack,
      );
      if (requireResponse) rethrow;
      return const ['all'];
    }
  }
}
