import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:onepanel_client/data/repositories/server_repository.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../config/api_config.dart';
import '../../config/debug_seed_config.dart';
import '../../services/app_preferences_service.dart';
import '../../services/cache/file_preview_cache_manager.dart';
import '../../services/logger/logger_service.dart';
import '../../theme/ui_render_mode.dart';
import '../native_passkey_handlers.dart';
import '../native_server_config.dart';
import 'write_channel_support.dart';

/// 写通道服务器与设置域：服务器配置的新增、切换、编辑与删除，调试用存储
/// 命名空间与种子配置，客户端偏好写入与文件预览缓存清理。
class NativeChannelServerWriteHandlers {
  // ── 服务器 ────────────────────────────────────────────────────────────────

  /// 切换配置存储命名空间（仅调试构建）。
  ///
  /// 原生测试用它把配置读写切到独立命名空间，之后所有服务器与凭据条目都
  /// 与用户真实配置互不可见；传入空字符串恢复真实命名空间。
  /// 参数：`{namespace: String, reset?: bool}`；`reset` 为真时清空该命名空间
  /// 下的服务器目录，只影响该命名空间内的条目。
  static Future<Map<String, dynamic>> useTestStorageNamespace(
    dynamic arguments,
  ) async {
    if (!kDebugMode) {
      return writeError(StateError('useTestStorageNamespace 仅调试构建可用'));
    }
    try {
      final namespace = (arguments['namespace'] as String? ?? '').trim();
      NativePasskeyHandlers.clearAllSessions();
      ApiConfigManager.useStorageNamespace(namespace);
      if (arguments['reset'] == true) {
        await ApiConfigManager.clearServerDirectory();
      }
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'useTestStorageNamespace failed: $e');
      return writeError(e);
    }
  }

  /// 调试走查种子：原生壳把 `ONEPANEL_SEED_*` 环境变量经通道转发到这里，
  /// 通过正式配置存储写入服务器与 API Key。参数：`{url, apiKey, name?}`。
  static Future<Map<String, dynamic>> seedDebugConfig(dynamic arguments) async {
    if (!kDebugMode) {
      return writeError(StateError('seedDebugConfig 仅调试构建可用'));
    }
    try {
      await applySeedConfig(
        url: arguments['url'] as String,
        apiKey: arguments['apiKey'] as String,
        name: arguments['name'] as String?,
      );
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'seedDebugConfig failed: $e');
      return writeError(e);
    }
  }

  /// 新增指定面板类型的服务器配置。
  static Future<Map<String, dynamic>> addServer(dynamic arguments) async {
    try {
      final id = 'server_${DateTime.now().microsecondsSinceEpoch}';
      final config = readNativeServerConfig(arguments as Map, id: id);
      final repository = const ServerRepository();
      await repository.saveConfig(config);
      return {'success': true, 'id': id};
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'addServer failed: $e');
      return writeError(e);
    }
  }

  /// 切换当前服务器。参数：`{id: String}`
  static Future<Map<String, dynamic>> connectServer(dynamic arguments) async {
    try {
      final id = arguments['id'] as String;
      final repository = ServerRepository();
      await repository.setCurrent(id);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'connectServer failed: $e');
      return writeError(e);
    }
  }

  /// 删除服务器配置。参数：`{id: String}`
  static Future<Map<String, dynamic>> deleteServer(dynamic arguments) async {
    try {
      final id = arguments['id'] as String;
      final repository = ServerRepository();
      await repository.removeConfig(id);
      NativePasskeyHandlers.clearServerSession(id);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'deleteServer failed: $e');
      return writeError(e);
    }
  }

  /// 使用编辑表单打开时的 revision 更新服务器配置。
  static Future<Map<String, dynamic>> updateServer(dynamic arguments) async {
    try {
      final id = arguments['id'] as String;
      final existing = await readNativeServerForEdit(id);
      final updated = readNativeServerConfig(
        arguments as Map,
        id: id,
        existing: existing,
      );
      await const ServerRepository().updateConfig(updated, expected: existing);
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateServer failed: $e');
      return writeError(e);
    }
  }

  // ── 缓存 ──────────────────────────────────────────────────────────────────

  /// 清除文件预览的内存和磁盘缓存。无参数。
  static Future<Map<String, dynamic>> clearCache(dynamic arguments) async {
    try {
      await FilePreviewCacheManager().clearAllCache();
      return writeOk();
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'clearCache failed: $e');
      return writeError(e);
    }
  }

  // ── 设置 ────────────────────────────────────────────────────────────────

  /// 写客户端偏好（供 WinUI3 原生宿主切换渲染模式/语言）。
  /// 参数：`{key: 'renderMode'|'language'|'themeMode', value: String}`
  static Future<Map<String, dynamic>> updateSetting(dynamic arguments) async {
    try {
      final key = arguments['key'] as String;
      final value = arguments['value'] as String?;
      final prefs = AppPreferencesService();
      switch (key) {
        case 'renderMode':
          final mode = UIRenderMode.values.asNameMap()[value];
          if (mode == null) throw ArgumentError.value(value, key);
          await prefs.saveUIRenderMode(mode);
          return writeOk();
        case 'language':
          final locale =
              value == null || value == 'system' ? null : Locale(value);
          if (locale != null &&
              !AppLocalizations.supportedLocales.contains(locale)) {
            throw ArgumentError.value(value, key);
          }
          await prefs.saveLocale(locale);
          return writeOk();
        case 'themeMode':
          final mode = ThemeMode.values.asNameMap()[value];
          if (mode == null) throw ArgumentError.value(value, key);
          await prefs.saveThemeMode(mode);
          return writeOk();
        default:
          return {'success': false, 'error': 'Unknown setting key: $key'};
      }
    } catch (e) {
      appLogger.eWithPackage('core.channel', 'updateSetting failed: $e');
      return writeError(e);
    }
  }
}
