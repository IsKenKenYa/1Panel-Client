import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../config/release_channel_config.dart';
import '../../platform/platform_capabilities.dart';
import '../app_preferences_service.dart';
import '../file_save_service.dart';
import 'diagnostic_center.dart';
import 'log_format.dart';
import 'log_level.dart';
import 'log_file_manager_service.dart';
import 'log_sanitizer.dart';
import 'logger_service.dart';

class LogExportService {
  static final LogExportService _instance = LogExportService._internal();
  factory LogExportService() => _instance;
  LogExportService._internal();

  static const String privacyNotice =
      'Privacy Notice: Credentials (API keys, passwords, tokens, cookies, '
      'sessions, SSH private keys), public IPs, non-public domains, security '
      'entrances, OS usernames, and unrelated app preferences have been '
      'stripped or redacted before preview and export.';

  static const String privacyNoticeZh =
      '隐私声明：在预览和导出前，已移除或脱敏凭据（API 密钥、密码、令牌、Cookie、会话、'
      'SSH 私钥）、公网 IP、非公开域名、安全入口、操作系统用户名及无关应用偏好设置。';

  static String privacyNoticeForLocale(String? locale) {
    final normalized = (locale ?? '').trim().toLowerCase();
    return normalized.startsWith('zh') ? privacyNoticeZh : privacyNotice;
  }

  /// 解析诊断包输出语言：优先显式传入 [locale]，其次已保存的 `app_locale`，
  /// 最后回退到系统语言。
  static Future<String> resolveLocaleCode({String? locale}) async {
    final explicit = locale?.trim();
    if (explicit != null && explicit.isNotEmpty) {
      return explicit;
    }
    try {
      final saved = await AppPreferencesService().loadLocale();
      if (saved != null && saved.languageCode.trim().isNotEmpty) {
        return saved.languageCode;
      }
    } catch (_) {
      // 偏好存储未初始化时回退到系统语言。
    }
    return PlatformDispatcher.instance.locale.languageCode;
  }

  final LogFileManagerService _logFileManager = LogFileManagerService();
  final FileSaveService _fileSaveService = FileSaveService();

  /// 构建导出前的完整脱敏诊断包文本（含版本/平台/OS、最近错误编号与脱敏堆栈、
  /// 最近操作面包屑、脱敏日志尾部与隐私声明）。
  Future<String> previewSanitizedDiagnosticBundle({
    int maxLogLines = 200,
    LogFormat format = LogFormat.aiAgent,
    String? locale,
  }) async {
    final resolvedLocale = await resolveLocaleCode(locale: locale);
    final isZh = resolvedLocale.toLowerCase().startsWith('zh');
    final notice = privacyNoticeForLocale(resolvedLocale);
    final now = DateTime.now();
    String appName = 'KenPanel';
    String packageName = 'unknown';
    String version = 'unknown';
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      appName = packageInfo.appName;
      packageName = packageInfo.packageName;
      version = '${packageInfo.version}+${packageInfo.buildNumber}';
    } catch (error) {
      // 测试或平台插件未初始化时退回中性占位值，不阻断诊断包生成。
      version = 'unavailable ($error)';
    }
    final capabilities = PlatformCapabilities.current();
    final recentLogs = await tailRecentLogs(maxLogLines, format: format);
    final diagnostics = DiagnosticCenter.instance.formatDiagnosticSection(
      isChinese: isZh,
    );

    final title =
        isZh ? '# KenPanel 脱敏诊断包' : '# KenPanel Sanitized Diagnostic Bundle';
    final envHeading = isZh ? '## 运行环境' : '## Environment';
    final logsHeading = isZh
        ? '## 最近日志（末尾 $maxLogLines 行）'
        : '## Recent Logs (tail $maxLogLines lines)';
    final emptyLogs = isZh ? '(空)' : '(empty)';

    final rawBundle = '''
$title
$notice

$envHeading
exported_at: ${now.toIso8601String()}
app_name: $appName
package_name: $packageName
version: $version
release_channel: ${AppReleaseChannelConfig.channelStorageValue}
target_platform: ${capabilities.targetPlatform.name}
operating_system: ${capabilities.operatingSystem}
is_web: $kIsWeb
log_level: ${appLogger.minLogLevel.name}
log_format: ${format.shortTag}

$diagnostics

$logsHeading
${recentLogs.trim().isEmpty ? emptyLogs : recentLogs.trim()}
''';

