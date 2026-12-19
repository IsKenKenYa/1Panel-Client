import 'package:kenpanel_cache/read_query_cache.dart';
import 'package:onepanel_client/api/v2/toolbox_v2.dart';
import 'package:onepanel_client/core/cache/read_query_scope.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/data/models/paged_query.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/toolbox_models.dart';
import 'package:onepanel_client/data/repositories/page_result_fallbacks.dart';

const String _toolboxRepoPackage = 'data.repositories.toolbox_repository';

class ToolboxRepository {
  ToolboxRepository({
    this.serverId,
    ToolboxV2Api? apiClient,
    ReadQueryCache? cache,
  })  : _api = apiClient,
        _cache = cache ?? ReadQueryCache.instance;

  final String? serverId;
  final ToolboxV2Api? _api;
  final ReadQueryCache _cache;

  Future<String> _serverKey() async {
    final targetId = serverId;
    if (targetId == null) return readQueryServerKey();
    final config = await ApiConfigManager.getConfig(targetId);
    return readQueryServerKey(server: config);
  }

  String _key(String serverKey, String resource) =>
      readQueryKey(serverKey, 'toolbox', resource);

  Future<void> _invalidate() async {
    _cache.invalidatePrefix(_key(await _serverKey(), ''));
  }

  Future<ToolboxV2Api> _ensureApi() async {
    return _api ?? await ApiClientManager.instance.getToolboxApi(serverId: serverId);
  }

  Future<DeviceBaseInfo> getDeviceBaseInfo() async {
    final serverKey = await _serverKey();
    return _cache.run<DeviceBaseInfo>(
      key: _key(serverKey, 'deviceBase'),
      ttl: ReadQueryTtl.list,
      load: () async =>
          (await (await _ensureApi()).getDeviceBaseInfo()).data ??
          const DeviceBaseInfo(),
    );
  }

  /// 逐项获取设备配置。
  ///
  /// V2 契约：/toolbox/device/conf 必须按具体 name 请求（服务端仅支持
  /// DNS/Hosts，传 'all' 会报 not support such name），逐项请求并对单项
  /// 失败容错（失败项不进入结果，不阻塞其它项），按服务端 name 拼装返回。
  Future<Map<String, dynamic>> getDeviceConf() async {
    final serverKey = await _serverKey();
    return _cache.run<Map<String, dynamic>>(
      key: _key(serverKey, 'deviceConf'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await _ensureApi();
        final conf = <String, dynamic>{};
        for (final name in const <String>['DNS', 'Hosts']) {
          try {
            final content = (await api.getDeviceConf(name)).data;
            if (content != null && content.isNotEmpty) {
              conf[name] = content;
            }
          } catch (e, stack) {
            appLogger.wWithPackage(
              _toolboxRepoPackage,
              'load device conf failed: name=$name',
              error: e,
              stackTrace: stack,
            );
          }
        }
        return conf;
      },
    );
  }

  Future<void> updateDeviceConf(DeviceConfUpdate request) async {
    final api = await _ensureApi();
    await api.updateDeviceConf(request);
    await _invalidate();
  }

  Future<void> updateDevicePassword(DevicePasswdUpdate request) async {
    final api = await _ensureApi();
    await api.updateDevicePassword(request);
    await _invalidate();
  }

  Future<void> updateDeviceSwap(SwapHelper request) async {
    final api = await _ensureApi();
    await api.updateDeviceSwap(request);
    await _invalidate();
  }

  Future<void> checkDns(String key, String value) async {
    final api = await _ensureApi();
    await api.checkDNS(key, value);
  }

  Future<List<String>> getDeviceUsers() async {
    final serverKey = await _serverKey();
    return _cache.run<List<String>>(
      key: _key(serverKey, 'deviceUsers'),
      ttl: ReadQueryTtl.metadata,
      load: () async =>
          (await (await _ensureApi()).getDeviceUsers()).data ??
          const <String>[],
    );
  }

  Future<List<String>> getDeviceZoneOptions() async {
    final serverKey = await _serverKey();
    return _cache.run<List<String>>(
      key: _key(serverKey, 'deviceZones'),
      ttl: ReadQueryTtl.metadata,
      load: () async =>
          (await (await _ensureApi()).getDeviceZoneOptions()).data ??
          const <String>[],
    );
  }

