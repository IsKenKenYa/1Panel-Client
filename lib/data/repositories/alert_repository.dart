import 'package:onepanel_client/api/v2/alert_v2.dart';
import 'package:onepanel_client/core/cache/read_query_cache.dart';
import 'package:onepanel_client/core/cache/read_query_scope.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/core/network/network_exceptions.dart';
import 'package:onepanel_client/data/models/alert_models.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/repositories/page_result_fallbacks.dart';

/// 告警中心数据访问。
///
/// 覆盖任务规则、告警日志、通知渠道三块。渠道状态切换在社区版 swagger
/// 中没有独立端点，经 `/alert/config/update` 的 status 字段实现；
/// 短信渠道不在客户端提供，请求侧固定排除。
///
/// 只读列表与选项走 [ReadQueryCache]，写操作成功后按服务器前缀失效。
class AlertRepository {
  AlertRepository({
    ApiClientManager? clientManager,
    AlertV2Api? api,
    ReadQueryCache? cache,
  })  : _clientManager = clientManager ?? ApiClientManager.instance,
        _api = api,
        _cache = cache ?? ReadQueryCache.instance;

  final ApiClientManager _clientManager;
  final ReadQueryCache _cache;
  AlertV2Api? _api;

  /// 客户端不提供的渠道类型；`common` 为服务端聚合类型，列表侧过滤。
  static const List<String> hiddenConfigTypes = <String>['sms', 'common'];

  /// 取告警客户端。未配置服务器时 [ApiClientManager] 抛出
  /// [NoServerConfiguredException]，调用方按类型处理即可。
  Future<AlertV2Api> _ensureApi() async {
    return _api ??= await _clientManager.getAlertApi();
  }

  void resetForServerChange() {
    _api = null;
  }

  String _key(String serverKey, String resource) =>
      readQueryKey(serverKey, 'alert', resource);

  Future<void> _invalidate() async {
    _cache.invalidatePrefix(_key(await readQueryServerKey(), ''));
  }

  // ==================== 告警任务 ====================

  Future<PageResult<AlertInfo>> searchAlerts({
    int page = 1,
    int pageSize = 20,
    String? type,
    String? status,
    String? method,
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<PageResult<AlertInfo>>(
      key: _key(
        serverKey,
        'search|${type ?? ''}|${status ?? ''}|${method ?? ''}|$page|$pageSize',
      ),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async {
        final response = await (await _ensureApi()).searchAlerts(
          AlertSearch(
            page: page,
            pageSize: pageSize,
            type: type,
            status: status,
            method: method,
            orderBy: 'created_at',
            order: 'descending',
          ),
        );
        return response.data ?? emptyPageResult<AlertInfo>();
      },
    );
  }

  Future<void> createAlert(AlertCreate request) async {
    await (await _ensureApi()).createAlert(request);
    await _invalidate();
  }

  Future<void> updateAlert(AlertUpdate request) async {
    await (await _ensureApi()).updateAlert(request);
    await _invalidate();
  }

  Future<void> deleteAlert(int id) async {
    await (await _ensureApi()).deleteAlert(OperateByID(id: id));
    await _invalidate();
  }

  Future<void> updateAlertStatus(int id, String status) async {
    await (await _ensureApi())
        .updateAlertStatus(AlertUpdateStatus(id: id, status: status));
    await _invalidate();
  }

  // ==================== 目标选项 ====================

  Future<List<AlertDisk>> listDisks({bool forceRefresh = false}) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<AlertDisk>>(
      key: _key(serverKey, 'disks'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async {
        final response = await (await _ensureApi()).listAlertDisks();
        return response.data ?? const <AlertDisk>[];
      },
    );
  }

  Future<List<AlertClam>> listClams({bool forceRefresh = false}) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<AlertClam>>(
      key: _key(serverKey, 'clams'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async {
        final response = await (await _ensureApi()).listAlertClams();
        return response.data ?? const <AlertClam>[];
      },
    );
  }

  Future<List<AlertCronJob>> listCronJobs({
    String? type,
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<AlertCronJob>>(
      key: _key(serverKey, 'cronJobs|${type ?? ''}'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async {
        final response = await (await _ensureApi())
            .listAlertCronJobs(AlertCronJobReq(type: type));
        return response.data ?? const <AlertCronJob>[];
      },
    );
  }

  // ==================== 告警日志 ====================

  Future<PageResult<AlertLog>> searchLogs({
    int page = 1,
    int pageSize = 20,
    String? status,
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<PageResult<AlertLog>>(
      key: _key(serverKey, 'logs|${status ?? ''}|$page|$pageSize'),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async {
        final response = await (await _ensureApi()).searchAlertLogs(
          AlertLogSearch(page: page, pageSize: pageSize, status: status),
        );
        return response.data ?? emptyPageResult<AlertLog>();
      },
    );
  }

  Future<void> cleanLogs() async {
    await (await _ensureApi()).cleanAlertLogs();
    await _invalidate();
  }

  // ==================== 通知渠道 ====================

  Future<List<AlertConfigInfo>> listConfigs({bool forceRefresh = false}) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<AlertConfigInfo>>(
      key: _key(serverKey, 'configs'),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async {
        final response = await (await _ensureApi()).listAlertConfigs(
          const AlertConfigFilterReq(excludeTypes: hiddenConfigTypes),
        );
        final items = response.data ?? const <AlertConfigInfo>[];
        return items
            .where((item) => !hiddenConfigTypes.contains(item.type))
            .toList(growable: false);
      },
    );
  }

  /// 分页读取通知渠道。
  Future<PageResult<AlertConfigInfo>> searchConfigs({
    int page = 1,
    int pageSize = 20,
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<PageResult<AlertConfigInfo>>(
      key: _key(serverKey, 'configSearch|$page|$pageSize'),
      ttl: ReadQueryTtl.list,
      forceRefresh: forceRefresh,
      load: () async {
        final response = await (await _ensureApi()).searchAlertConfigs(
          AlertConfigPageReq(page: page, pageSize: pageSize),
        );
        return response.data ??
            const PageResult<AlertConfigInfo>(
              items: <AlertConfigInfo>[],
              total: 0,
              page: 1,
              pageSize: 20,
              totalPages: 0,
            );
      },
    );
  }

  Future<void> deleteConfig(int id) async {
    await (await _ensureApi()).deleteAlertConfig(OperateByID(id: id));
    await _invalidate();
  }

  Future<void> saveConfig(AlertConfigUpdate request) async {
    await (await _ensureApi()).updateAlertConfig(request);
    await _invalidate();
  }

  Future<void> updateConfigStatus(int id, String status) async {
    await (await _ensureApi())
        .updateAlertConfig(AlertConfigUpdate(id: id, status: status));
    await _invalidate();
  }

  Future<AlertConfigTestResult> testConfig(AlertConfigTest request) async {
    final response = await (await _ensureApi()).testAlertConfig(request);
    final data = response.data;
    if (data == null) {
      throw StateError('服务端未返回告警配置测试结果');
    }
    await _invalidate();
    return data;
  }
}
