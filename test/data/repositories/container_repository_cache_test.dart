import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/core/cache/read_query_cache.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/container_models.dart';
import 'package:onepanel_client/data/repositories/container_repository.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SandboxPathProvider extends PathProviderPlatform {
  _SandboxPathProvider(this.root);

  final String root;

  @override
  Future<String?> getApplicationSupportPath() async => root;
}

const _composePath = '/api/v2/containers/compose/search';
const _imagePath = '/api/v2/containers/image/all';
const _repoPath = '/api/v2/containers/repo/search';
const _networkPath = '/api/v2/containers/network/search';
const _volumePath = '/api/v2/containers/volume/search';
const _formPath = '/api/v2/containers/info';

Map<String, dynamic> _page(List<Map<String, dynamic>> items) {
  return <String, dynamic>{
    'items': items,
    'total': items.length,
    'page': 1,
    'pageSize': 20,
    'totalPages': 1,
  };
}

Object? _dataFor(String path) {
  switch (path) {
    case _composePath:
      return _page(<Map<String, dynamic>>[
        <String, dynamic>{'id': '1', 'name': 'demo'},
      ]);
    case _imagePath:
      return <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'sha256:abc',
          'tags': <String>['nginx:latest'],
        },
      ];
    case _repoPath:
      return _page(<Map<String, dynamic>>[
        <String, dynamic>{
          'id': 1,
          'name': 'docker.io',
          'downloadUrl': 'https://docker.io',
          'createdAt': '2026-01-01 00:00:00',
          'updatedAt': '2026-01-01 00:00:00',
        },
      ]);
    case _networkPath:
      return _page(<Map<String, dynamic>>[
        <String, dynamic>{'name': 'bridge'},
      ]);
    case _volumePath:
      return _page(<Map<String, dynamic>>[
        <String, dynamic>{'name': 'data'},
      ]);
    case _formPath:
      return <String, dynamic>{'name': 'demo', 'image': 'nginx:latest'};
  }
  return null;
}