    return LogSanitizer.sanitizeDiagnosticBundle(rawBundle);
  }

  /// 导出经过 [LogSanitizer.sanitizeDiagnosticBundle] 强制脱敏的诊断包文件。
  Future<FileSaveResult> exportSanitizedDiagnosticBundle({
    int maxLogLines = 200,
    LogFormat format = LogFormat.aiAgent,
    String? locale,
  }) async {
    try {
      final sanitized = await previewSanitizedDiagnosticBundle(
        maxLogLines: maxLogLines,
        format: format,
        locale: locale,
      );
      final now = DateTime.now();
      final stamp = DateFormat('yyyyMMdd_HHmmss').format(now);
      final latestId = DiagnosticCenter.instance.latestErrorId;
      final idSuffix = latestId == null ? '' : '_$latestId';
      final fileName = 'diagnostic_bundle_$stamp$idSuffix.txt';
      final bytes = Uint8List.fromList(utf8.encode(sanitized));
      return await _fileSaveService.saveFile(
        fileName: fileName,
        bytes: bytes,
        mimeType: 'text/plain',
        category: 'logs',
      );
    } catch (e, stackTrace) {
      appLogger.eWithPackage(
        'core.services.logger',
        'Failed to export sanitized diagnostic bundle',
        error: e,
        stackTrace: stackTrace,
      );
      return FileSaveResult(
        success: false,
        errorMessage: 'Export failed: ${LogSanitizer.mask('$e')}',
      );
    }
  }

  /// 导出日志到用户选择的目录，内容强制经过统一脱敏。
  ///
  /// - [format] = `LogFormat.humanReadable`（默认）：人读风格，emoji + 缩进
  /// - [format] = `LogFormat.aiAgent`：单行结构化，无装饰字符
  ///
  /// AI Agent 格式导出时，文件名后缀加 `_ai.txt`。
  Future<FileSaveResult> exportLogs({
    AppLogLevel? minLevel,
    LogFormat format = LogFormat.humanReadable,
    String? locale,
  }) async {
    try {
      final resolvedLocale = await resolveLocaleCode(locale: locale);
      final isZh = resolvedLocale.toLowerCase().startsWith('zh');
      final notice = privacyNoticeForLocale(resolvedLocale);
      final content = await _logFileManager.readAllLogs(
        minLevel: minLevel ?? appLogger.minLogLevel,
        format: format,
      );
      final packageInfo = await PackageInfo.fromPlatform();
      final now = DateTime.now();
      final stamp = DateFormat('yyyyMMdd_HHmmss').format(now);
      final suffix = format == LogFormat.aiAgent ? '_ai' : '';
      final fileName = 'app_logs_$stamp$suffix.txt';
      final title = isZh ? '# KenPanel 调试日志' : '# KenPanel Debug Logs';
      final rawHeader = '''
$title
# $notice
exported_at: ${now.toIso8601String()}
app_name: ${packageInfo.appName}
package_name: ${packageInfo.packageName}
version: ${packageInfo.version}+${packageInfo.buildNumber}
log_format: ${format.shortTag}

''';
      final sanitized = LogSanitizer.sanitizeDiagnosticBundle('$rawHeader$content');
      final bytes = Uint8List.fromList(utf8.encode(sanitized));
      return await _fileSaveService.saveFile(
        fileName: fileName,
        bytes: bytes,
        mimeType: 'text/plain',
        category: 'logs',
      );
    } catch (e, stackTrace) {
      appLogger.eWithPackage(
        'core.services.logger',
        'Failed to export app logs',
        error: e,
        stackTrace: stackTrace,
      );
      return FileSaveResult(
        success: false,
        errorMessage: 'Export failed: ${LogSanitizer.mask('$e')}',
      );
    }
  }

  /// 仅读取日志文件最后 N 行（不读全部），经脱敏后返回用于预览。
  Future<String> tailRecentLogs(
    int maxLines, {
    LogFormat format = LogFormat.aiAgent,
  }) async {
    final raw = await _logFileManager.tailCurrentLog(maxLines);
    final formatted = format == LogFormat.aiAgent
        ? raw
        : reformatAiAgentToHumanReadable(raw);
    return LogSanitizer.sanitizeDiagnosticBundle(formatted);
  }
}
