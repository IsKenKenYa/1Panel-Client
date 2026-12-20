import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/config/app_router.dart';
import 'package:onepanel_client/core/channel/native_channel_manager.dart';
import 'package:onepanel_client/core/channel/native_diagnostics_handlers.dart';
import 'package:onepanel_client/core/services/logger/diagnostic_center.dart';
import 'package:onepanel_client/core/services/logger/log_export_service.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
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
      'app_theme_mode': 'light',
    });
    DiagnosticCenter.instance.clear();
    NativeDiagnosticsHandlers.bindAppLockController(null);
    final scratchRoot = Directory('${Directory.current.path}/.scratch');
    if (!scratchRoot.existsSync()) {
      await scratchRoot.create(recursive: true);
    }
    sandbox = await scratchRoot.createTemp('diag_channel_');
    originalPathProvider = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _SandboxPathProvider(sandbox.path);
  });

  tearDown(() async {
    PathProviderPlatform.instance = originalPathProvider;
    if (sandbox.existsSync()) {
      await sandbox.delete(recursive: true);
    }
  });

  test('getStorageTransparencySummary 返回五大分区', () async {
    final result = Map<String, dynamic>.from(
      await NativeChannelManager.instance
          .handleMethodCall('getStorageTransparencySummary', null) as Map,
    );
    final partitions = (result['partitions'] as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
    expect(
      partitions.map((item) => item['id']).toList(),
      const <String>[
        'credentialVault',
        'memoryQueryCache',
        'diagnosticLogs',
        'tempAndExportCache',
        'localPreferencesAndDirectory',
      ],
    );
  });

  test('getDiagnosticSummary 与 previewSanitizedDiagnosticBundle 正常返回', () async {
    appLogger.recordBreadcrumb(category: 'route', action: 'settings/feedback');
    appLogger.eWithPackage(
      'core.channel.test',
      'boom apiKey=TOP_SECRET_123 host=8.8.8.8',
    );
    final summary = Map<String, dynamic>.from(
      await NativeChannelManager.instance
          .handleMethodCall('getDiagnosticSummary', null) as Map,
    );
    expect(summary['latestErrorId'], appLogger.latestErrorId);
    expect(summary['errorCount'], 1);
    expect(summary['breadcrumbCount'], 1);

    final preview = Map<String, dynamic>.from(
      await NativeChannelManager.instance.handleMethodCall(
        'previewSanitizedDiagnosticBundle',
        <String, Object?>{'maxLogLines': 50, 'format': 'aiAgent'},
      ) as Map,
    );
    final text = preview['text'] as String;
    expect(text, contains(appLogger.latestErrorId!));
    expect(text, isNot(contains('TOP_SECRET_123')));
    expect(text, isNot(contains('8.8.8.8')));
    expect(preview['privacyNotice'], isNotEmpty);
  });

  test('clearMemoryQueryCache 返回成功与统计快照', () async {
    final result = Map<String, dynamic>.from(
      await NativeChannelManager.instance.handleMethodCall(
        'clearMemoryQueryCache',
        <String, Object?>{'resetStats': true},
      ) as Map,
    );
    expect(result['success'], isTrue);
    final stats = Map<String, dynamic>.from(result['stats'] as Map);
    expect(stats['entries'], 0);
    expect(stats['hits'], 0);
  });

  test('业务补齐通道校验入参且遵守分层边界', () async {
    final badCmd = Map<String, dynamic>.from(
      await NativeChannelManager.instance
          .handleMethodCall('saveCommand', <String, Object?>{'name': ''}) as Map,
    );
    expect(badCmd['success'], isFalse);

    final saveScript = Map<String, dynamic>.from(
      await NativeChannelManager.instance
          .handleMethodCall('saveScript', <String, Object?>{'name': 'x'}) as Map,
    );
    expect(saveScript['success'], isFalse);

    final badDeleteScript = Map<String, dynamic>.from(
      await NativeChannelManager.instance
          .handleMethodCall('deleteScript', <String, Object?>{}) as Map,
    );
    expect(badDeleteScript['success'], isFalse);

    final badProbe = Map<String, dynamic>.from(
      await NativeChannelManager.instance.handleMethodCall(
        'probePanelApi',
        <String, Object?>{'url': 'https://example.test'},
      ) as Map,
    );
    expect(badProbe['success'], isFalse);
  });

  test('getAppLockState 与 updateAppLockSettings 读写设置并拒绝未验证开启', () async {
    final refused = Map<String, dynamic>.from(
      await NativeChannelManager.instance.handleMethodCall(
        'updateAppLockSettings',
        <String, Object?>{'enabled': true},
      ) as Map,
    );
    expect(refused['success'], isFalse);

    final updated = Map<String, dynamic>.from(
      await NativeChannelManager.instance.handleMethodCall(
        'updateAppLockSettings',
        <String, Object?>{
          'lockOnAppOpen': false,
          'relockAfterMinutes': 15,
        },
      ) as Map,
    );
    expect(updated['success'], isTrue);
    final state = Map<String, dynamic>.from(updated['state'] as Map);
    expect(state['lockOnAppOpen'], isFalse);
    expect(state['relockAfterMinutes'], 15);
  });

  test('NativeChannelManager records sanitized breadcrumbs for action channels',
      () async {
    await NativeChannelManager.instance
        .handleMethodCall('saveCommand', <String, Object?>{'name': 'secret-cmd'});
    await NativeChannelManager.instance.handleMethodCall(
      'clearMemoryQueryCache',
      <String, Object?>{'resetStats': false},
    );
    await NativeChannelManager.instance
        .handleMethodCall('getDiagnosticSummary', null);

    final actions = DiagnosticCenter.instance.breadcrumbs
        .map((item) => '${item.category}:${item.action}')
        .toList();
    expect(actions, contains('channel:saveCommand'));
    expect(actions, contains('channel:clearMemoryQueryCache'));
    expect(actions, isNot(contains('channel:getDiagnosticSummary')));

    final formatted = DiagnosticCenter.instance.formatDiagnosticSection();
    expect(formatted, isNot(contains('secret-cmd')));
  });

  test('DiagnosticRouteObserver records named navigation events only', () {
    final center = DiagnosticCenter();
    final observer = DiagnosticRouteObserver(diagnosticCenter: center);
    final home = MaterialPageRoute<void>(
      settings: const RouteSettings(name: '/home'),
      builder: (_) => const SizedBox.shrink(),
    );
    final settings = MaterialPageRoute<void>(
      settings: const RouteSettings(name: '/settings'),
      builder: (_) => const SizedBox.shrink(),
    );
    final dialog = MaterialPageRoute<void>(
      builder: (_) => const SizedBox.shrink(),
    );

    observer.didPush(home, null);
    observer.didPush(settings, home);
    observer.didPush(dialog, settings);
    observer.didPop(settings, home);

    expect(
      center.breadcrumbs.map((b) => '${b.category}:${b.action}:${b.detail}'),
      const <String>[
        'nav:/home:push',
        'nav:/settings:push',
        'nav:/home:pop',
      ],
    );
  });

  test('AppRouter registers /settings/api-test and records nav breadcrumb', () {
    DiagnosticCenter.instance.clear();
    final route = AppRouter.generateRoute(
      const RouteSettings(name: AppRouter.settingsApiTestRoute),
    );
    expect(route.settings.name, AppRouter.settingsApiTestRoute);
    expect(
      DiagnosticCenter.instance.breadcrumbs
          .any((b) => b.category == 'nav' && b.action == '/settings/api-test'),
      isTrue,
    );
  });

  test('recordDiagnosticBreadcrumb sanitizes, truncates, and drops payload bodies',
      () async {
    DiagnosticCenter.instance.clear();
    final rejected = Map<String, dynamic>.from(
      await NativeDiagnosticsHandlers.dispatch(
        'recordDiagnosticBreadcrumb',
        <String, Object?>{'category': 'nav', 'action': '   '},
      ) as Map,
    );
    expect(rejected['success'], isFalse);

    final longAction = 'sidebar/${'a' * 120}';
    final recorded = Map<String, dynamic>.from(
      await NativeDiagnosticsHandlers.dispatch(
        'recordDiagnosticBreadcrumb',
        <String, Object?>{
          'category': 'nav\nline',
          'action': longAction,
          'detail': 'SECRET_PAYLOAD_SHOULD_NOT_BE_STORED',
          'params': <String, Object?>{'apiKey': 'TEST_TOKEN'},
        },
      ) as Map,
    );
    expect(recorded['success'], isTrue);
    expect(DiagnosticCenter.instance.breadcrumbs.length, 1);
    final crumb = DiagnosticCenter.instance.breadcrumbs.single;
    expect(crumb.category, 'nav line');
    expect(crumb.action.length, 80);
    expect(crumb.detail, isNull);
    expect(
      DiagnosticCenter.instance.formatDiagnosticSection(),
      isNot(contains('SECRET_PAYLOAD_SHOULD_NOT_BE_STORED')),
    );
    expect(
      DiagnosticCenter.instance.formatDiagnosticSection(),
      isNot(contains('TEST_TOKEN')),
    );
  });

  test('previewSanitizedDiagnosticBundle returns bilingual privacy notice and header',
      () async {
    final zhPreview = Map<String, dynamic>.from(
      await NativeDiagnosticsHandlers.dispatch(
        'previewSanitizedDiagnosticBundle',
        <String, Object?>{'maxLogLines': 20, 'locale': 'zh'},
      ) as Map,
    );
    expect(zhPreview['privacyNotice'], LogExportService.privacyNoticeZh);
    expect(zhPreview['text'], contains('# KenPanel 脱敏诊断包'));
    expect(zhPreview['text'], contains(LogExportService.privacyNoticeZh));

    final enPreview = Map<String, dynamic>.from(
      await NativeDiagnosticsHandlers.dispatch(
        'previewSanitizedDiagnosticBundle',
        <String, Object?>{'maxLogLines': 20, 'locale': 'en'},
      ) as Map,
    );
    expect(enPreview['privacyNotice'], LogExportService.privacyNotice);
    expect(enPreview['text'], contains('# KenPanel Sanitized Diagnostic Bundle'));
    expect(enPreview['text'], contains(LogExportService.privacyNotice));
  });
}