  Future<ClamBaseInfo> getClamBaseInfo() async {
    final serverKey = await _serverKey();
    return _cache.run<ClamBaseInfo>(
      key: _key(serverKey, 'clamBase'),
      ttl: ReadQueryTtl.list,
      load: () async =>
          (await (await _ensureApi()).getClamBaseInfo()).data ??
          const ClamBaseInfo(),
    );
  }

  Future<void> createClamTask(ClamCreate request) async {
    final api = await _ensureApi();
    await api.createClam(request);
    await _invalidate();
  }

  Future<void> updateClamTask(ClamUpdate request) async {
    final api = await _ensureApi();
    await api.updateClam(request);
    await _invalidate();
  }

  Future<void> deleteClamTasks({
    required List<int> ids,
    bool removeInfected = false,
  }) async {
    if (ids.isEmpty) {
      return;
    }
    final api = await _ensureApi();
    await api.deleteClam(
      ClamDelete(ids: ids, removeInfected: removeInfected),
    );
    await _invalidate();
  }

  Future<void> handleClam(int id) async {
    final api = await _ensureApi();
    await api.handleClam(OperateByID(id: id));
    await _invalidate();
  }

  Future<void> operateClam(String operation) async {
    final api = await _ensureApi();
    await api.operateClam(operation);
    await _invalidate();
  }

  Future<List<ClamFileInfo>> searchClamFileLines({
    required String name,
    String tail = '200',
  }) async {
    final api = await _ensureApi();
    final response = await api.searchClamFiles(
      ClamFileReq(name: name, tail: tail),
    );
    return response.data?.items ?? const <ClamFileInfo>[];
  }

  Future<void> updateClamFile({
    required String name,
    required String file,
  }) async {
    final api = await _ensureApi();
    await api.updateClamFile(ClamFileUpdateReq(name: name, file: file));
    await _invalidate();
  }

  Future<void> cleanClamRecords(int id) async {
    final api = await _ensureApi();
    await api.cleanClamRecords(OperateByID(id: id));
    await _invalidate();
  }

  Future<List<ClamBaseInfo>> searchClamTasks({
    int page = 1,
    int pageSize = PagedQuery.searchPageSize,
  }) async {
    final serverKey = await _serverKey();
    return _cache.run<List<ClamBaseInfo>>(
      key: _key(serverKey, 'clamTasks|$page|$pageSize'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _ensureApi();
        final response = await api.searchClam(
          ClamSearch(page: page, pageSize: pageSize),
        );
        return response.data?.items ?? const <ClamBaseInfo>[];
      },
    );
  }

  Future<List<ClamLogInfo>> searchClamRecords({
    required int clamId,
    int page = 1,
    int pageSize = PagedQuery.searchPageSize,
  }) async {
    final api = await _ensureApi();
    final response = await api.searchClamRecords(
      ClamLogSearch(
        clamId: clamId,
        page: page,
        pageSize: pageSize,
      ),
    );
    return response.data?.items ?? const <ClamLogInfo>[];
  }

  Future<Fail2banBaseInfo> getFail2banBaseInfo() async {
    final serverKey = await _serverKey();
    return _cache.run<Fail2banBaseInfo>(
      key: _key(serverKey, 'fail2banBase'),
      ttl: ReadQueryTtl.list,
      load: () async =>
          (await (await _ensureApi()).getFail2banBaseInfo()).data ??
          const Fail2banBaseInfo(),
    );
  }

  Future<String> loadFail2banConf() async {
    final serverKey = await _serverKey();
    return _cache.run<String>(
      key: _key(serverKey, 'fail2banConf'),
      ttl: ReadQueryTtl.metadata,
      load: () async =>
          (await (await _ensureApi()).loadFail2banConf()).data ?? '',
    );
  }

