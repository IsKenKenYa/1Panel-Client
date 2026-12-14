import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onepanel_client/api/v2/vm_v2.dart';
import 'package:onepanel_client/core/cache/read_query_cache.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/network/dio_client.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/vm/vm_models.dart';
import 'package:onepanel_client/data/models/vm/vm_resource_models.dart';
import 'package:onepanel_client/data/repositories/vm_repository.dart';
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

const VMEnvironment _environment = VMEnvironment(
  arch: 'x86_64',
  archSupported: true,
  ready: true,
  helperExist: true,
  helperMessage: '',
  kvmExist: true,
  kvmMessage: '',
  libvirtExist: true,
  libvirtActive: true,
  libvirtMessage: '',
  storageExist: true,
  storageMessage: '',
);

const VMGraphics _graphics = VMGraphics(
  type: 'vnc',
  port: '5900',
  listen: '127.0.0.1',
);

VMItem _vmItem(String name) => VMItem(
      id: name.hashCode,
      name: name,
      uuid: 'uuid-$name',
      cpu: 2,
      memory: 2048,
      diskSize: 1073741824,
      diskBus: 'virtio',
      diskPath: '/vm/$name.qcow2',
      storagePool: 'default',
      isoPaths: const <String>[],
      imagePath: '',
      network: 'default',
      bootOrder: 'hd',
      autoStart: false,
      status: 'running',
      disks: const <VMDisk>[],
      interfaces: const <VMInterface>[],
      taskID: '',
      createTaskID: '',
      description: '',
    );

class _StubVMV2Api extends VMV2Api {
  _StubVMV2Api() : super(DioClient(baseUrl: 'http://127.0.0.1'));

  int environmentLoads = 0;
  int searchLoads = 0;
  int infoLoads = 0;
  int statsLoads = 0;
  int consoleLoads = 0;
  int templateLoads = 0;
  int snapshotLoads = 0;
  int isoLoads = 0;
  int isoSearchLoads = 0;
  int networkLoads = 0;
  int storageLoads = 0;
  int bridgeLoads = 0;
  int interfaceLoads = 0;
  int healthLoads = 0;
  int orphanScanLoads = 0;
  int writes = 0;

  @override
  Future<Response<VMEnvironment>> getVMEnvironment() async {
    environmentLoads++;
    return _ok(_environment, '/vms/environment');
  }

  @override
  Future<Response<void>> enableVMEnvironment() async {
    writes++;
    return _ok<void>(null, '/vms/environment/enable');
  }

  @override
  Future<Response<VMSearchResult>> searchVMs(SearchWithPage request) async {
    searchLoads++;
    return _ok(
      VMSearchResult(
        items: <VMItem>[_vmItem('vm-$searchLoads')],
        total: searchLoads,
        limit: 0,
      ),
      '/vms/search',
    );
  }

  @override
  Future<Response<VMItem>> getVMInfo(VMInfoReq request) async {
    infoLoads++;
    return _ok(_vmItem(request.name), '/vms/info');
  }

  @override
  Future<Response<VMHealthCheckResult>> healthCheckVM(
    OperationWithName request,
  ) async {
    healthLoads++;
    return _ok(
      const VMHealthCheckResult(
        pass: 1,
        warn: 0,
        fail: 0,
        items: <VMHealthCheckItem>[],
      ),
      '/vms/health/check',
    );
  }

  @override
  Future<Response<VMStats>> getVMStats(OperationWithName request) async {
    statsLoads++;
    return _ok(
      VMStats(
        name: request.name,
        status: 'running',
        timestamp: statsLoads,
        cpuTime: 0,
        vcpu: 1,
        memory: const VMMemoryStats(
          availableKiB: 1,
          unusedKiB: 1,
          usableKiB: 1,
          rssKiB: 1,
          actualKiB: 1,
        ),
        disk: const VMDiskStats(
          readBytes: 1,
          writeBytes: 1,
          readReqs: 1,
          writeReqs: 1,
        ),
        network: const VMNetworkStats(
          rxBytes: 1,
          txBytes: 1,
          rxPackets: 1,
          txPackets: 1,
        ),
      ),
      '/vms/stats',
    );
  }

