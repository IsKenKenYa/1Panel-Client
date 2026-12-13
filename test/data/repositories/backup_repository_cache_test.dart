import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/api/v2/backup_account_v2.dart';
import 'package:onepanel_client/core/cache/read_query_cache.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/network/dio_client.dart';
import 'package:onepanel_client/data/models/backup_account_models.dart';
import 'package:onepanel_client/data/models/backup_request_models.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/repositories/backup_repository.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SandboxPathProvider extends PathProviderPlatform {
  _SandboxPathProvider(this.root);

  final String root;

  @override
  Future<String?> getApplicationSupportPath() async => root;
}

Response<T> _response<T>(String path, T data) {
  return Response<T>(
    data: data,
    statusCode: 200,
    requestOptions: RequestOptions(path: path),
  );
}

BackupAccountInfo _account(int id) {
  return BackupAccountInfo(
    id: id,
    name: 'account-$id',
    type: 'S3',
    bucket: 'bucket',
    backupPath: '/1panel',
    accessKey: 'access-$id',
  );
}

BackupRecord _record(int id) {
  return BackupRecord(
    id: id,
    type: 'app',
    accountType: 'S3',
    accountName: 'account-$id',
    downloadAccountID: id,
    fileDir: '/1panel',
    fileName: 'record-$id.tar.gz',
    status: 'Success',
    createdAt: '2026-01-01 00:00:00',
  );
}

BackupOperate _operate(String name, {bool isPublic = false}) {
  return BackupOperate(
    id: 1,
    name: name,
    type: 'S3',
    isPublic: isPublic,
    accessKey: 'access',
    credential: 'secret',
    bucket: 'bucket',
    backupPath: '/1panel',
  );
}

class _StubBackupAccountV2Api extends BackupAccountV2Api {
  _StubBackupAccountV2Api() : super(DioClient(baseUrl: 'http://127.0.0.1'));

  int accountSearchLoads = 0;
  int recordSearchLoads = 0;
  int cronjobRecordLoads = 0;
  int optionLoads = 0;
  int clientInfoLoads = 0;
  int writes = 0;

  @override
  Future<Response<PageResult<BackupAccountInfo>>> searchBackupAccounts(
    BackupAccountSearchRequest request,
  ) async {
    accountSearchLoads++;
    return _response<PageResult<BackupAccountInfo>>(
      '/backups/search',
      PageResult<BackupAccountInfo>(
        items: <BackupAccountInfo>[_account(accountSearchLoads)],
        total: accountSearchLoads,
      ),
    );
  }

  @override
  Future<Response<List<BackupOption>>> getBackupAccountOptions() async {
    optionLoads++;
    return _response<List<BackupOption>>(
      '/backups/options',
      <BackupOption>[
        BackupOption(
          id: optionLoads,
          isPublic: false,
          name: 'option-$optionLoads',
          type: 'S3',
        ),
      ],
    );
  }

  @override
  Future<Response<BackupClientInfo>> getBackupClientInfo(
    String clientType,
  ) async {
    clientInfoLoads++;
    return _response<BackupClientInfo>(
      '/core/backups/client/$clientType',
      BackupClientInfo(
        clientId: 'client-$clientInfoLoads',
        clientSecret: 'secret-$clientInfoLoads',
        redirectUri: 'onepanel://backup/oauth',
      ),
    );
  }

  @override
  Future<Response<PageResult<BackupRecord>>> searchBackupRecords(
    BackupRecordQuery request, {
    String operateNode = 'local',
  }) async {
    recordSearchLoads++;
    return _response<PageResult<BackupRecord>>(
      '/backups/record/search',
      PageResult<BackupRecord>(
        items: <BackupRecord>[_record(recordSearchLoads)],
        total: recordSearchLoads,
      ),
    );
  }

  @override
  Future<Response<PageResult<BackupRecord>>> searchBackupRecordsByCronjob(
    BackupRecordByCronjobQuery request,
  ) async {
    cronjobRecordLoads++;
    return _response<PageResult<BackupRecord>>(
      '/backups/record/search/bycronjob',
      PageResult<BackupRecord>(
        items: <BackupRecord>[_record(cronjobRecordLoads)],
        total: cronjobRecordLoads,
      ),
    );
  }

  @override
  Future<Response<void>> createBackupAccount(BackupOperate request) async {
    writes++;
    return _response<void>('/backups', null);
  }

  @override
  Future<Response<void>> createCoreBackupAccount(BackupOperate request) async {
    writes++;
    return _response<void>('/core/backups', null);
  }

  @override
  Future<Response<void>> updateBackupAccount(BackupOperate request) async {
    writes++;
    return _response<void>('/backups/update', null);
  }

  @override
  Future<Response<void>> updateCoreBackupAccount(BackupOperate request) async {
    writes++;
    return _response<void>('/core/backups/update', null);
  }

