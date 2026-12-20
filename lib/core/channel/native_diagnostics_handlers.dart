import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../data/models/common_models.dart' show CommandOperate;
import '../../data/repositories/host_asset_repository.dart';
import '../config/api_config.dart';
import '../config/release_channel_config.dart';
import '../network/panel_session_client.dart';
import '../security/app_local_auth_service.dart';
import '../security/app_lock_controller.dart';
import '../security/app_lock_settings_store.dart';
import '../services/commands/command_service.dart';
import '../services/logger/diagnostic_center.dart';
import '../services/logger/log_export_service.dart';
import '../services/logger/log_format.dart';
import '../services/logger/log_sanitizer.dart';
import '../services/logger/logger_service.dart';
import '../services/script_library/script_library_service.dart';
import '../services/server/server_connection_service.dart';
import '../services/storage/storage_transparency_service.dart';
import 'write/write_channel_support.dart';

/// 诊断、存储透明化与跨四端原生复用业务通道分发器。
///
/// 全部调用经由服务层或仓库层，零直接取用 `ApiClientManager.instance.get*Api()`，
/// 零 `lib/features/` 依赖。
class NativeDiagnosticsHandlers {
  NativeDiagnosticsHandlers._();

  static AppLockController? _appLockController;

  /// 可选绑定运行期 [AppLockController]，使 `getAppLockState` /
  /// `updateAppLockSettings` 实时读取会话解锁状态并触发本地认证校验。
  static void bindAppLockController(AppLockController? controller) {
    _appLockController = controller;
  }

  static const int _maxBreadcrumbLength = 80;

  static const Set<String> methods = <String>{
    // 诊断与存储透明化（8）
    'getStorageTransparencySummary',
    'getDiagnosticSummary',
    'recordDiagnosticBreadcrumb',
    'previewSanitizedDiagnosticBundle',
    'exportSanitizedDiagnosticBundle',
    'clearMemoryQueryCache',
    'clearDiagnosticLogs',
    'clearTempCache',
    // 四端原生 UI 补齐业务通道（8）
    'saveCommand',
    'saveScript',
    'deleteScript',
    'getHostDiagnostics',
    'getAppLockState',
    'updateAppLockSettings',
    'getMfaStatus',
    'probePanelApi',
  };

  static bool handles(String method) => methods.contains(method);

  static Future<dynamic> dispatch(String method, dynamic arguments) async {
    final args = _asMap(arguments);
    switch (method) {
      case 'getStorageTransparencySummary':
        final summary = await StorageTransparencyService.instance.snapshot();
        return summary.toJson();

      case 'getDiagnosticSummary':
        return _getDiagnosticSummary();

      case 'recordDiagnosticBreadcrumb':
        return _recordDiagnosticBreadcrumb(args);

      case 'previewSanitizedDiagnosticBundle':
        return _previewSanitizedDiagnosticBundle(args);

      case 'exportSanitizedDiagnosticBundle':
        return _exportSanitizedDiagnosticBundle(args);

      case 'clearMemoryQueryCache':
        final resetStats = args['resetStats'] as bool? ?? false;
        final stats = StorageTransparencyService.instance
            .clearMemoryQueryCache(resetStats: resetStats);
        return <String, Object?>{
          'success': true,
          'stats': stats.toJson(),
        };

      case 'clearDiagnosticLogs':
        final clearMemoryRing = args['clearMemoryRing'] as bool? ?? false;
        await StorageTransparencyService.instance
            .clearDiagnosticLogs(clearMemoryRing: clearMemoryRing);
        return <String, Object?>{'success': true};

      case 'clearTempCache':
        final clearedBytes =
            await StorageTransparencyService.instance.clearTempCache();
        return <String, Object?>{
          'success': true,
          'clearedBytes': clearedBytes,
        };

      case 'saveCommand':
        return _saveCommand(args);

      case 'saveScript':
        return <String, Object?>{
          'success': false,
          'error':
              'ScriptLibraryRepository does not expose createScript/updateScript yet',
        };

      case 'deleteScript':
        return _deleteScript(args);

      case 'getHostDiagnostics':
        return _getHostDiagnostics(args);

      case 'getAppLockState':
        return _getAppLockState();

      case 'updateAppLockSettings':
        return _updateAppLockSettings(args);

      case 'getMfaStatus':
        return _getMfaStatus(args);

      case 'probePanelApi':
        return _probePanelApi(args);

      default:
        throw MissingPluginException(method);
    }
  }

