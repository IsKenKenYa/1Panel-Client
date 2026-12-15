import '../../../data/models/app_models.dart';
import 'package:onepanel_client/core/services/runtimes/runtime_service.dart';
import '../../services/logger/logger_service.dart';
import 'write_channel_support.dart';
import 'write_channel_services.dart';

/// 写通道应用域：应用商店应用的启停、重启、更新、卸载与安装，运行环境操作。
class NativeChannelAppWriteHandlers {
  /// 启动应用。参数：`{installId: int}`
  static Future<Map<String, dynamic>> startApp(dynamic arguments) async {
    try {
      final installId = writeInt(arguments['installId']);
      final service = writeAppService();
      await service.operateApp(installId, 'start');
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'startApp failed: $e');
      return writeError(e);
    }
  }

  /// 停止应用。参数：`{installId: int}`
  static Future<Map<String, dynamic>> stopApp(dynamic arguments) async {
    try {
      final installId = writeInt(arguments['installId']);
      final service = writeAppService();
      await service.operateApp(installId, 'stop');
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'stopApp failed: $e');
      return writeError(e);
    }
  }

  /// 重启应用。参数：`{installId: int}`
  static Future<Map<String, dynamic>> restartApp(dynamic arguments) async {
    try {
      final installId = writeInt(arguments['installId']);
      final service = writeAppService();
      await service.operateApp(installId, 'restart');
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'restartApp failed: $e');
      return writeError(e);
    }
  }

  /// 更新应用。参数：`{installId: String}`
  static Future<Map<String, dynamic>> updateApp(dynamic arguments) async {
    try {
      final installId = arguments['installId'].toString();
      final service = writeAppService();
      await service.updateApp(installId);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateApp failed: $e');
      return writeError(e);
    }
  }

  /// 卸载应用。参数：`{installId: String}`
  static Future<Map<String, dynamic>> uninstallApp(dynamic arguments) async {
    try {
      final installId = arguments['installId'].toString();
      final service = writeAppService();
      await service.uninstallApp(installId);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'uninstallApp failed: $e');
      return writeError(e);
    }
  }

  /// 安装应用商店应用（WinUI3 首个场景：OpenResty）。
  /// 两种参数形态：
  /// - `{appKey, version?, name?}`：按 appKey 解析到 detail 再安装，
  ///   params 取表单字段默认值（等价对话框 _paramControllers 初始化语义）。
  /// - `{appDetailId, name, type, params?, containerName?, cpuQuota?,
  ///    memoryLimit?, memoryUnit?, services?}`：直接按 detail id 安装，
  ///   高级选项直传（iOS 走查批次行级对齐的调用形态）。
  /// 返回：`{success: true, appId: <安装返回 id 或 0>}`。
  static Future<Map<String, dynamic>> installApp(dynamic arguments) async {
    try {
      final service = writeAppService();
      final appDetailIdRaw = arguments['appDetailId'];
      final requestedName = (arguments['name'] as String? ?? '').trim();
      String appType = (arguments['type'] as String?) ?? 'app';
      int? detailId;
      Map<String, dynamic> paramsMap =
          (arguments['params'] as Map?)?.cast<String, dynamic>() ?? {};

      if (appDetailIdRaw != null) {
        detailId = writeInt(appDetailIdRaw);
      } else {
        final appKey = (arguments['appKey'] as String? ?? '').trim();
        if (appKey.isEmpty) {
          return {'success': false, 'error': 'appKey is required'};
        }
        final app = await service.getAppByKey(appKey);
        if ((app.key ?? '').isEmpty || app.id == null) {
          return {'success': false, 'error': 'app not found: $appKey'};
        }
        final requestedVersion = (arguments['version'] as String? ?? '').trim();
        final versions = app.versions ?? const <String>[];
        final version = requestedVersion.isNotEmpty
            ? requestedVersion
            : (versions.isNotEmpty ? versions.first : '');
        if (version.isEmpty) {
          return {'success': false, 'error': 'no versions available: $appKey'};
        }

        // 与 MDUI3 安装对话框同链路：getAppDetail 返回的 id 即 appDetailId，
        // params 取表单字段默认值；无表单字段时不传 params 直接安装。
        final detail = await service.getAppDetail(
          '${app.id}',
          version,
          app.type ?? 'app',
        );
        if (detail.id == null) {
          return {'success': false, 'error': 'app detail not found: $appKey'};
        }
        detailId = detail.id;
        appType = app.type ?? 'app';
        for (final field in detail.params?.formFields ?? const <AppFormField>[]) {
          paramsMap[field.envKey] = field.defaultValue?.toString() ?? '';
        }
        if (requestedName.isNotEmpty) {
          arguments = <String, dynamic>{
            ...(arguments as Map).cast<String, dynamic>(),
            'name': requestedName,
          };
        }
      }
      if (detailId == null) {
        return {'success': false, 'error': 'app detail not found'};
      }

      final cpuQuotaRaw = arguments['cpuQuota'];
      final memoryLimitRaw = arguments['memoryLimit'];
      final info = await service.installApp(AppInstallCreateRequest(
        appDetailId: detailId,
        name: requestedName.isNotEmpty ? requestedName : 'app',
        type: appType,
        advanced: arguments['advanced'] as bool? ?? false,
        containerName: arguments['containerName'] as String?,
        cpuQuota:
            cpuQuotaRaw == null ? null : double.tryParse(cpuQuotaRaw.toString()),
        memoryLimit: memoryLimitRaw == null
            ? null
            : double.tryParse(memoryLimitRaw.toString()),
        memoryUnit: (arguments['memoryUnit'] as String?) ?? 'MB',
        services: (arguments['services'] as Map?)?.cast<String, String>(),
        // 服务端对 params/taskID 为 null 时 POST /apps/install 返回 500
        // （2026-09-08 生产面板实测）：params 必须是空对象而非 null，
        // taskID 必须是唯一时间戳字符串（上游前端同语义）。
        params: paramsMap,
        taskID: DateTime.now().millisecondsSinceEpoch.toString(),
        hostMode: false,
        allowPort: true,
      ));
      return {'success': true, 'appId': info.id ?? 0};
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'installApp failed: $e');
      return writeError(e);
    }
  }

  // ── 运行环境操作 ────────────────────────────────────────────────────────

  /// 运行环境启停重启。参数：`{id: int, operation: start|stop|restart}`
  static Future<Map<String, dynamic>> operateRuntime(dynamic arguments) async {
    try {
      final id = int.tryParse('${arguments?['id'] ?? ''}');
      final operation = (arguments?['operation'] as String? ?? '').trim();
      const allowed = <String>{'start', 'stop', 'restart'};
      if (id == null || id <= 0) {
        return <String, dynamic>{'success': false, 'error': 'id is required'};
      }
      if (!allowed.contains(operation)) {
        return <String, dynamic>{
          'success': false,
          'error': 'Unsupported operation: $operation',
        };
      }
      await RuntimeService().operateRuntime(id, operation);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'operateRuntime failed: $e');
      return writeError(e);
    }
  }
}