  @override
  Future<Response<void>> deleteBackupAccount(OperateByID request) async {
    writes++;
    return _response<void>('/backups/del', null);
  }

  @override
  Future<Response<void>> deleteCoreBackupAccount(
    OperationWithName request,
  ) async {
    writes++;
    return _response<void>('/core/backups/del', null);
  }

  @override
  Future<Response<void>> refreshBackupToken(OperateByID request) async {
    writes++;
    return _response<void>('/backups/refresh/token', null);
  }

  @override
  Future<Response<void>> refreshCoreBackupToken(
    OperationWithName request,
  ) async {
    writes++;
    return _response<void>('/core/backups/refresh/token', null);
  }

  @override
  Future<Response<void>> deleteBackupRecords(
    BatchDelete request, {
    String operateNode = 'local',
  }) async {
    writes++;
    return _response<void>('/backups/record/del', null);
  }

  @override
  Future<Response<void>> updateRecordDescription({
    required int id,
    required String description,
    String operateNode = 'local',
  }) async {
    writes++;
    return _response<void>('/backups/record/description/update', null);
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
  late _StubBackupAccountV2Api api;
  late BackupRepository repository;
  var namespaceSequence = 0;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    sandbox = Directory('.dart_tool/backup_repository_cache_test');
    sandbox.createSync(recursive: true);
    originalPathProvider = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _SandboxPathProvider(sandbox.path);
    ApiConfigManager.useStorageNamespace('backup_cache_${namespaceSequence++}');
    now = DateTime(2026, 1, 1);
    cache = ReadQueryCache(clock: () => now, maxEntries: 16);
    api = _StubBackupAccountV2Api();
    repository = BackupRepository(backupApi: api, cache: cache);
  });

  tearDown(() {
    PathProviderPlatform.instance = originalPathProvider;
    ApiConfigManager.useStorageNamespace('');
    if (sandbox.existsSync()) {
      sandbox.deleteSync(recursive: true);
    }
  });

  test('命中缓存后不重复请求', () async {
    const accountQuery = BackupAccountSearchRequest();
    await repository.searchAccounts(accountQuery);
    await repository.searchAccounts(accountQuery);
    expect(api.accountSearchLoads, 1);

    const recordQuery = BackupRecordQuery(type: 'app');
    await repository.searchRecords(recordQuery);
    await repository.searchRecords(recordQuery);
    expect(api.recordSearchLoads, 1);

    const cronjobQuery = BackupRecordByCronjobQuery(cronjobID: 7);
    await repository.searchRecordsByCronjob(cronjobQuery);
    await repository.searchRecordsByCronjob(cronjobQuery);
    expect(api.cronjobRecordLoads, 1);

    await repository.getOptions();
    await repository.getOptions();
    expect(api.optionLoads, 1);

    await repository.getClientInfo('Onedrive');
    await repository.getClientInfo('Onedrive');
    expect(api.clientInfoLoads, 1);

    await repository.searchAccounts(
      const BackupAccountSearchRequest(keyword: 'paid'),
    );
    expect(api.accountSearchLoads, 2);

    await repository.searchRecords(
      const BackupRecordQuery(type: 'app', name: 'nextcloud'),
    );
    expect(api.recordSearchLoads, 2);

    await repository.getClientInfo('GoogleDrive');
    expect(api.clientInfoLoads, 2);
  });

  test('TTL 过期后重新请求', () async {
    const accountQuery = BackupAccountSearchRequest();
    await repository.searchAccounts(accountQuery);
    expect(api.accountSearchLoads, 1);
    now = now.add(ReadQueryTtl.list);
    await repository.searchAccounts(accountQuery);
    expect(api.accountSearchLoads, 2);

    const recordQuery = BackupRecordQuery(type: 'app');
    await repository.searchRecords(recordQuery);
    expect(api.recordSearchLoads, 1);
    now = now.add(ReadQueryTtl.list);
    await repository.searchRecords(recordQuery);
    expect(api.recordSearchLoads, 2);

    await repository.getOptions();
    expect(api.optionLoads, 1);
    now = now.add(ReadQueryTtl.metadata);
    await repository.getOptions();
    expect(api.optionLoads, 2);

    await repository.getClientInfo('Onedrive');
    expect(api.clientInfoLoads, 1);
    now = now.add(ReadQueryTtl.metadata);
    await repository.getClientInfo('Onedrive');
    expect(api.clientInfoLoads, 2);
  });

  test('不同服务器的缓存键不共享', () async {
    const accountQuery = BackupAccountSearchRequest();
    await _saveAndSelectServer('server-a');
    await repository.searchAccounts(accountQuery);
    await repository.searchAccounts(accountQuery);
    expect(api.accountSearchLoads, 1);

    await _saveAndSelectServer('server-b');
    await repository.searchAccounts(accountQuery);
    expect(api.accountSearchLoads, 2);

    await repository.deleteRecords(<int>[1]);
    await repository.searchAccounts(accountQuery);
    expect(api.accountSearchLoads, 3);

    await ApiConfigManager.setCurrentConfig('server-a');
    await repository.searchAccounts(accountQuery);
    expect(api.accountSearchLoads, 3);

    await _saveAndSelectServer('server-a');
    await repository.searchAccounts(accountQuery);
    expect(api.accountSearchLoads, 4);
  });

  test('写操作成功后按前缀失效备份缓存', () async {
    const accountQuery = BackupAccountSearchRequest();
    const recordQuery = BackupRecordQuery(type: 'app');
    const cronjobQuery = BackupRecordByCronjobQuery(cronjobID: 7);
    const account = BackupAccountInfo(id: 1, name: 'account-1', type: 'S3');

    await repository.searchAccounts(accountQuery);
    await repository.searchRecords(recordQuery);
    await repository.searchRecordsByCronjob(cronjobQuery);
    await repository.getOptions();
    await repository.getClientInfo('Onedrive');
    expect(api.accountSearchLoads, 1);
    expect(api.recordSearchLoads, 1);
    expect(api.cronjobRecordLoads, 1);
    expect(api.optionLoads, 1);
    expect(api.clientInfoLoads, 1);

    await repository.createAccount(_operate('created'));
    await repository.searchAccounts(accountQuery);
    await repository.searchRecords(recordQuery);
    await repository.searchRecordsByCronjob(cronjobQuery);
    await repository.getOptions();
    await repository.getClientInfo('Onedrive');
    expect(api.accountSearchLoads, 2);
    expect(api.recordSearchLoads, 2);
    expect(api.cronjobRecordLoads, 2);
    expect(api.optionLoads, 2);
    expect(api.clientInfoLoads, 2);

    await repository.updateAccount(_operate('updated'));
    await repository.searchAccounts(accountQuery);
    expect(api.accountSearchLoads, 3);

    await repository.deleteAccount(account);
    await repository.searchRecords(recordQuery);
    expect(api.recordSearchLoads, 3);

    await repository.refreshToken(account);
    await repository.searchRecordsByCronjob(cronjobQuery);
    expect(api.cronjobRecordLoads, 3);

    await repository.deleteRecords(<int>[1]);
    await repository.getOptions();
    expect(api.optionLoads, 3);

    await repository.updateRecordDescription(1, 'nightly dump');
    await repository.getClientInfo('Onedrive');
    expect(api.clientInfoLoads, 3);

    await repository.createAccount(_operate('published', isPublic: true));
    await repository.searchAccounts(accountQuery);
    expect(api.accountSearchLoads, 4);

    expect(api.writes, 7);
  });

  test('forceRefresh 穿透缓存并留下新结果', () async {
    const accountQuery = BackupAccountSearchRequest();
    final first = await repository.searchAccounts(accountQuery);
    expect(api.accountSearchLoads, 1);
    final refreshed = await repository.searchAccounts(
      accountQuery,
      forceRefresh: true,
    );
    expect(api.accountSearchLoads, 2);
    expect(identical(first, refreshed), isFalse);
    final cachedAgain = await repository.searchAccounts(accountQuery);
    expect(api.accountSearchLoads, 2);
    expect(identical(refreshed, cachedAgain), isTrue);
    expect(cachedAgain.items.single.name, 'account-2');

    const recordQuery = BackupRecordQuery(type: 'app');
    await repository.searchRecords(recordQuery);
    expect(api.recordSearchLoads, 1);
    await repository.searchRecords(recordQuery, forceRefresh: true);
    expect(api.recordSearchLoads, 2);
    await repository.searchRecords(recordQuery);
    expect(api.recordSearchLoads, 2);

    const cronjobQuery = BackupRecordByCronjobQuery(cronjobID: 7);
    await repository.searchRecordsByCronjob(cronjobQuery);
    expect(api.cronjobRecordLoads, 1);
    await repository.searchRecordsByCronjob(cronjobQuery, forceRefresh: true);
    expect(api.cronjobRecordLoads, 2);
    await repository.searchRecordsByCronjob(cronjobQuery);
    expect(api.cronjobRecordLoads, 2);

    await repository.getOptions();
    expect(api.optionLoads, 1);
    await repository.getOptions(forceRefresh: true);
    expect(api.optionLoads, 2);
    await repository.getOptions();
    expect(api.optionLoads, 2);

    await repository.getClientInfo('Onedrive');
    expect(api.clientInfoLoads, 1);
    await repository.getClientInfo('Onedrive', forceRefresh: true);
    expect(api.clientInfoLoads, 2);
    await repository.getClientInfo('Onedrive');
    expect(api.clientInfoLoads, 2);
  });
}