  @override
  Future<Response<VMTaskResp>> deleteVM(VMDelete request) async {
    writes++;
    return _ok(VMTaskResp(taskID: 'task-$writes'), '/vms/del');
  }

  @override
  Future<Response<VMGraphics>> getVMConsole(
    OperationWithName request,
  ) async {
    consoleLoads++;
    return _ok(_graphics, '/vms/console');
  }

  @override
  Future<Response<List<VMTemplateItem>>> listVMTemplates() async {
    templateLoads++;
    return _ok(const <VMTemplateItem>[], '/vms/templates/list');
  }

  @override
  Future<Response<VMTaskResp>> createVMTemplate(
    VMTemplateCreate request,
  ) async {
    writes++;
    return _ok(VMTaskResp(taskID: 'task-$writes'), '/vms/templates');
  }

  @override
  Future<Response<List<VMSnapshotItem>>> listVMSnapshots(
    OperationWithName request,
  ) async {
    snapshotLoads++;
    return _ok(const <VMSnapshotItem>[], '/vms/snapshots/list');
  }

  @override
  Future<Response<List<VMIsoItem>>> listVMIso() async {
    isoLoads++;
    return _ok(const <VMIsoItem>[], '/vms/iso/list');
  }

  @override
  Future<Response<PageResult<VMIsoItem>>> searchVMIso(
    SearchWithPage request,
  ) async {
    isoSearchLoads++;
    return _ok(
      const PageResult<VMIsoItem>(
        items: <VMIsoItem>[],
        total: 0,
        page: 1,
        pageSize: 20,
        totalPages: 0,
      ),
      '/vms/iso/search',
    );
  }

  @override
  Future<Response<void>> deleteVMIso(VMIsoDelete request) async {
    writes++;
    return _ok<void>(null, '/vms/iso/del');
  }

  @override
  Future<Response<List<VMNetworkItem>>> listVMNetworks() async {
    networkLoads++;
    return _ok(const <VMNetworkItem>[], '/vms/networks/list');
  }

  @override
  Future<Response<List<VMNetworkBridgeItem>>> listVMNetworkBridges() async {
    bridgeLoads++;
    return _ok(const <VMNetworkBridgeItem>[], '/vms/networks/bridges');
  }

  @override
  Future<Response<List<VMNetworkInterfaceItem>>>
      listVMNetworkInterfaces() async {
    interfaceLoads++;
    return _ok(
      const <VMNetworkInterfaceItem>[],
      '/vms/networks/interfaces',
    );
  }

  @override
  Future<Response<void>> deleteVMNetwork(VMResourceDelete request) async {
    writes++;
    return _ok<void>(null, '/vms/networks/del');
  }

  @override
  Future<Response<List<VMStorageItem>>> listVMStorages() async {
    storageLoads++;
    return _ok(const <VMStorageItem>[], '/vms/storages/list');
  }

  @override
  Future<Response<void>> deleteVMStorage(VMResourceDelete request) async {
    writes++;
    return _ok<void>(null, '/vms/storages/del');
  }

  @override
  Future<Response<List<VMOrphanItem>>> scanVMOrphans() async {
    orphanScanLoads++;
    return _ok(const <VMOrphanItem>[], '/vms/orphans/scan');
  }

