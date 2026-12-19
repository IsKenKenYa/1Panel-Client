import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/api/v2/cronjob_v2.dart';
import 'package:kenpanel_cache/read_query_cache.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/network/dio_client.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/cronjob_form_request_models.dart';
import 'package:onepanel_client/data/models/cronjob_form_response_models.dart';
import 'package:onepanel_client/data/models/cronjob_list_models.dart';
import 'package:onepanel_client/data/models/cronjob_record_models.dart';
import 'package:onepanel_client/data/repositories/cronjob_form_repository.dart';
import 'package:onepanel_client/data/repositories/cronjob_repository.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SandboxPathProvider extends PathProviderPlatform {
  _SandboxPathProvider(this.root);

  final String root;

  @override
  Future<String?> getApplicationSupportPath() async => root;
}

CronjobSummary _summary(int id) {
  return CronjobSummary(
    id: id,
    name: 'job-$id',
    type: 'shell',
    groupId: 1,
    groupBelong: 'Default',
    spec: '0 0 * * *',
    specCustom: false,
    status: 'Enable',
    lastRecordStatus: 'Success',
    lastRecordTime: '2026-01-01 00:00:00',
    retainCopies: 1,
    scriptMode: '',
    command: 'echo ok',
    executor: 'root',
  );
}

CronjobRecordInfo _record(int id) {
  return CronjobRecordInfo(
    id: id,
    taskId: 'task-$id',
    startTime: '2026-01-01 00:00:00',
    status: 'Success',
    message: 'finished',
    targetPath: '/tmp/result',
    interval: 60,
    file: 'record.log',
  );
}

CronjobOperateRequest _operateRequest(String name) {
  return CronjobOperateRequest(
    name: name,
    groupID: 1,
    type: 'shell',
    specCustom: false,
    spec: '0 0 * * *',
  );
}

class _StubCronjobV2Api extends CronjobV2Api {
  _StubCronjobV2Api() : super(DioClient(baseUrl: 'http://127.0.0.1'));

  int searchLoads = 0;
  int recordLoads = 0;
  int scriptLoads = 0;
  int nextHandleLoads = 0;
  int writes = 0;

  @override
  Future<Response<PageResult<CronjobSummary>>> searchCronjobs(
    CronjobListQuery request,
  ) async {
    searchLoads++;
    return Response<PageResult<CronjobSummary>>(
      data: PageResult<CronjobSummary>(
        items: <CronjobSummary>[_summary(searchLoads)],
        total: searchLoads,
      ),
      statusCode: 200,
      requestOptions: RequestOptions(path: '/cronjobs/search'),
    );
  }

  @override
  Future<Response<PageResult<CronjobRecordInfo>>> searchCronjobRecords(
    CronjobRecordQuery request,
  ) async {
    recordLoads++;
    return Response<PageResult<CronjobRecordInfo>>(
      data: PageResult<CronjobRecordInfo>(
        items: <CronjobRecordInfo>[_record(recordLoads)],
        total: recordLoads,
      ),
      statusCode: 200,
      requestOptions: RequestOptions(path: '/cronjobs/search/records'),
    );
  }

  @override
  Future<Response<List<CronjobScriptOption>>> getScriptOptions() async {
    scriptLoads++;
    return Response<List<CronjobScriptOption>>(
      data: <CronjobScriptOption>[
        CronjobScriptOption(id: scriptLoads, name: 'script-$scriptLoads'),
      ],
      statusCode: 200,
      requestOptions: RequestOptions(path: '/cronjobs/script/options'),
    );
  }

  @override
  Future<Response<List<String>>> loadNextHandle(
    CronjobNextPreviewRequest request,
  ) async {
    nextHandleLoads++;
    return Response<List<String>>(
      data: <String>['2026-01-02 00:00:00'],
      statusCode: 200,
      requestOptions: RequestOptions(path: '/cronjobs/next'),
    );
  }

  @override
  Future<Response<void>> updateCronjobStatus(CronjobStatusUpdate request) async {
    writes++;
    return _voidResponse('/cronjobs/status');
  }

  @override
  Future<Response<void>> updateCronjobGroup({
    required int id,
    required int groupId,
  }) async {
    writes++;
    return _voidResponse('/cronjobs/group/update');
  }

  @override
  Future<Response<void>> handleCronjobOnce(CronjobHandleRequest request) async {
    writes++;
    return _voidResponse('/cronjobs/handle');
  }

  @override
  Future<Response<void>> stopCronjob(int id) async {
    writes++;
    return _voidResponse('/cronjobs/stop');
  }

