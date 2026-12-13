import 'package:onepanel_client/api/v2/dashboard_v2.dart';
import 'package:onepanel_client/core/cache/read_query_cache.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/core/network/network_exceptions.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:onepanel_client/data/models/dashboard_models.dart';
import 'package:onepanel_client/data/models/monitor_models.dart';
import 'package:onepanel_client/data/models/server_metrics_snapshot.dart';

class DashboardRepository {
  DashboardRepository({DashboardV2Api? api, ReadQueryCache? cache})
      : _api = api,
        _server = null,
        _cache = cache ?? ReadQueryCache.instance;
  DashboardRepository.forServer(
    ApiConfig server, {
    DashboardV2Api? api,
    ReadQueryCache? cache,
  })  : _server = server,
        _api = api,
        _cache = cache ?? ReadQueryCache.instance;

  final ApiConfig? _server;
  final ReadQueryCache _cache;
  DashboardV2Api? _api;
  Future<DashboardV2Api>? _opening;

  Future<DashboardV2Api> _ensureApi() {
    final api = _api;
    if (api != null) return Future.value(api);
    return _opening ??= _openApi().whenComplete(() {
      _opening = null;
    });
  }

  Future<DashboardV2Api> _openApi() async {
    final server = _server;
    return _api = server == null
        ? await ApiClientManager.instance.getDashboardApi()
        : DashboardV2Api(
            await ApiClientManager.instance.getClientForServer(server));
  }

  /// 当前服务器标识与配置版本；连接或凭据变化会更换 revision。
  Future<String> _serverKey() async {
    final server = _server ?? await ApiConfigManager.getCurrentConfig();
    if (server == null) return 'unconfigured';
    return '${server.id}:${server.revision}';
  }

  String _key(String serverKey, String resource) =>
      '$serverKey|dashboard|$resource';

  Future<Map<String, dynamic>> getDashboardBase({
    bool forceRefresh = false,
  }) async {
    final serverKey = await _serverKey();
    return _cache.run<Map<String, dynamic>>(
      key: _key(serverKey, 'base'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async {
        final api = await _ensureApi();
        return (await api.getDashboardBase()).data ?? const <String, dynamic>{};
      },
    );
  }

  Future<List<ProcessInfo>> getTopCpuProcesses() async {
    final api = await _ensureApi();
    return (await api.getTopCPUProcesses()).data ?? const <ProcessInfo>[];
  }

  Future<List<ProcessInfo>> getTopMemoryProcesses() async {
    final api = await _ensureApi();
    return (await api.getTopMemoryProcesses()).data ?? const <ProcessInfo>[];
  }

  Future<List<Map<String, dynamic>>> getAppLaunchers({
    bool forceRefresh = false,
  }) async {
    final serverKey = await _serverKey();
    return _cache.run<List<Map<String, dynamic>>>(
      key: _key(serverKey, 'launchers'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async {
        final api = await _ensureApi();
        return (await api.getAppLauncher()).data ??
            const <Map<String, dynamic>>[];
      },
    );
  }

  Future<List<Map<String, dynamic>>> getAppLauncherOptions({
    bool forceRefresh = false,
  }) async {
    final serverKey = await _serverKey();
    return _cache.run<List<Map<String, dynamic>>>(
      key: _key(serverKey, 'launcherOptions'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async {
        final api = await _ensureApi();
        return (await api.getAppLauncherOption()).data ??
            const <Map<String, dynamic>>[];
      },
    );
  }

  Future<Map<String, dynamic>> getCurrentNode({
    bool forceRefresh = false,
  }) async {
    final serverKey = await _serverKey();
    return _cache.run<Map<String, dynamic>>(
      key: _key(serverKey, 'node'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async {
        final api = await _ensureApi();
        return (await api.getCurrentNode()).data ?? const <String, dynamic>{};
      },
    );
  }

  Future<void> updateAppLauncherShow({
    required String key,
    required bool show,
  }) async {
    final api = await _ensureApi();
    await api.updateAppLauncherShow(request: <String, dynamic>{
      'key': key,
      'show': show,
    });
    _cache.invalidatePrefix(_key(await _serverKey(), ''));
  }

  Future<List<Map<String, dynamic>>> getQuickOptions({
    bool forceRefresh = false,
  }) async {
    final serverKey = await _serverKey();
    return _cache.run<List<Map<String, dynamic>>>(
      key: _key(serverKey, 'quickOptions'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async {
        final api = await _ensureApi();
        return (await api.getQuickOption()).data ??
            const <Map<String, dynamic>>[];
      },
    );
  }

  Future<void> updateQuickChange(List<String> enabledKeys) async {
    final api = await _ensureApi();
    await api
        .updateQuickChange(request: <String, dynamic>{'keys': enabledKeys});
    _cache.invalidatePrefix(_key(await _serverKey(), ''));
  }

  Future<void> runSystemCommand(String operation) async {
    final api = await _ensureApi();
    await api.systemRestart(operation);
    _cache.invalidatePrefix(_key(await _serverKey(), ''));
  }

  Future<MonitorMetricsSnapshot> getCurrentSnapshot() async {
    return (await _ensureApi()).getCurrentSnapshot();
  }

  Future<ServerMetricsSnapshot> getCurrentServerMetrics() async {
    try {
      final snapshot = await getCurrentSnapshot();
      final rootDisk =
          snapshot.diskData.where((d) => d.path == '/').firstOrNull ??
          snapshot.diskData.firstOrNull;
      return ServerMetricsSnapshot(
        cpuPercent: snapshot.cpuPercent,
        memoryPercent: snapshot.memoryPercent,
        diskPercent: snapshot.diskPercent,
        load: snapshot.load1,
        loadPercent: snapshot.loadUsagePercent,
        cpuCores: snapshot.cpuTotal,
        memoryUsedBytes: snapshot.memoryUsed,
        memoryTotalBytes: snapshot.memoryTotal,
        diskUsedBytes: rootDisk?.used,
        diskTotalBytes: rootDisk?.total,
        diskMountPath: rootDisk?.path,
        uptimeSeconds: snapshot.uptime,
        netBytesSent: snapshot.netBytesSent,
        netBytesRecv: snapshot.netBytesRecv,
      );
    } on NetworkException {
      return const ServerMetricsSnapshot();
    } catch (e, stack) {
      appLogger.eWithPackage(
        'data.repositories.dashboard_repository',
        'Error getting current server metrics',
        error: e,
        stackTrace: stack,
      );
      return const ServerMetricsSnapshot();
    }
  }
}
