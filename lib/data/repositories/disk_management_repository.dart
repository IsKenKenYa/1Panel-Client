import 'package:kenpanel_cache/read_query_cache.dart';
import 'package:onepanel_client/api/v2/disk_management_v2.dart';
import 'package:onepanel_client/core/cache/read_query_scope.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/data/models/disk_management_models.dart';

class DiskManagementRepository {
  DiskManagementRepository({
    this.serverId,
    ApiClientManager? clientManager,
    DiskManagementV2Api? api,
    ReadQueryCache? cache,
  })  : _clientManager = clientManager ?? ApiClientManager.instance,
        _api = api,
        _cache = cache ?? ReadQueryCache.instance;

  final ApiClientManager _clientManager;
  final String? serverId;
  final DiskManagementV2Api? _api;
  final ReadQueryCache _cache;

  Future<String> _serverKey() async {
    final targetId = serverId;
    if (targetId == null) return readQueryServerKey();
    final config = await ApiConfigManager.getConfig(targetId);
    return readQueryServerKey(server: config);
  }

  String _key(String serverKey, String resource) =>
      readQueryKey(serverKey, 'disk_management', resource);

  Future<void> _invalidate() async {
    _cache.invalidatePrefix(_key(await _serverKey(), ''));
  }

  Future<DiskManagementV2Api> _ensureApi() async {
    return _api ?? await _clientManager.getDiskManagementApi(serverId: serverId);
  }

  Future<CompleteDiskInfo> getCompleteDiskInfo() async {
    final serverKey = await _serverKey();
    return _cache.run<CompleteDiskInfo>(
      key: _key(serverKey, 'complete'),
      ttl: ReadQueryTtl.list,
      load: () async =>
          (await (await _ensureApi()).getCompleteDiskInfo()).data ??
          const CompleteDiskInfo(),
    );
  }

  Future<void> mountDisk(DiskMountRequest request) async {
    final api = await _ensureApi();
    await api.mountDisk(request);
    await _invalidate();
  }

  Future<void> partitionDisk(DiskPartitionRequest request) async {
    final api = await _ensureApi();
    await api.partitionDisk(request);
    await _invalidate();
  }

  Future<void> unmountDisk(DiskUnmountRequest request) async {
    final api = await _ensureApi();
    await api.unmountDisk(request);
    await _invalidate();
  }
}