  @override
  Future<Response<void>> deleteCronjob(CronjobBatchDeleteRequest request) async {
    writes++;
    return _voidResponse('/cronjobs/del');
  }

  @override
  Future<Response<void>> cleanRecords(CronjobRecordCleanRequest request) async {
    writes++;
    return _voidResponse('/cronjobs/records/clean');
  }

  @override
  Future<Response<void>> createCronjob(CronjobOperateRequest request) async {
    writes++;
    return _voidResponse('/cronjobs');
  }

  @override
  Future<Response<void>> updateCronjob(CronjobOperateRequest request) async {
    writes++;
    return _voidResponse('/cronjobs/update');
  }

  @override
  Future<Response<CronjobImportResult>> importCronjobs(
    CronjobImportRequest request,
  ) async {
    writes++;
    return Response<CronjobImportResult>(
      data: const CronjobImportResult(),
      statusCode: 200,
      requestOptions: RequestOptions(path: '/cronjobs/import'),
    );
  }

  Response<void> _voidResponse(String path) {
    return Response<void>(
      statusCode: 200,
      requestOptions: RequestOptions(path: path),
    );
  }
}

Future<void> _saveAndSelectServer(String id) async {
  await ApiConfigManager.saveConfig(
    ApiConfig(
      id: id,
      name: id,
      url: 'http://127.0.0.1',
      apiKey: 'api-key-$id',
    ),
  );
  await ApiConfigManager.setCurrentConfig(id);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DateTime now;
  late Directory sandbox;
  late PathProviderPlatform originalPathProvider;
  late ReadQueryCache cache;
  late _StubCronjobV2Api api;
  late CronjobRepository repository;
  late CronjobFormRepository formRepository;
  var namespaceSequence = 0;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    sandbox = Directory('.dart_tool/cronjob_repository_cache_test');
    sandbox.createSync(recursive: true);
    originalPathProvider = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _SandboxPathProvider(sandbox.path);
    ApiConfigManager.useStorageNamespace('cronjob_cache_${namespaceSequence++}');
    now = DateTime(2026, 1, 1);
    cache = ReadQueryCache(clock: () => now, maxEntries: 16);
    api = _StubCronjobV2Api();
    repository = CronjobRepository(api: api, cache: cache);
    formRepository = CronjobFormRepository(cronjobApi: api, cache: cache);
  });

  tearDown(() {
    PathProviderPlatform.instance = originalPathProvider;
    ApiConfigManager.useStorageNamespace('');
    if (sandbox.existsSync()) {
      sandbox.deleteSync(recursive: true);
    }
  });

  test('命中缓存后不重复请求', () async {
    const query = CronjobListQuery();
    await repository.searchCronjobs(query);
    await repository.searchCronjobs(query);
    expect(api.searchLoads, 1);

    const recordQuery = CronjobRecordQuery(cronjobId: 1);
    await repository.searchRecords(recordQuery);
    await repository.searchRecords(recordQuery);
    expect(api.recordLoads, 1);

    // 列表仓库与表单仓库共用同一个脚本选项键，两个入口合计只请求一次。
    await repository.loadScriptOptions();
    await formRepository.loadScriptOptions();
    expect(api.scriptLoads, 1);
  });

  test('列表命中缓存时仍然按需请求下次执行时间', () async {
    const query = CronjobListQuery();
    await repository.searchCronjobsWithPreview(query);
    await repository.searchCronjobsWithPreview(query);
    expect(api.searchLoads, 1);
    expect(api.nextHandleLoads, 2);
  });

  test('TTL 过期后重新请求', () async {
    const query = CronjobListQuery();
    await repository.searchCronjobs(query);
    expect(api.searchLoads, 1);
    now = now.add(ReadQueryTtl.list);
    await repository.searchCronjobs(query);
    expect(api.searchLoads, 2);

    const recordQuery = CronjobRecordQuery(cronjobId: 1);
    await repository.searchRecords(recordQuery);
    expect(api.recordLoads, 1);
    now = now.add(ReadQueryTtl.list);
    await repository.searchRecords(recordQuery);
    expect(api.recordLoads, 2);

    await repository.loadScriptOptions();
    expect(api.scriptLoads, 1);
    now = now.add(ReadQueryTtl.metadata);
    await repository.loadScriptOptions();
    expect(api.scriptLoads, 2);
  });

  test('不同服务器的缓存键不共享', () async {
    const query = CronjobListQuery();
    await _saveAndSelectServer('server-a');
    await repository.searchCronjobs(query);
    await repository.searchCronjobs(query);
    expect(api.searchLoads, 1);

    await _saveAndSelectServer('server-b');
    await repository.searchCronjobs(query);
    expect(api.searchLoads, 2);

    await repository.updateStatus(
      const CronjobStatusUpdate(id: 1, status: 'Disable'),
    );
    await repository.searchCronjobs(query);
    expect(api.searchLoads, 3);

    // server-b 的写操作不会失效 server-a 的缓存。
    await ApiConfigManager.setCurrentConfig('server-a');
    await repository.searchCronjobs(query);
    expect(api.searchLoads, 3);

    // 同一服务器重新保存会更换 revision，缓存键随之更换。
    await _saveAndSelectServer('server-a');
    await repository.searchCronjobs(query);
    expect(api.searchLoads, 4);
  });

  test('写操作成功后按前缀失效计划任务缓存', () async {
    const query = CronjobListQuery();
    const recordQuery = CronjobRecordQuery(cronjobId: 1);
    await repository.searchCronjobs(query);
    await repository.searchRecords(recordQuery);
    await repository.loadScriptOptions();
    expect(api.searchLoads, 1);
    expect(api.recordLoads, 1);
    expect(api.scriptLoads, 1);

    await repository.updateStatus(
      const CronjobStatusUpdate(id: 1, status: 'Disable'),
    );
    await repository.searchCronjobs(query);
    await repository.searchRecords(recordQuery);
    await repository.loadScriptOptions();
    expect(api.searchLoads, 2);
    expect(api.recordLoads, 2);
    expect(api.scriptLoads, 2);

    // 表单仓库与列表仓库失效同一前缀：表单创建后列表读到新数据。
    await formRepository.createCronjob(_operateRequest('created'));
    await repository.searchCronjobs(query);
    expect(api.searchLoads, 3);

    await repository.updateGroup(id: 1, groupId: 2);
    await repository.searchCronjobs(query);
    expect(api.searchLoads, 4);

    await repository.handleOnce(1);
    await repository.searchCronjobs(query);
    expect(api.searchLoads, 5);

    await repository.stop(1);
    await repository.searchCronjobs(query);
    expect(api.searchLoads, 6);

    await repository.delete(const CronjobBatchDeleteRequest(ids: <int>[1]));
    await repository.searchCronjobs(query);
    expect(api.searchLoads, 7);

    await repository.deleteById(1);
    await repository.searchCronjobs(query);
    expect(api.searchLoads, 8);

    await repository.cleanRecords(
      const CronjobRecordCleanRequest(cronjobId: 1),
    );
    await repository.searchRecords(recordQuery);
    expect(api.recordLoads, 3);

    await formRepository.updateCronjob(_operateRequest('updated'));
    await repository.searchCronjobs(query);
    expect(api.searchLoads, 9);

    await formRepository.deleteCronjob(
      const CronjobBatchDeleteRequest(ids: <int>[1]),
    );
    await repository.searchCronjobs(query);
    expect(api.searchLoads, 10);

    await formRepository.importCronjobs(const <CronjobTransItem>[]);
    await repository.searchCronjobs(query);
    expect(api.searchLoads, 11);

    expect(api.writes, 11);
  });

  test('forceRefresh 穿透缓存并留下新结果', () async {
    const query = CronjobListQuery();
    final first = await repository.searchCronjobs(query);
    expect(api.searchLoads, 1);
    final refreshed = await repository.searchCronjobs(query, forceRefresh: true);
    expect(api.searchLoads, 2);
    expect(identical(first, refreshed), isFalse);
    final cachedAgain = await repository.searchCronjobs(query);
    expect(api.searchLoads, 2);
    expect(identical(refreshed, cachedAgain), isTrue);

    const recordQuery = CronjobRecordQuery(cronjobId: 1);
    await repository.searchRecords(recordQuery);
    expect(api.recordLoads, 1);
    await repository.searchRecords(recordQuery, forceRefresh: true);
    expect(api.recordLoads, 2);
    await repository.searchRecords(recordQuery);
    expect(api.recordLoads, 2);

    await repository.loadScriptOptions();
    expect(api.scriptLoads, 1);
    await repository.loadScriptOptions(forceRefresh: true);
    expect(api.scriptLoads, 2);
    final shared = await formRepository.loadScriptOptions();
    expect(api.scriptLoads, 2);
    expect(shared.single.name, 'script-2');
  });
}
