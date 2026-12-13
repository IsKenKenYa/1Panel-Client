import 'package:flutter_test/flutter_test.dart';

import 'package:onepanel_client/data/models/file/file_info.dart';
import 'package:onepanel_client/data/models/openresty_models.dart';
import 'package:onepanel_client/data/models/runtime_models.dart';
import 'package:onepanel_client/data/models/website_models.dart';
import 'package:onepanel_client/features/websites/providers/website_config_provider.dart';
import 'package:onepanel_client/features/websites/services/website_config_service.dart';
import 'package:onepanel_client/data/repositories/website_repository.dart';

class _FakeWebsiteRepository extends WebsiteRepository {
  _FakeWebsiteRepository({
    required this.currentRuntimeId,
    required this.runtimes,
  });

  int? currentRuntimeId;
  final List<RuntimeInfo> runtimes;

  @override
  Future<WebsiteInfo> getWebsiteDetail(
    int id, {
    bool forceRefresh = false,
  }) async {
    RuntimeInfo? runtime;
    for (final item in runtimes) {
      if (item.id == currentRuntimeId) {
        runtime = item;
        break;
      }
    }
    return WebsiteInfo(
      id: id,
      primaryDomain: 'example.com',
      runtimeId: currentRuntimeId,
      runtimeName: runtime?.name,
    );
  }

  @override
  Future<List<RuntimeInfo>> listPhpRuntimes() async {
    return runtimes;
  }

  void switchRuntime(int? runtimeId) {
    currentRuntimeId = runtimeId;
  }
}

class _FakeWebsiteConfigService extends WebsiteConfigService {
  _FakeWebsiteConfigService({
    required this.onUpdatePhpVersion,
  });

  final void Function(int? runtimeId) onUpdatePhpVersion;

  int updatePhpVersionCallCount = 0;
  int? lastRuntimeId;
  int crossSiteCallCount = 0;
  bool? lastCrossSiteEnabled;
  int composerCallCount = 0;
  String? lastComposerCommand;
  String? lastComposerDir;
  String? lastComposerUser;
  String? lastComposerExt;

  @override
  Future<void> executeComposer({
    required int websiteId,
    required String command,
    required String dir,
    required String user,
    String? extCommand,
  }) async {
    composerCallCount += 1;
    lastComposerCommand = command;
    lastComposerDir = dir;
    lastComposerUser = user;
    lastComposerExt = extCommand;
  }

  @override
  Future<void> changeCrossSiteAccess({
    required int websiteId,
    required bool enabled,
  }) async {
    crossSiteCallCount += 1;
    lastCrossSiteEnabled = enabled;
  }

  @override
  Future<FileInfo> fetchNginxConfigFile(int websiteId) async {
    return const FileInfo(
      name: 'example.conf',
      path: '/etc/nginx/conf.d/example.conf',
      type: 'file',
      size: 0,
    );
  }

  @override
  Future<WebsiteNginxScopeResponse> loadScope({
    required int websiteId,
    required NginxKey scope,
  }) async {
    return const WebsiteNginxScopeResponse();
  }

  @override
  Future<void> updatePhpVersion({
    required int websiteId,
    int? runtimeId,
  }) async {
    updatePhpVersionCallCount += 1;
    lastRuntimeId = runtimeId;
    onUpdatePhpVersion(runtimeId);
  }
}

void main() {
  test('WebsiteConfigProvider loads php runtime context', () async {
    final websiteRepository = _FakeWebsiteRepository(
      currentRuntimeId: 11,
      runtimes: const [
        RuntimeInfo(id: 11, name: 'php-8.2'),
        RuntimeInfo(id: 12, name: 'php-8.3'),
      ],
    );
    final configService = _FakeWebsiteConfigService(
      onUpdatePhpVersion: websiteRepository.switchRuntime,
    );

    final provider = WebsiteConfigProvider(
      websiteId: 1,
      service: configService,
      websiteRepository: websiteRepository,
    );

    await provider.loadAll();

    expect(provider.error, isNull);
    expect(provider.website?.runtimeId, 11);
    expect(provider.website?.runtimeName, 'php-8.2');
    expect(provider.phpRuntimes, hasLength(2));
    expect(provider.selectedRuntimeId, 11);
  });

  test('WebsiteConfigProvider updates php version and refreshes context',
      () async {
    final websiteRepository = _FakeWebsiteRepository(
      currentRuntimeId: 11,
      runtimes: const [
        RuntimeInfo(id: 11, name: 'php-8.2'),
        RuntimeInfo(id: 12, name: 'php-8.3'),
      ],
    );
    final configService = _FakeWebsiteConfigService(
      onUpdatePhpVersion: websiteRepository.switchRuntime,
    );

    final provider = WebsiteConfigProvider(
      websiteId: 1,
      service: configService,
      websiteRepository: websiteRepository,
    );

    await provider.loadAll();
    provider.setSelectedRuntimeId(12);
    final ok = await provider.updatePhpVersion();

    expect(ok, isTrue);
    expect(configService.updatePhpVersionCallCount, 1);
    expect(configService.lastRuntimeId, 12);
    expect(provider.website?.runtimeId, 12);
    expect(provider.website?.runtimeName, 'php-8.3');
  });

  test('WebsiteConfigProvider toggles cross-site protection', () async {
    final websiteRepository = _FakeWebsiteRepository(
      currentRuntimeId: 11,
      runtimes: const <RuntimeInfo>[RuntimeInfo(id: 11, name: 'php-8.2')],
    );
    final configService = _FakeWebsiteConfigService(
      onUpdatePhpVersion: websiteRepository.switchRuntime,
    );
    final provider = WebsiteConfigProvider(
      websiteId: 1,
      service: configService,
      websiteRepository: websiteRepository,
    );

    final enabled = await provider.toggleCrossSite(true);
    expect(enabled, isTrue);
    expect(configService.crossSiteCallCount, 1);
    expect(configService.lastCrossSiteEnabled, isTrue);

    final disabled = await provider.toggleCrossSite(false);
    expect(disabled, isTrue);
    expect(configService.lastCrossSiteEnabled, isFalse);
  });

  test('WebsiteConfigProvider forwards composer parameters', () async {
    final websiteRepository = _FakeWebsiteRepository(
      currentRuntimeId: 11,
      runtimes: const <RuntimeInfo>[RuntimeInfo(id: 11, name: 'php-8.2')],
    );
    final configService = _FakeWebsiteConfigService(
      onUpdatePhpVersion: websiteRepository.switchRuntime,
    );
    final provider = WebsiteConfigProvider(
      websiteId: 1,
      service: configService,
      websiteRepository: websiteRepository,
    );

    final ok = await provider.executeComposer(
      command: 'install',
      dir: '/var/www/example',
      user: 'www-data',
      extCommand: '--no-dev',
    );

    expect(ok, isTrue);
    expect(configService.composerCallCount, 1);
    expect(configService.lastComposerCommand, 'install');
    expect(configService.lastComposerDir, '/var/www/example');
    expect(configService.lastComposerUser, 'www-data');
    expect(configService.lastComposerExt, '--no-dev');
    expect(provider.isExecutingComposer, isFalse);
  });
}