  @override
  Future<Response<List<VMOrphanItem>>> cleanVMOrphans(
    VMOrphanClean request,
  ) async {
    writes++;
    return _ok(const <VMOrphanItem>[], '/vms/orphans/clean');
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
  late _StubVMV2Api api;
  late VMRepository repository;
  var namespaceSequence = 0;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    sandbox = Directory('.dart_tool/vm_repository_cache_test');
    sandbox.createSync(recursive: true);
    originalPathProvider = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _SandboxPathProvider(sandbox.path);
    ApiConfigManager.useStorageNamespace('vm_cache_${namespaceSequence++}');
    now = DateTime(2026, 1, 1);
    cache = ReadQueryCache(clock: () => now, maxEntries: 16);
    api = _StubVMV2Api();
    repository = VMRepository(api: api, cache: cache);
  });

  tearDown(() {
    PathProviderPlatform.instance = originalPathProvider;
    ApiConfigManager.useStorageNamespace('');
    if (sandbox.existsSync()) {
      sandbox.deleteSync(recursive: true);
    }
  });

  test('命中缓存后不重复请求', () async {
    await repository.getVMEnvironment();
    await repository.getVMEnvironment();
    expect(api.environmentLoads, 1);

    await repository.searchVMs(const SearchWithPage());
    await repository.searchVMs(const SearchWithPage());
    expect(api.searchLoads, 1);

    await repository.getVMInfo(const VMInfoReq(name: 'demo'));
    await repository.getVMInfo(const VMInfoReq(name: 'demo'));
    expect(api.infoLoads, 1);

    await repository.getVMStats(const OperationWithName(name: 'demo'));
    await repository.getVMStats(const OperationWithName(name: 'demo'));
    expect(api.statsLoads, 1);

    await repository.getVMConsole(const OperationWithName(name: 'demo'));
    await repository.getVMConsole(const OperationWithName(name: 'demo'));
    expect(api.consoleLoads, 1);

    await repository.listVMTemplates();
    await repository.listVMTemplates();
    expect(api.templateLoads, 1);

    await repository.listVMSnapshots(const OperationWithName(name: 'demo'));
    await repository.listVMSnapshots(const OperationWithName(name: 'demo'));
    expect(api.snapshotLoads, 1);

    await repository.listVMIso();
    await repository.listVMIso();
    expect(api.isoLoads, 1);

    await repository.searchVMIso(const SearchWithPage());
    await repository.searchVMIso(const SearchWithPage());
    expect(api.isoSearchLoads, 1);

    await repository.listVMNetworks();
    await repository.listVMNetworks();
    expect(api.networkLoads, 1);

    await repository.listVMNetworkBridges();
    await repository.listVMNetworkBridges();
    expect(api.bridgeLoads, 1);

    await repository.listVMNetworkInterfaces();
    await repository.listVMNetworkInterfaces();
    expect(api.interfaceLoads, 1);

    await repository.listVMStorages();
    await repository.listVMStorages();
    expect(api.storageLoads, 1);
  });

  test('forceRefresh 绕过未过期的缓存', () async {
    await repository.getVMEnvironment();
    await repository.getVMEnvironment(forceRefresh: true);
    expect(api.environmentLoads, 2);

    const search = SearchWithPage();
    await repository.searchVMs(search);
    await repository.searchVMs(search, forceRefresh: true);
    expect(api.searchLoads, 2);

    await repository.listVMTemplates();
    await repository.listVMTemplates(forceRefresh: true);
    expect(api.templateLoads, 2);

    await repository.listVMSnapshots(const OperationWithName(name: 'demo'));
    await repository.listVMSnapshots(
      const OperationWithName(name: 'demo'),
      forceRefresh: true,
    );
    expect(api.snapshotLoads, 2);

    await repository.listVMStorages();
    await repository.listVMStorages(forceRefresh: true);
    expect(api.storageLoads, 2);
  });

  test('不同参数的查询使用不同缓存键', () async {
    await repository.searchVMs(const SearchWithPage());
    await repository.searchVMs(const SearchWithPage(info: 'demo'));
    await repository.searchVMs(const SearchWithPage(info: 'demo', page: 2));
    expect(api.searchLoads, 3);

    await repository.getVMInfo(const VMInfoReq(name: 'alpha'));
    await repository.getVMInfo(const VMInfoReq(name: 'beta'));
    await repository.getVMInfo(const VMInfoReq(name: 'alpha', checkDisks: true));
    expect(api.infoLoads, 3);

    await repository.listVMSnapshots(const OperationWithName(name: 'alpha'));
    await repository.listVMSnapshots(const OperationWithName(name: 'beta'));
    expect(api.snapshotLoads, 2);

    await repository.getVMStats(const OperationWithName(name: 'alpha'));
    await repository.getVMStats(const OperationWithName(name: 'beta'));
    expect(api.statsLoads, 2);

    await repository.searchVMIso(const SearchWithPage(info: 'debian'));
    await repository.searchVMIso(const SearchWithPage(info: 'ubuntu'));
    expect(api.isoSearchLoads, 2);
  });

  test('TTL 过期后重新请求', () async {
    await repository.searchVMs(const SearchWithPage());
    await repository.listVMTemplates();
    await repository.getVMEnvironment();
    expect(api.searchLoads, 1);
    expect(api.templateLoads, 1);
    expect(api.environmentLoads, 1);

    now = now.add(ReadQueryTtl.list);
    await repository.searchVMs(const SearchWithPage());
    await repository.listVMTemplates();
    await repository.getVMEnvironment();
    expect(api.searchLoads, 2);
    expect(api.templateLoads, 2);
    expect(api.environmentLoads, 1);

    now = now.add(ReadQueryTtl.metadata);
    await repository.getVMEnvironment();
    expect(api.environmentLoads, 2);
  });

  test('写操作成功后按前缀失效虚拟机缓存', () async {
    await repository.listVMTemplates();
    await repository.searchVMs(const SearchWithPage());
    await repository.listVMNetworks();
    await repository.getVMStats(const OperationWithName(name: 'demo'));
    await repository.listVMStorages();
    await repository.getVMEnvironment();
    expect(api.templateLoads, 1);
    expect(api.searchLoads, 1);
    expect(api.networkLoads, 1);
    expect(api.statsLoads, 1);
    expect(api.storageLoads, 1);
    expect(api.environmentLoads, 1);

    await repository.createVMTemplate(
      const VMTemplateCreate(name: 'demo', templateName: 'tpl'),
    );
    expect(api.writes, 1);
    await repository.listVMTemplates();
    await repository.searchVMs(const SearchWithPage());
    await repository.listVMNetworks();
    await repository.getVMStats(const OperationWithName(name: 'demo'));
    await repository.listVMStorages();
    await repository.getVMEnvironment();
    expect(api.templateLoads, 2);
    expect(api.searchLoads, 2);
    expect(api.networkLoads, 2);
    expect(api.statsLoads, 2);
    expect(api.storageLoads, 2);
    expect(api.environmentLoads, 2);

    await repository.deleteVM(const VMDelete(id: 3));
    expect(api.writes, 2);
    await repository.searchVMs(const SearchWithPage());
    expect(api.searchLoads, 3);

    await repository.enableVMEnvironment();
    expect(api.writes, 3);
    await repository.getVMEnvironment();
    expect(api.environmentLoads, 3);

    await repository.deleteVMIso(const VMIsoDelete(id: 9));
    expect(api.writes, 4);
    await repository.listVMTemplates();
    expect(api.templateLoads, 3);

    await repository.deleteVMNetwork(const VMResourceDelete(id: 4));
    expect(api.writes, 5);
    await repository.listVMNetworks();
    expect(api.networkLoads, 3);

    await repository.deleteVMStorage(const VMResourceDelete(id: 5));
    expect(api.writes, 6);
    await repository.listVMStorages();
    expect(api.storageLoads, 3);
  });

  test('健康检查与孤儿扫描不经过缓存', () async {
    await repository.healthCheckVM(const OperationWithName(name: 'demo'));
    await repository.healthCheckVM(const OperationWithName(name: 'demo'));
    expect(api.healthLoads, 2);

    await repository.scanVMOrphans();
    await repository.scanVMOrphans();
    expect(api.orphanScanLoads, 2);

    await repository.listVMTemplates();
    expect(api.templateLoads, 1);
    await repository.cleanVMOrphans(
      const VMOrphanClean(items: <VMOrphanItem>[]),
    );
    expect(api.writes, 1);
    await repository.listVMTemplates();
    expect(api.templateLoads, 2);
  });

  test('不同服务器的缓存键不共享', () async {
    await _saveAndSelectServer('server-a');
    await repository.listVMTemplates();
    await repository.listVMTemplates();
    expect(api.templateLoads, 1);

    await _saveAndSelectServer('server-b');
    await repository.listVMTemplates();
    expect(api.templateLoads, 2);

    await ApiConfigManager.setCurrentConfig('server-a');
    await repository.listVMTemplates();
    expect(api.templateLoads, 2);
  });
}
