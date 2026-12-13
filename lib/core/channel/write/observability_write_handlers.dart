import 'dart:convert';

import '../../../data/models/alert_models.dart';
import '../../../data/repositories/alert_repository.dart';
import '../../../features/alert/alert_types.dart';
import '../../../features/monitoring/monitoring_service.dart';
import '../../services/logger/logger_service.dart';
import '../native_alert_payloads.dart';
import 'write_channel_support.dart';

/// 写通道可观测域：告警任务的建立、修改、删除、启停与日志清理，
/// 通知渠道的保存、删除、启停与测试，监控设置保存与历史数据清理。
class NativeChannelObservabilityWriteHandlers {
  // ── 告警中心 ────────────────────────────────────────────────────────────

  /// 创建告警任务。参数：
  /// `{type, title, methods: [String], cycle?, count?, interval?, sendCount?, advancedParams?}`
  static Future<Map<String, dynamic>> createAlertRule(dynamic arguments) async {
    try {
      final fields = _alertRuleFields(arguments, requireId: false);
      if (fields is Map<String, dynamic>) return fields;
      final input = fields as _AlertRuleInput;
      await AlertRepository().createAlert(AlertCreate(
        type: input.type,
        method: input.method,
        cycle: input.cycle,
        count: input.count,
        interval: input.interval,
        status: 'Enable',
        title: input.title,
        sendCount: input.sendCount,
        advancedParams: input.advancedParams,
      ));
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'createAlertRule failed: $e');
      return writeError(e);
    }
  }

  /// 更新告警任务。参数在创建参数基础上增加 `{id: int, status?: String}`。
  static Future<Map<String, dynamic>> updateAlertRule(dynamic arguments) async {
    try {
      final fields = _alertRuleFields(arguments, requireId: true);
      if (fields is Map<String, dynamic>) return fields;
      final input = fields as _AlertRuleInput;
      await AlertRepository().updateAlert(AlertUpdate(
        id: input.id!,
        type: input.type,
        method: input.method,
        cycle: input.cycle,
        count: input.count,
        interval: input.interval,
        title: input.title,
        sendCount: input.sendCount,
        advancedParams: input.advancedParams,
        status: (arguments['status'] as String? ?? '').trim().isEmpty
            ? null
            : (arguments['status'] as String).trim(),
      ));
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateAlertRule failed: $e');
      return writeError(e);
    }
  }

  /// 删除告警任务。参数：`{id: int}`。
  static Future<Map<String, dynamic>> deleteAlertRule(dynamic arguments) async {
    try {
      final id = int.tryParse('${arguments?['id'] ?? ''}');
      if (id == null || id <= 0) {
        return <String, dynamic>{'success': false, 'error': 'id is required'};
      }
      await AlertRepository().deleteAlert(id);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteAlertRule failed: $e');
      return writeError(e);
    }
  }

  /// 启用或停用告警任务。参数：`{id: int, enable: bool}`。
  static Future<Map<String, dynamic>> toggleAlertRule(dynamic arguments) async {
    try {
      final id = int.tryParse('${arguments?['id'] ?? ''}');
      if (id == null || id <= 0) {
        return <String, dynamic>{'success': false, 'error': 'id is required'};
      }
      final enable = arguments?['enable'] as bool? ?? false;
      await AlertRepository().updateAlertStatus(id, enable ? 'Enable' : 'Disable');
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'toggleAlertRule failed: $e');
      return writeError(e);
    }
  }

  /// 清空告警日志。参数：`{}`。
  static Future<Map<String, dynamic>> cleanAlertLogs(dynamic arguments) async {
    try {
      await AlertRepository().cleanLogs();
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'cleanAlertLogs failed: $e');
      return writeError(e);
    }
  }

  /// 保存通知渠道。参数：
  /// `{id?, type, title, status?, sender?, userName?, password?, passwordAction?,
  ///   host?, port?, encryption?, recipient?, webhookUrl?, preset?, bodyType?,
  ///   template?, headers?: [{key,value}], formPairs?: [{key,value}]}`
  static Future<Map<String, dynamic>> saveAlertChannel(
      dynamic arguments) async {
    try {
      final type = (arguments?['type'] as String? ?? '').trim();
      final title = (arguments?['title'] as String? ?? '').trim();
      if (type.isEmpty || title.isEmpty) {
        return <String, dynamic>{
          'success': false,
          'error': 'type and title are required',
        };
      }
      final id = int.tryParse('${arguments?['id'] ?? 0}') ?? 0;
      final config = alertChannelConfig(arguments as Map);
      await AlertRepository().saveConfig(AlertConfigUpdate(
        id: id,
        type: type,
        title: title,
        config: jsonEncode(config),
        status: (arguments['status'] as String? ?? 'Enable').trim(),
        displayName: title,
      ));
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'saveAlertChannel failed: $e');
      return writeError(e);
    }
  }

  /// 删除通知渠道。参数：`{id: int}`。
  static Future<Map<String, dynamic>> deleteAlertChannel(
      dynamic arguments) async {
    try {
      final id = int.tryParse('${arguments?['id'] ?? ''}');
      if (id == null || id <= 0) {
        return <String, dynamic>{'success': false, 'error': 'id is required'};
      }
      await AlertRepository().deleteConfig(id);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteAlertChannel failed: $e');
      return writeError(e);
    }
  }

  /// 启用或停用通知渠道。参数：`{id: int, enable: bool}`。
  static Future<Map<String, dynamic>> toggleAlertChannel(
      dynamic arguments) async {
    try {
      final id = int.tryParse('${arguments?['id'] ?? ''}');
      if (id == null || id <= 0) {
        return <String, dynamic>{'success': false, 'error': 'id is required'};
      }
      final enable = arguments?['enable'] as bool? ?? false;
      await AlertRepository().updateConfigStatus(id, enable ? 'Enable' : 'Disable');
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'toggleAlertChannel failed: $e');
      return writeError(e);
    }
  }

  /// 测试通知渠道。参数与保存渠道相同。
  ///
  /// 返回 `success` 表示测试是否通过，`message` 与 `response` 为服务端结果。
  static Future<Map<String, dynamic>> testAlertChannel(
      dynamic arguments) async {
    try {
      final type = (arguments?['type'] as String? ?? '').trim();
      if (type.isEmpty) {
        return <String, dynamic>{'success': false, 'error': 'type is required'};
      }
      final request = alertChannelTestRequest(arguments as Map);
      final result = await AlertRepository().testConfig(request);
      return alertConfigTestResultPayload(result);
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'testAlertChannel failed: $e');
      return writeError(e);
    }
  }

  /// 校验并解析告警任务表单字段。
  ///
  /// 返回记录时字段顺序为：type、method、cycle、count、interval、title、
  /// sendCount、advancedParams、id；校验失败时直接返回失败结构。
  static Object _alertRuleFields(
    dynamic arguments, {
    required bool requireId,
  }) {
    final type = (arguments?['type'] as String? ?? '').trim();
    final title = (arguments?['title'] as String? ?? '').trim();
    final methods = (arguments?['methods'] as List?)
            ?.map((method) => '$method'.trim())
            .where((method) => method.isNotEmpty)
            .toList(growable: false) ??
        const <String>[];
    final id = int.tryParse('${arguments?['id'] ?? ''}');
    if (type.isEmpty || title.isEmpty || methods.isEmpty) {
      return <String, dynamic>{
        'success': false,
        'error': 'type, title and methods are required',
      };
    }
    if (requireId && (id == null || id <= 0)) {
      return <String, dynamic>{'success': false, 'error': 'id is required'};
    }
    final cycle = int.tryParse('${arguments?['cycle'] ?? ''}');
    final count = int.tryParse('${arguments?['count'] ?? ''}');
    final interval = int.tryParse('${arguments?['interval'] ?? ''}');
    final sendCount = int.tryParse('${arguments?['sendCount'] ?? ''}');
    final advancedParams =
        (arguments?['advancedParams'] as String? ?? '').trim();
    return _AlertRuleInput(
      type: type,
      method: methods.join(','),
      cycle: AlertRuleTypes.needsCycleDays(type) ? cycle : null,
      count: AlertRuleTypes.needsThreshold(type) ? count : null,
      interval: AlertRuleTypes.needsInterval(type) ? interval : null,
      title: title,
      sendCount: sendCount ?? 1,
      advancedParams: advancedParams.isEmpty ? null : advancedParams,
      id: id,
    );
  }

  // ── 监控中心 ────────────────────────────────────────────────────────────

  /// 保存监控设置。参数：
  /// `{enabled: bool, interval: int, retention: int, defaultNetwork?: String, defaultIO?: String}`
  static Future<Map<String, dynamic>> updateMonitoringSettings(
      dynamic arguments) async {
    try {
      final interval = int.tryParse('${arguments?['interval'] ?? ''}');
      final retention = int.tryParse('${arguments?['retention'] ?? ''}');
      if (interval == null || interval <= 0 || retention == null || retention <= 0) {
        return <String, dynamic>{
          'success': false,
          'error': 'interval and retention must be positive',
        };
      }
      final updated = await MonitoringService().updateSetting(
        interval: interval,
        retention: retention,
        enabled: arguments?['enabled'] as bool? ?? false,
        defaultNetwork:
            (arguments?['defaultNetwork'] as String? ?? '').trim().isEmpty
                ? null
                : (arguments?['defaultNetwork'] as String).trim(),
        defaultIO: (arguments?['defaultIO'] as String? ?? '').trim().isEmpty
            ? null
            : (arguments?['defaultIO'] as String).trim(),
      );
      if (!updated) {
        return <String, dynamic>{
          'success': false,
          'error': 'monitor settings were not saved',
        };
      }
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateMonitoringSettings failed: $e');
      return writeError(e);
    }
  }

  /// 清理监控历史数据。参数：`{}`。
  static Future<Map<String, dynamic>> cleanMonitoringData(
      dynamic arguments) async {
    try {
      final cleaned = await MonitoringService().cleanData();
      if (!cleaned) {
        return <String, dynamic>{
          'success': false,
          'error': 'monitor data was not cleaned',
        };
      }
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'cleanMonitoringData failed: $e');
      return writeError(e);
    }
  }
}

/// 告警任务表单校验后的字段集合。
class _AlertRuleInput {
  const _AlertRuleInput({
    required this.type,
    required this.method,
    required this.title,
    required this.sendCount,
    this.cycle,
    this.count,
    this.interval,
    this.advancedParams,
    this.id,
  });

  final String type;
  final String method;
  final String title;
  final int sendCount;
  final int? cycle;
  final int? count;
  final int? interval;
  final String? advancedParams;
  final int? id;
}