  static Map<String, Object?> _getDiagnosticSummary() {
    final summary = DiagnosticCenter.instance.snapshotSummary();
    return <String, Object?>{
      ...summary,
      'logLevel': appLogger.minLogLevel.name,
      'levelLocked': AppReleaseChannelConfig.forceDebugLogLevel,
    };
  }

  static Map<String, Object?> _recordDiagnosticBreadcrumb(
    Map<String, dynamic> args,
  ) {
    final rawAction = args['action'];
    if (rawAction is! String || rawAction.trim().isEmpty) {
      return <String, Object?>{
        'success': false,
        'error': 'action is required',
      };
    }
    final rawCategory = args['category'];
    final sanitizedCategory = _sanitizeBreadcrumbSegment(
      rawCategory is String ? rawCategory : '',
      fallback: 'nav',
    );
    final sanitizedAction = _sanitizeBreadcrumbSegment(
      rawAction,
      fallback: '',
    );
    if (sanitizedAction.isEmpty) {
      return <String, Object?>{
        'success': false,
        'error': 'action is required',
      };
    }
    // 仅记录脱敏后的分类与页面/操作名，拒绝保存任何参数正文。
    DiagnosticCenter.instance.recordBreadcrumb(
      category: sanitizedCategory,
      action: sanitizedAction,
    );
    return <String, Object?>{
      'success': true,
      'breadcrumbCount': DiagnosticCenter.instance.breadcrumbs.length,
    };
  }

  static String _sanitizeBreadcrumbSegment(
    String raw, {
    required String fallback,
  }) {
    final singleLine = raw.replaceAll(RegExp(r'[\r\n\t]+'), ' ').trim();
    if (singleLine.isEmpty) return fallback;
    final masked = LogSanitizer.mask(singleLine).trim();
    if (masked.isEmpty) return fallback;
    return masked.length <= _maxBreadcrumbLength
        ? masked
        : masked.substring(0, _maxBreadcrumbLength);
  }

  static Future<Map<String, Object?>> _previewSanitizedDiagnosticBundle(
    Map<String, dynamic> args,
  ) async {
    final maxLines = _readPositiveInt(args['maxLogLines'], fallback: 200);
    final format = _parseLogFormat(args['format']);
    final requestedLocale = args['locale'] as String?;
    final resolvedLocale =
        await LogExportService.resolveLocaleCode(locale: requestedLocale);
    final text = await LogExportService().previewSanitizedDiagnosticBundle(
      maxLogLines: maxLines,
      format: format,
      locale: resolvedLocale,
    );
    return <String, Object?>{
      'text': text,
      'latestErrorId': DiagnosticCenter.instance.latestErrorId,
      'privacyNotice': LogExportService.privacyNoticeForLocale(resolvedLocale),
      'generatedAt': DateTime.now().toIso8601String(),
    };
  }

  static Future<Map<String, Object?>> _exportSanitizedDiagnosticBundle(
    Map<String, dynamic> args,
  ) async {
    final maxLines = _readPositiveInt(args['maxLogLines'], fallback: 200);
    final format = _parseLogFormat(args['format']);
    final requestedLocale = args['locale'] as String?;
    final result = await LogExportService().exportSanitizedDiagnosticBundle(
      maxLogLines: maxLines,
      format: format,
      locale: requestedLocale,
    );
    return <String, Object?>{
      'success': result.success,
      'wasCancelled': result.wasCancelled,
      'privateFallbackUsed': result.privateFallbackUsed,
      'displayName': result.displayName ?? result.filePath,
      'filePath': result.filePath,
      'errorMessage': result.errorMessage,
      'latestErrorId': DiagnosticCenter.instance.latestErrorId,
    };
  }

