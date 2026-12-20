import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kenpanel_cache/read_query_cache.dart';
import 'package:onepanel_client/core/services/logger/diagnostic_center.dart';
import 'package:onepanel_client/core/services/logger/log_export_service.dart';
import 'package:onepanel_client/core/services/logger/log_file_manager_service.dart';
import 'package:onepanel_client/core/services/logger/log_sanitizer.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:onepanel_client/core/services/storage/storage_transparency_service.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SandboxPathProvider extends PathProviderPlatform {
  _SandboxPathProvider(this.root);

  final String root;

  @override
  Future<String?> getApplicationSupportPath() async => '$root/support';

  @override
  Future<String?> getTemporaryPath() async => '$root/temp';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory sandbox;
  late PathProviderPlatform originalPathProvider;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'app_theme_mode': 'dark',
      'app_locale': 'zh',
    });
    DiagnosticCenter.instance.clear();
    final scratchRoot = Directory('${Directory.current.path}/.scratch');
    if (!scratchRoot.existsSync()) {
      await scratchRoot.create(recursive: true);
    }
    sandbox = await scratchRoot.createTemp('diag_sanitizer_');
    originalPathProvider = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _SandboxPathProvider(sandbox.path);
  });

  tearDown(() async {
    PathProviderPlatform.instance = originalPathProvider;
    if (sandbox.existsSync()) {
      await sandbox.delete(recursive: true);
    }
  });

  group('LogSanitizer 严格脱敏', () {
    test('SSH 与 PEM 私钥整段替换为占位符', () {
      const input = '''
connecting with key:
-----BEGIN OPENSSH PRIVATE KEY-----
b3BlbnNzaC1rZXktdjEAAAAABG5vbmUAAAAEbm9uZQAAAAAAAAAB
c3NoLWVkMjU1MTkAAAAgTESTKEYMATERIAL
-----END OPENSSH PRIVATE KEY-----
done''';
      final masked = LogSanitizer.mask(input);
      expect(masked, contains('<REDACTED_PRIVATE_KEY>'));
      expect(masked, isNot(contains('b3BlbnNzaC1rZXktdjE')));
      expect(masked, isNot(contains('TESTKEYMATERIAL')));
    });

    test('API Key、Bearer、JWT、Cookie、Session 与密码全部脱敏', () {
      const sampleJwt =
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiIxMjM0NTY3ODkwIn0.SflKxwRJSMeKKF2QT4fwpMeJf36POk6yJV_adQssw5c';
      const input =
          'Authorization: Bearer TEST_SECRET_TOKEN\n'
          'Cookie: psession=SECRET_SESSION_123; theme=dark\n'
          '1Panel-Token: ABCDEF123456\n'
          '{"apiKey": "TEST_API_KEY_99", "password": "MyPassword!", "token": "$sampleJwt"}\n'
          'session_id=SESS_999&entrance=mySecretEntrance\n';
      final masked = LogSanitizer.mask(input);
      expect(masked, isNot(contains('TEST_SECRET_TOKEN')));
      expect(masked, isNot(contains('SECRET_SESSION_123')));
      expect(masked, isNot(contains('ABCDEF123456')));
      expect(masked, isNot(contains('TEST_API_KEY_99')));
      expect(masked, isNot(contains('MyPassword!')));
      expect(masked, isNot(contains(sampleJwt)));
      expect(masked, isNot(contains('SESS_999')));
      expect(masked, isNot(contains('mySecretEntrance')));
    });

    test('嵌套环境变量前缀口令（如 PANEL_DB_ROOT_PASSWORD）在 Map/JSON/KV 中全部脱敏', () {
      const input =
          'Response: {code: 200, env: {PANEL_DB_ROOT_PASSWORD: SuperSecretDb99, '
          'MYSQL_ROOT_PASSWORD: AnotherPass88, AUTH_TOKEN: TokVal77}}\n'
          '{"PANEL_DB_ROOT_PASSWORD": "JsonSecret66", "ACCESS_SECRET_KEY": "KeyVal55"}\n'
          'REDIS_PASSWORD=RedisPass44\n';
      final masked = LogSanitizer.sanitizeDiagnosticBundle(input);
      expect(masked, isNot(contains('SuperSecretDb99')));
      expect(masked, isNot(contains('AnotherPass88')));
      expect(masked, isNot(contains('TokVal77')));
      expect(masked, isNot(contains('JsonSecret66')));
      expect(masked, isNot(contains('KeyVal55')));
      expect(masked, isNot(contains('RedisPass44')));
      expect(masked, contains('PANEL_DB_ROOT_PASSWORD: <REDACTED>'));
      expect(masked, contains('"PANEL_DB_ROOT_PASSWORD": "<REDACTED>"'));
      expect(masked, contains('REDIS_PASSWORD=<REDACTED>'));
    });

    test('tailCurrentLog 正确按 UTF-8 解码中文日志不产生乱码', () async {
      final manager = LogFileManagerService();
      final logFile = await manager.getCurrentLogFile();
      await logFile.writeAsString(
        '2026-12-20 09:00:00 [INFO][UI] 加载系统设置成功\n'
        '2026-12-20 09:00:01 [ERROR][NET] 请求失败：连接超时\n',
      );
      final tailed = await manager.tailCurrentLog(10);
      expect(tailed, contains('加载系统设置成功'));
      expect(tailed, contains('请求失败：连接超时'));
      expect(tailed, isNot(contains('å')));
    });

    test('邮箱与本机操作系统路径用户名脱敏', () {
      const input =
          'user=alice.smith@example.test '
          'mac=/Users/kenken/Library/Application Support/app_logs.txt '
          'linux=/home/ubuntu/.config/panel.conf '
          r'win=C:\Users\Administrator\AppData\Roaming\app.log '
          'win2=C:/Users/Alice/Documents/export.txt';
      final masked = LogSanitizer.mask(input);
      expect(masked, isNot(contains('alice.smith@example.test')));
      expect(masked, contains('<REDACTED_EMAIL>'));
      expect(masked, contains('/Users/<USER>/'));
      expect(masked, contains('/home/<USER>/'));
      expect(masked, contains(r'C:\Users\<USER>\'));
      expect(masked, contains('C:/Users/<USER>/'));
      expect(masked, isNot(contains('/Users/kenken/')));
      expect(masked, isNot(contains('/home/ubuntu/')));
      expect(masked, isNot(contains(r'C:\Users\Administrator\')));
      expect(masked, isNot(contains('C:/Users/Alice/')));
    });

    test('sanitizeDiagnosticBundle 脱敏公网域名、安全入口并剔除无关应用设置', () {
      const raw = '''
exported_at: 2026-12-19T12:00:00Z
version: 1.2.3+45
app_theme_mode: dark
locale: zh
menuOrder: ["dashboard","files"]
{"uiRenderMode": "native", "pinnedModules": ["files"], "error": "timeout"}
url=https://admin:pass@my-secret-panel.example.org:8443/sec88/api/v2/hosts?token=abc
standalone=my-other-server.cloud
github=https://api.github.com/repos/IsKenKenYa/1Panel-Client/releases
remote=8.8.4.4 local=192.168.1.5
''';
      final cleaned = LogSanitizer.sanitizeDiagnosticBundle(raw);
      expect(cleaned, contains('version: 1.2.3+45'));
      expect(cleaned, isNot(contains('app_theme_mode')));
      expect(cleaned, isNot(contains('locale: zh')));
      expect(cleaned, isNot(contains('menuOrder')));
      expect(cleaned, isNot(contains('uiRenderMode')));
      expect(cleaned, isNot(contains('pinnedModules')));
      expect(cleaned, contains('"error": "timeout"'));
      expect(cleaned, isNot(contains('my-secret-panel.example.org')));
      expect(cleaned, isNot(contains('sec88')));
      expect(cleaned, contains('/<ENTRANCE>/api/v2/hosts'));
      expect(cleaned, isNot(contains('my-other-server.cloud')));
      expect(cleaned, contains('https://api.github.com/repos/IsKenKenYa/1Panel-Client/releases'));
      expect(cleaned, contains('***.***.***.***'));
      expect(cleaned, contains('192.168.1.5'));
    });
  });

  group('DiagnosticCenter 错误追踪与环形缓冲', () {
    test('生成 ERR-YYYYMMDD-XXXXXX 格式并严格限制上限', () {
      final center = DiagnosticCenter(
        clock: () => DateTime(2026, 12, 19, 12, 0, 0),
      );
      for (var i = 0; i < 65; i++) {
        center.recordBreadcrumb(
          category: 'nav',
          action: 'open_$i',
          detail: 'host=8.8.8.8',
        );
      }
      expect(center.breadcrumbs.length, DiagnosticCenter.defaultMaxBreadcrumbs);
      expect(center.breadcrumbs.first.action, 'open_15');
      expect(center.breadcrumbs.last.detail, 'host=***.***.***.***');

      final ids = <String>{};
      for (var i = 0; i < 40; i++) {
        final id = center.recordError(
          packageName: 'core.network',
          message: 'request $i failed apiKey=SECRET_$i',
          stackTrace: StackTrace.fromString('#0 frame_$i (a.dart:$i)'),
        );
        expect(id, matches(RegExp(r'^ERR-20261219-[0-9A-F]{6}$')));
        ids.add(id);
      }
      expect(ids.length, 40);
      expect(center.errors.length, DiagnosticCenter.defaultMaxErrors);
      expect(center.errors.first.summary, isNot(contains('SECRET_39')));
      expect(center.errors.first.summary, contains('<REDACTED>'));
      expect(center.latestErrorId, center.errors.first.id);
    });

    test('appLogger.eWithPackage 自动写入 DiagnosticCenter', () {
      appLogger.recordBreadcrumb(category: 'ui', action: 'tap_refresh');
      appLogger.eWithPackage(
        'features.settings',
        'failed connecting to 8.8.8.8',
        error: 'token=TEST_TOKEN',
      );
      final id = appLogger.latestErrorId;
      expect(id, isNotNull);
      expect(id, matches(RegExp(r'^ERR-\d{8}-[0-9A-F]{6}$')));
      final section = DiagnosticCenter.instance.formatDiagnosticSection();
      expect(section, contains(id!));
      expect(section, contains('tap_refresh'));
      expect(section, isNot(contains('TEST_TOKEN')));
      expect(section, isNot(contains('8.8.8.8')));
      final zhSection = DiagnosticCenter.instance.formatDiagnosticSection(
        isChinese: true,
      );
      expect(zhSection, contains('## 最近错误'));
      expect(zhSection, contains('## 最近操作轨迹'));
      expect(zhSection, isNot(contains('## Recent Errors')));
    });
  });

  group('StorageTransparencyService 五大分区统计', () {
    test('返回五大分区并准确映射 ReadQueryCache 统计与清理', () async {
      final cache = ReadQueryCache(maxEntries: 8);
      await cache.run<String>(
        key: 'k1',
        ttl: const Duration(minutes: 5),
        load: () async => 'v1',
      );
      await cache.run<String>(
        key: 'k1',
        ttl: const Duration(minutes: 5),
        load: () async => 'v1',
      );

      final service = StorageTransparencyService(queryCache: cache);
      final summary = await service.snapshot();
      expect(
        summary.partitions.map((p) => p.id).toList(),
        const <String>[
          'credentialVault',
          'memoryQueryCache',
          'diagnosticLogs',
          'tempAndExportCache',
          'localPreferencesAndDirectory',
        ],
      );

      final vault = summary.partitionById('credentialVault')!;
      expect(vault.encrypted, isTrue);
      expect(vault.exportable, isFalse);
      expect(vault.includedInDiagnosticBundle, isFalse);

      final query = summary.partitionById('memoryQueryCache')!;
      expect(query.details['entries'], 1);
      expect(query.details['hits'], 1);
      expect(query.details['misses'], 1);
      expect(query.details['hitRate'], 0.5);

      final prefs = summary.partitionById('localPreferencesAndDirectory')!;
      expect(prefs.includedInDiagnosticBundle, isFalse);
      expect(prefs.details['preferenceKeyCount'], 2);

      final afterClear = service.clearMemoryQueryCache();
      expect(afterClear.entries, 0);
    });
  });

  test('LogExportService.previewSanitizedDiagnosticBundle 包含双语隐私声明与脱敏错误', () async {
    appLogger.eWithPackage(
      'core.test',
      'connect https://admin:pw@panel.example.org:8443/entrance/api/v2/hosts failed',
    );
    final zhPreview = await LogExportService().previewSanitizedDiagnosticBundle(
      maxLogLines: 20,
    );
    expect(zhPreview, contains('# KenPanel 脱敏诊断包'));
    expect(zhPreview, contains(LogExportService.privacyNoticeZh));
    expect(zhPreview, contains('## 运行环境'));
    expect(zhPreview, contains(appLogger.latestErrorId!));
    expect(zhPreview, isNot(contains('panel.example.org')));
    expect(zhPreview, isNot(contains('/entrance/')));
    expect(zhPreview, isNot(contains('app_theme_mode')));

    final enPreview = await LogExportService().previewSanitizedDiagnosticBundle(
      maxLogLines: 20,
      locale: 'en',
    );
    expect(enPreview, contains('# KenPanel Sanitized Diagnostic Bundle'));
    expect(enPreview, contains(LogExportService.privacyNotice));
    expect(enPreview, contains('## Environment'));
    expect(enPreview, contains(appLogger.latestErrorId!));
    expect(enPreview, isNot(contains('panel.example.org')));
  });
}
