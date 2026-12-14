import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/api/v2/setting_v2.dart';
import 'package:onepanel_client/api/v2/xpack_model_downloader_v2.dart';
import 'package:onepanel_client/core/cache/read_query_cache.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/network/dio_client.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/model_downloader_models.dart';
import 'package:onepanel_client/data/models/setting_models.dart';
import 'package:onepanel_client/data/repositories/model_downloader_repository.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SandboxPathProvider extends PathProviderPlatform {
  _SandboxPathProvider(this.root);

  final String root;

  @override
  Future<String?> getApplicationSupportPath() async => root;
}

Response<T> _ok<T>(T data, String path) => Response<T>(
      data: data,
      statusCode: 200,
      requestOptions: RequestOptions(path: path),
    );

class _StubXpackModelDownloaderV2Api extends XpackModelDownloaderV2Api {
  _StubXpackModelDownloaderV2Api()
      : super(DioClient(baseUrl: 'http://127.0.0.1'));

  int featuredLoads = 0;
  int hfSearchLoads = 0;
  int hfInfoLoads = 0;
  int modelScopeSearchLoads = 0;
  int modelScopeInfoLoads = 0;
  int localLoads = 0;
  int taskLoads = 0;

  @override
  Future<Response<FeaturedModelPage>> searchFeaturedModels(
    FeaturedModelSearch request,
  ) async {
    featuredLoads++;
    return _ok(
      const FeaturedModelPage(),
      '/xpack/model/downloader/featured/search',
    );
  }

  @override
  Future<Response<PageResult<ModelItem>>> searchHuggingFaceModels(
    ModelSearch request,
  ) async {
    hfSearchLoads++;
    return _ok(
      const PageResult<ModelItem>(items: <ModelItem>[], total: 0),
      '/xpack/model/downloader/hf/search',
    );
  }

  @override
  Future<Response<ModelInfo>> getHuggingFaceModelInfo(
    ModelInfoReq request,
  ) async {
    hfInfoLoads++;
    return _ok(const ModelInfo(), '/xpack/model/downloader/hf/info');
  }

  @override
  Future<Response<PageResult<ModelItem>>> searchModelScopeModels(
    ModelSearch request,
  ) async {
    modelScopeSearchLoads++;
    return _ok(
      const PageResult<ModelItem>(items: <ModelItem>[], total: 0),
      '/xpack/model/downloader/modelscope/search',
    );
  }

  @override
  Future<Response<ModelInfo>> getModelScopeModelInfo(
    ModelInfoReq request,
  ) async {
    modelScopeInfoLoads++;
    return _ok(const ModelInfo(), '/xpack/model/downloader/modelscope/info');
  }

  @override
  Future<Response<PageResult<LocalModelItem>>> searchLocalModels(
    LocalModelSearch request,
  ) async {
    localLoads++;
    return _ok(
      const PageResult<LocalModelItem>(items: <LocalModelItem>[], total: 0),
      '/xpack/model/downloader/local/search',
    );
  }

  @override
  Future<Response<PageResult<ModelDownloadTaskItem>>> searchDownloadTasks(
    ModelDownloadTaskSearch request,
  ) async {
    taskLoads++;
    return _ok(
      const PageResult<ModelDownloadTaskItem>(
        items: <ModelDownloadTaskItem>[],
        total: 0,
      ),
      '/xpack/model/downloader/tasks/search',
    );
  }
}

class _StubSettingV2Api extends SettingV2Api {
  _StubSettingV2Api() : super(DioClient(baseUrl: 'http://127.0.0.1'));

  int settingsLoads = 0;

  @override
  Future<Response<ModelDownloaderSetting>> getModelDownloaderSettings() async {
    settingsLoads++;
    return _ok(
      const ModelDownloaderSetting(modelDir: '/opt/models'),
      '/xpack/model/downloader/settings',
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DateTime now;
  late Directory sandbox;
  late PathProviderPlatform originalPathProvider;
  late ReadQueryCache cache;
  late _StubXpackModelDownloaderV2Api api;
  late _StubSettingV2Api settingApi;
  late ModelDownloaderRepository repository;
  var namespaceSequence = 0;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    sandbox = Directory('.dart_tool/model_downloader_repository_cache_test');
    sandbox.createSync(recursive: true);
    originalPathProvider = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _SandboxPathProvider(sandbox.path);
    ApiConfigManager.useStorageNamespace(
      'model_downloader_cache_${namespaceSequence++}',
    );
    now = DateTime(2026, 1, 1);
    cache = ReadQueryCache(clock: () => now, maxEntries: 16);
    api = _StubXpackModelDownloaderV2Api();
    settingApi = _StubSettingV2Api();
    repository = ModelDownloaderRepository(
      api: api,
      settingApi: settingApi,
      cache: cache,
    );
  });

  tearDown(() {
    PathProviderPlatform.instance = originalPathProvider;
    ApiConfigManager.useStorageNamespace('');
    if (sandbox.existsSync()) {
      sandbox.deleteSync(recursive: true);
    }
  });

  test('forceRefresh 绕过未过期的缓存', () async {
    await repository.searchFeatured();
    await repository.searchFeatured(forceRefresh: true);
    expect(api.featuredLoads, 2);

    await repository.searchHuggingFace();
    await repository.searchHuggingFace(forceRefresh: true);
    expect(api.hfSearchLoads, 2);

    await repository.getHuggingFaceInfo('org/model');
    await repository.getHuggingFaceInfo('org/model', forceRefresh: true);
    expect(api.hfInfoLoads, 2);

    await repository.searchModelScope();
    await repository.searchModelScope(forceRefresh: true);
    expect(api.modelScopeSearchLoads, 2);

    await repository.getModelScopeInfo('org/model');
    await repository.getModelScopeInfo('org/model', forceRefresh: true);
    expect(api.modelScopeInfoLoads, 2);

    await repository.searchLocal();
    await repository.searchLocal(forceRefresh: true);
    expect(api.localLoads, 2);

    await repository.searchTasks();
    await repository.searchTasks(forceRefresh: true);
    expect(api.taskLoads, 2);

    await repository.getSettings();
    await repository.getSettings(forceRefresh: true);
    expect(settingApi.settingsLoads, 2);
  });
}