Future<void> _saveAndSelectServer(String id, String baseUrl) async {
  await ApiConfigManager.saveConfig(
    ApiConfig(id: id, name: id, url: baseUrl, apiKey: 'api-key-$id'),
  );
  await ApiConfigManager.setCurrentConfig(id);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DateTime now;
  late Directory sandbox;
  late PathProviderPlatform originalPathProvider;
  late HttpOverrides? originalOverrides;
  late HttpServer server;
  late String baseUrl;
  late ReadQueryCache cache;
  late ContainerRepository repository;
  late Map<String, int> hits;
  var namespaceSequence = 0;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    sandbox = Directory('.dart_tool/container_repository_cache_test');
    sandbox.createSync(recursive: true);
    originalPathProvider = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _SandboxPathProvider(sandbox.path);
    ApiConfigManager.useStorageNamespace(
      'container_cache_${namespaceSequence++}',
    );
    originalOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
    hits = <String, int>{};
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((HttpRequest request) async {
      final path = request.uri.path;
      hits[path] = (hits[path] ?? 0) + 1;
      await utf8.decoder.bind(request).join();
      request.response.statusCode = 200;
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode(<String, dynamic>{
        'code': 200,
        'message': 'ok',
        'data': _dataFor(path),
      }));
      await request.response.close();
    });
    baseUrl = 'http://${server.address.host}:${server.port}';
    now = DateTime(2026, 1, 1);
    cache = ReadQueryCache(clock: () => now, maxEntries: 16);
    await _saveAndSelectServer('server-a', baseUrl);
    repository = ContainerRepository(cache: cache);
  });

  tearDown(() async {
    await server.close(force: true);
    HttpOverrides.global = originalOverrides;
    PathProviderPlatform.instance = originalPathProvider;
    ApiConfigManager.useStorageNamespace('');
    if (sandbox.existsSync()) {
      sandbox.deleteSync(recursive: true);
    }
  });

  test('命中缓存后不重复请求', () async {
    await repository.listComposeProjectsPage();
    await repository.listComposeProjectsPage();
    expect(hits[_composePath], 1);

    await repository.listContainerImages();
    await repository.listContainerImages();
    expect(hits[_imagePath], 1);

    const repoRequest = SearchWithPage(page: 1, pageSize: 20);
    await repository.searchContainerRepos(repoRequest);
    await repository.searchContainerRepos(repoRequest);
    expect(hits[_repoPath], 1);

    await repository.searchContainerNetworks();
    await repository.searchContainerNetworks();
    expect(hits[_networkPath], 1);

    await repository.searchContainerVolumes();
    await repository.searchContainerVolumes();
    expect(hits[_volumePath], 1);

    await repository.loadContainerForm('demo');
    await repository.loadContainerForm('demo');
    expect(hits[_formPath], 1);
  });

  test('不同参数的查询使用不同缓存键', () async {
    await repository.listComposeProjectsPage(page: 1);
    await repository.listComposeProjectsPage(page: 2);
    expect(hits[_composePath], 2);

    await repository.searchContainerRepos(
      const SearchWithPage(page: 1, pageSize: 20, info: 'mysql'),
    );
    await repository.searchContainerRepos(
      const SearchWithPage(page: 1, pageSize: 20, info: 'redis'),
    );
    expect(hits[_repoPath], 2);

    await repository.searchContainerNetworks(info: 'bridge');
    await repository.searchContainerNetworks(info: 'host');
    expect(hits[_networkPath], 2);

    await repository.searchContainerVolumes(info: 'data');
    await repository.searchContainerVolumes(info: 'logs');
    expect(hits[_volumePath], 2);

    await repository.loadContainerForm('demo');
    await repository.loadContainerForm('other');
    expect(hits[_formPath], 2);
  });

  test('TTL 过期后重新请求', () async {
    await repository.listContainerImages();
    expect(hits[_imagePath], 1);
    now = now.add(ReadQueryTtl.list);
    await repository.listContainerImages();
    expect(hits[_imagePath], 2);

    await repository.loadContainerForm('demo');
    expect(hits[_formPath], 1);
    now = now.add(ReadQueryTtl.metadata);
    await repository.loadContainerForm('demo');
    expect(hits[_formPath], 2);
  });

  test('写操作成功后按前缀失效容器缓存', () async {
    await repository.listComposeProjectsPage();
    await repository.listContainerImages();
    await repository.searchContainerRepos(
      const SearchWithPage(page: 1, pageSize: 20),
    );
    await repository.searchContainerNetworks();
    await repository.searchContainerVolumes();
    await repository.loadContainerForm('demo');
    expect(hits[_composePath], 1);
    expect(hits[_imagePath], 1);
    expect(hits[_repoPath], 1);
    expect(hits[_networkPath], 1);
    expect(hits[_volumePath], 1);
    expect(hits[_formPath], 1);

    await repository.createComposeProject(
      const ContainerComposeCreate(from: 'edit', name: 'demo'),
    );
    await repository.listComposeProjectsPage();
    expect(hits[_composePath], 2);

    await repository.updateContainerFromForm(
      <String, dynamic>{'name': 'demo', 'image': 'nginx:latest'},
    );
    await repository.loadContainerForm('demo');
    expect(hits[_formPath], 2);

    await repository.createContainerFromForm(
      <String, dynamic>{'name': 'demo', 'image': 'nginx:latest'},
    );
    await repository.loadContainerForm('demo');
    expect(hits[_formPath], 3);

    await repository.tagImage(
      const ImageTag(sourceID: 'sha256:abc', tags: <String>['nginx:latest']),
    );
    await repository.listContainerImages();
    expect(hits[_imagePath], 2);

    await repository.saveImage(
      const ImageSave(tagName: 'nginx:latest', path: '/data/a.tar', name: 'nginx'),
    );
    await repository.listContainerImages();
    expect(hits[_imagePath], 2);

    await repository.pushImage(
      const ImagePush(repoID: 1, tagName: 'nginx:latest', name: 'nginx'),
    );
    await repository.listContainerImages();
    expect(hits[_imagePath], 2);

    await repository.loadImage(
      const ImageLoad(paths: <String>['/data/a.tar']),
    );
    await repository.listContainerImages();
    expect(hits[_imagePath], 3);

    // 前面的写入会整体失效容器缓存，这里先各自读一次把缓存暖起来，
    // 再验证「不影响列表的写操作」不会再次清空缓存。
    await repository.searchContainerRepos(
      const SearchWithPage(page: 1, pageSize: 20),
    );
    await repository.searchContainerNetworks();
    await repository.searchContainerVolumes();
    final repoHits = hits[_repoPath];
    final networkHits = hits[_networkPath];
    final volumeHits = hits[_volumePath];

    await repository.updateDaemonJson(<String, dynamic>{
      'registry-mirrors': <String>[],
    });
    await repository.searchContainerRepos(
      const SearchWithPage(page: 1, pageSize: 20),
    );
    expect(hits[_repoPath], repoHits);

    await repository.updateIpv6Option(const Ipv6Option(ip6Tables: true));
    await repository.searchContainerNetworks();
    expect(hits[_networkPath], networkHits);

    await repository.updateLogOption(const LogOption(logMaxSize: '10m'));
    await repository.searchContainerVolumes();
    expect(hits[_volumePath], volumeHits);
  });

  test('forceRefresh 绕过未过期的缓存', () async {
    await repository.listComposeProjectsPage();
    await repository.listComposeProjectsPage(forceRefresh: true);
    expect(hits[_composePath], 2);

    await repository.searchContainerRepos(
      const SearchWithPage(page: 1, pageSize: 20),
    );
    await repository.searchContainerRepos(
      const SearchWithPage(page: 1, pageSize: 20),
      forceRefresh: true,
    );
    expect(hits[_repoPath], 2);

    await repository.loadContainerForm('demo');
    await repository.loadContainerForm('demo', forceRefresh: true);
    expect(hits[_formPath], 2);
  });

  test('不同服务器的缓存键不共享', () async {
    await repository.listContainerImages();
    await repository.listContainerImages();
    expect(hits[_imagePath], 1);

    await _saveAndSelectServer('server-b', baseUrl);
    await repository.listContainerImages();
    expect(hits[_imagePath], 2);

    await ApiConfigManager.setCurrentConfig('server-a');
    await repository.listContainerImages();
    expect(hits[_imagePath], 2);
  });
}