  static Future<Map<String, Object?>> _saveCommand(
    Map<String, dynamic> args,
  ) async {
    try {
      final name = (args['name'] as String? ?? '').trim();
      final command = (args['command'] as String? ?? '').trim();
      if (name.isEmpty || command.isEmpty) {
        return <String, Object?>{
          'success': false,
          'error': 'name and command are required',
        };
      }
      final rawId = int.tryParse('${args['id'] ?? ''}');
      final request = CommandOperate(
        id: (rawId != null && rawId > 0) ? rawId : null,
        name: name,
        command: command,
        groupID: int.tryParse('${args['groupID'] ?? 0}') ?? 0,
        type: (args['type'] as String? ?? 'command').trim().isEmpty
            ? 'command'
            : (args['type'] as String).trim(),
      );
      final service = CommandService();
      if (request.id == null) {
        await service.createCommand(request);
      } else {
        await service.updateCommand(request);
      }
      return writeOk();
    } catch (error, stackTrace) {
      appLogger.eWithPackage(
        'core.channel',
        'saveCommand failed',
        error: error,
        stackTrace: stackTrace,
      );
      return writeError(error);
    }
  }

  static Future<Map<String, Object?>> _deleteScript(
    Map<String, dynamic> args,
  ) async {
    try {
      final ids = <int>[];
      final rawIds = args['ids'];
      if (rawIds is List) {
        for (final item in rawIds) {
          final parsed = int.tryParse('$item');
          if (parsed != null && parsed > 0) {
            ids.add(parsed);
          }
        }
      }
      final singleId = int.tryParse('${args['id'] ?? ''}');
      if (singleId != null && singleId > 0 && !ids.contains(singleId)) {
        ids.add(singleId);
      }
      if (ids.isEmpty) {
        return <String, Object?>{
          'success': false,
          'error': 'id or ids is required',
        };
      }
      await ScriptLibraryService().deleteScripts(ids);
      return writeOk();
    } catch (error, stackTrace) {
      appLogger.eWithPackage(
        'core.channel',
        'deleteScript failed',
        error: error,
        stackTrace: stackTrace,
      );
      return writeError(error);
    }
  }

  static Future<Map<String, Object?>> _getHostDiagnostics(
    Map<String, dynamic> args,
  ) async {
    try {
      final repository = HostAssetRepository();
      final summary = await repository.getDiagnosticsSummary();
      final includeGoroutines = args['includeGoroutines'] as bool? ?? false;
      String? goroutines;
      if (includeGoroutines) {
        goroutines = await repository.getDiagnosticsGoroutines();
      }
      return <String, Object?>{
        'success': true,
        'summary': summary,
        if (includeGoroutines) 'goroutines': goroutines,
      };
    } catch (error, stackTrace) {
      appLogger.eWithPackage(
        'core.channel',
        'getHostDiagnostics failed',
        error: error,
        stackTrace: stackTrace,
      );
      return writeError(error);
    }
  }

  static Future<Map<String, Object?>> _getAppLockState() async {
    final controller = _appLockController;
    if (controller != null) {
      await controller.load();
      final settings = controller.settings;
      return <String, Object?>{
        'enabled': settings.enabled,
        'lockOnAppOpen': settings.lockOnAppOpen,
        'lockOnProtectedModule': settings.lockOnProtectedModule,
        'relockAfterMinutes': settings.relockAfterMinutes,
        'protectedModuleIds': settings.protectedModuleIds,
        'supported': controller.canUseLocalAuth,
        'reason': controller.availability.reason,
        'unlocked': controller.isSessionUnlocked,
      };
    }
    final settings = await AppLockSettingsStore().load();
    final availability = await AppLocalAuthService().checkAvailability();
    return <String, Object?>{
      'enabled': settings.enabled,
      'lockOnAppOpen': settings.lockOnAppOpen,
      'lockOnProtectedModule': settings.lockOnProtectedModule,
      'relockAfterMinutes': settings.relockAfterMinutes,
      'protectedModuleIds': settings.protectedModuleIds,
      'supported': availability.isSupported,
      'reason': availability.reason,
      'unlocked': !settings.enabled,
    };
  }