  /// 搜索Fail2ban记录。
  ///
  /// V2 契约：/toolbox/fail2ban/search 请求仅需 status（必填，默认 banned），
  /// 响应为 IP 字符串数组；这里将其映射为 Fail2banRecord（ip + 查询状态）。
  Future<List<Fail2banRecord>> searchFail2banRecords({
    int page = 1,
    int pageSize = PagedQuery.searchPageSize,
    String? status,
  }) async {
    final resolvedStatus = status ?? 'banned';
    final serverKey = await _serverKey();
    return _cache.run<List<Fail2banRecord>>(
      key: _key(serverKey, 'fail2ban|$resolvedStatus|$page|$pageSize'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _ensureApi();
        final response = await api.searchFail2ban(
          Fail2banSearch(
            page: page,
            pageSize: pageSize,
            status: resolvedStatus,
          ),
        );
        final ips = response.data ?? const <String>[];
        return <Fail2banRecord>[
          for (final ip in ips) Fail2banRecord(ip: ip, status: resolvedStatus),
        ];
      },
    );
  }

  Future<void> updateFail2ban(Fail2banUpdate request) async {
    final api = await _ensureApi();
    await api.updateFail2ban(request);
    await _invalidate();
  }

  Future<void> operateFail2ban(String operation) async {
    final api = await _ensureApi();
    await api.operateFail2ban(operation);
    await _invalidate();
  }

  Future<void> operateFail2banSshd({
    required String operate,
    List<String> ips = const <String>[],
  }) async {
    final api = await _ensureApi();
    await api.operateFail2banSshd(
      Fail2banSet(operate: operate, ips: ips),
    );
    await _invalidate();
  }

  Future<FtpBaseInfo> getFtpBaseInfo() async {
    final serverKey = await _serverKey();
    return _cache.run<FtpBaseInfo>(
      key: _key(serverKey, 'ftpBase'),
      ttl: ReadQueryTtl.list,
      load: () async =>
          (await (await _ensureApi()).getFtpBaseInfo()).data ??
          const FtpBaseInfo(),
    );
  }

  Future<List<FtpInfo>> searchFtpUsers({
    int page = 1,
    int pageSize = PagedQuery.searchPageSize,
    String? keyword,
  }) async {
    final serverKey = await _serverKey();
    return _cache.run<List<FtpInfo>>(
      key: _key(serverKey, 'ftpUsers|$page|$pageSize|${keyword ?? ''}'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _ensureApi();
        final response = await api.searchFtp(
          FtpSearch(
            info: keyword,
            page: page,
            pageSize: pageSize,
          ),
        );
        return response.data?.items ?? const <FtpInfo>[];
      },
    );
  }

  Future<void> syncFtp() async {
    final api = await _ensureApi();
    await api.syncFtp();
    await _invalidate();
  }

  Future<void> createFtpUser(FtpCreate request) async {
    final api = await _ensureApi();
    await api.createFtp(request);
    await _invalidate();
  }

  Future<void> updateFtpUser(FtpUpdate request) async {
    final api = await _ensureApi();
    await api.updateFtp(request);
    await _invalidate();
  }

  Future<void> deleteFtpUsers(List<int> ids) async {
    if (ids.isEmpty) {
      return;
    }
    final api = await _ensureApi();
    await api.deleteFtp(FtpDelete(ids: ids));
    await _invalidate();
  }

  Future<void> operateFtp(String operation) async {
    final api = await _ensureApi();
    await api.operateFtp(operation);
    await _invalidate();
  }

  Future<PageResult<Map<String, dynamic>>> searchFtpLogs(
    FtpLogSearch request,
  ) async {
    final api = await _ensureApi();
    final response = await api.searchFtpLogs(request);
    return response.data ?? emptyPageResult<Map<String, dynamic>>();
  }

  Future<void> updateClamStatus(ClamUpdateStatus request) async {
    final api = await _ensureApi();
    await api.updateClamStatus(request);
    await _invalidate();
  }

  Future<void> updateDeviceByConf(String conf) async {
    final api = await _ensureApi();
    await api.updateDeviceByConf(conf);
    await _invalidate();
  }

  Future<void> updateDeviceHostname(String hostname) async {
    final api = await _ensureApi();
    await api.updateDeviceHostname(hostname);
    await _invalidate();
  }

  Future<void> updateFail2banByConf(String conf) async {
    final api = await _ensureApi();
    await api.updateFail2banByConf(conf);
    await _invalidate();
  }

  Future<void> cleanSystem(List<Clean> items) async {
    final api = await _ensureApi();
    await api.cleanSystem(items);
    await _invalidate();
  }

  Future<CleanData> scanSystem() async {
    final api = await _ensureApi();
    return (await api.scanSystem()).data ?? const CleanData();
  }
}