  static Future<Map<String, Object?>> _updateAppLockSettings(
    Map<String, dynamic> args,
  ) async {
    try {
      final controller = _appLockController;
      if (controller != null) {
        await controller.load();
        if (args['unlock'] == true) {
          final ok = await controller.authenticateForUnlock(
            reason: args['reason'] as String? ?? 'Verify identity to unlock',
          );
          if (!ok) {
            return <String, Object?>{
              'success': false,
              'error': controller.lastError ??
                  args['failureMessage'] as String? ??
                  'Authentication failed',
            };
          }
        }
        if (args.containsKey('enabled')) {
          final nextEnabled = args['enabled'] == true;
          if (nextEnabled) {
            final ok = await controller.enableWithVerification(
              reason: args['reason'] as String? ?? 'Verify identity to enable app lock',
            );
            if (!ok) {
              return <String, Object?>{
                'success': false,
                'error': controller.lastError ??
                    args['failureMessage'] as String? ??
                    'Authentication failed',
              };
            }
          } else {
            await controller.disable();
          }
        }
        if (args.containsKey('lockOnAppOpen')) {
          await controller.updateLockOnAppOpen(args['lockOnAppOpen'] == true);
        }
        if (args.containsKey('lockOnProtectedModule')) {
          await controller.updateLockOnProtectedModule(
            args['lockOnProtectedModule'] == true,
          );
        }
        if (args.containsKey('relockAfterMinutes')) {
          final minutes = int.tryParse('${args['relockAfterMinutes']}');
          if (minutes != null && minutes > 0) {
            await controller.updateRelockAfterMinutes(minutes);
          }
        }
        if (args['protectedModuleIds'] is List) {
          await controller.updateProtectedModuleIds(
            (args['protectedModuleIds'] as List)
                .map((item) => '$item')
                .toList(growable: false),
          );
        }
        return <String, Object?>{
          'success': true,
          'state': await _getAppLockState(),
        };
      }

      if (args['enabled'] == true) {
        return <String, Object?>{
          'success': false,
          'error':
              'Enabling app lock requires a bound AppLockController for biometric verification',
        };
      }
      final store = AppLockSettingsStore();
      var next = await store.load();
      if (args['enabled'] == false) {
        next = next.copyWith(enabled: false);
      }
      if (args.containsKey('lockOnAppOpen')) {
        next = next.copyWith(lockOnAppOpen: args['lockOnAppOpen'] == true);
      }
      if (args.containsKey('lockOnProtectedModule')) {
        next = next.copyWith(
          lockOnProtectedModule: args['lockOnProtectedModule'] == true,
        );
      }
      if (args.containsKey('relockAfterMinutes')) {
        final minutes = int.tryParse('${args['relockAfterMinutes']}');
        if (minutes != null && minutes > 0) {
          next = next.copyWith(relockAfterMinutes: minutes);
        }
      }
      if (args['protectedModuleIds'] is List) {
        next = next.copyWith(
          protectedModuleIds: (args['protectedModuleIds'] as List)
              .map((item) => '$item')
              .toList(growable: false),
        );
      }
      await store.save(next);
      return <String, Object?>{
        'success': true,
        'state': await _getAppLockState(),
      };
    } catch (error, stackTrace) {
      appLogger.eWithPackage(
        'core.channel',
        'updateAppLockSettings failed',
        error: error,
        stackTrace: stackTrace,
      );
      return writeError(error);
    }
  }

  static Future<Map<String, Object?>> _getMfaStatus(
    Map<String, dynamic> args,
  ) async {
    try {
      final serverId = (args['serverId'] as String?)?.trim();
      final server = (serverId != null && serverId.isNotEmpty)
          ? await ApiConfigManager.getConfig(serverId)
          : await ApiConfigManager.getCurrentConfig();
      if (server == null) {
        return <String, Object?>{
          'success': false,
          'error': 'No active server configured',
        };
      }
      final client = PanelSessionClient(
        baseUrl: server.url,
        allowInsecureTls: server.allowInsecureTls,
        isBrowserRuntime: kIsWeb,
      );
      try {
        final user = await client.getCurrentUser();
        return <String, Object?>{
          'success': true,
          'serverId': server.id,
          'requiresSessionLogin': false,
          'mfaEnabled': user.mfaEnabled,
          'mfaInterval': user.mfaInterval,
          'userName': user.name,
        };
      } catch (error) {
        return <String, Object?>{
          'success': true,
          'serverId': server.id,
          'requiresSessionLogin': true,
          'mfaEnabled': null,
          'mfaInterval': null,
          'error': LogSanitizer.mask('$error'),
        };
      } finally {
        client.close();
      }
    } catch (error, stackTrace) {
      appLogger.eWithPackage(
        'core.channel',
        'getMfaStatus failed',
        error: error,
        stackTrace: stackTrace,
      );
      return writeError(error);
    }
  }

  static Future<Map<String, Object?>> _probePanelApi(
    Map<String, dynamic> args,
  ) async {
    try {
      final rawUrl = (args['url'] as String?)?.trim();
      final rawApiKey = (args['apiKey'] as String?)?.trim();
      ApiConfig? config;
      if (rawUrl != null && rawUrl.isNotEmpty) {
        if (rawApiKey == null || rawApiKey.isEmpty) {
          return <String, Object?>{
            'success': false,
            'error': 'apiKey is required when url is provided',
          };
        }
        config = ApiConfig(
          id: (args['serverId'] as String?)?.trim() ?? '',
          name: '',
          url: rawUrl,
          apiKey: rawApiKey,
          panelType: (args['panelType'] as String?)?.trim().isNotEmpty == true
              ? (args['panelType'] as String).trim()
              : ApiConfig.onePanelType,
          allowInsecureTls: args['allowInsecureTls'] as bool? ?? false,
        );
      } else {
        final serverId = (args['serverId'] as String?)?.trim();
        config = (serverId != null && serverId.isNotEmpty)
            ? await ApiConfigManager.getConfig(serverId)
            : await ApiConfigManager.getCurrentConfig();
      }
      if (config == null) {
        return <String, Object?>{
          'success': false,
          'error': 'No active server configured',
        };
      }
      final result = await ServerConnectionService().testConfig(config);
      return <String, Object?>{
        'success': result.success,
        'error': result.errorMessage == null
            ? null
            : LogSanitizer.mask(result.errorMessage!),
        'operatingSystem': result.operatingSystem,
        'responseTimeMs': result.responseTime?.inMilliseconds,
      };
    } catch (error, stackTrace) {
      appLogger.eWithPackage(
        'core.channel',
        'probePanelApi failed',
        error: error,
        stackTrace: stackTrace,
      );
      return writeError(error);
    }
  }

  static Map<String, dynamic> _asMap(dynamic arguments) {
    if (arguments is Map) {
      return Map<String, dynamic>.from(arguments);
    }
    return <String, dynamic>{};
  }

  static int _readPositiveInt(dynamic raw, {required int fallback}) {
    final parsed = int.tryParse('$raw');
    if (parsed == null || parsed <= 0) return fallback;
    return parsed > 2000 ? 2000 : parsed;
  }

  static LogFormat _parseLogFormat(dynamic raw) {
    final name = '$raw'.trim();
    for (final value in LogFormat.values) {
      if (value.name == name || value.shortTag == name) {
        return value;
      }
    }
    return LogFormat.aiAgent;
  }
}
