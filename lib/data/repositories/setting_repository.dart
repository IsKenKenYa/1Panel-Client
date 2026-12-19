import 'package:kenpanel_cache/read_query_cache.dart';
import 'package:onepanel_client/api/v2/setting_v2.dart';
import 'package:onepanel_client/core/cache/read_query_scope.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';

class SettingRepository {
  SettingRepository({
    ApiClientManager? clientManager,
    SettingV2Api? api,
    ReadQueryCache? cache,
  })  : _clientManager = clientManager ?? ApiClientManager.instance,
        _api = api,
        _server = null,
        _cache = cache ?? ReadQueryCache.instance;

  SettingRepository.forServer(ApiConfig server, {ReadQueryCache? cache})
      : _server = server,
        _clientManager = ApiClientManager.instance,
        _cache = cache ?? ReadQueryCache.instance;

  final ApiClientManager _clientManager;
  final ApiConfig? _server;
  final ReadQueryCache _cache;
  SettingV2Api? _api;

  Future<SettingV2Api> ensureApi() async {
    final server = _server;
    _api ??= server == null
        ? await _clientManager.getSettingApi()
        : SettingV2Api(await _clientManager.getClientForServer(server));
    return _api!;
  }

  void resetForServerChange() {
    _api = null;
  }

  /// 读取网站目录（应用商店创建网站时的默认路径也来自这里）。
  Future<String?> getWebsiteDir() async {
    final serverKey = await readQueryServerKey(server: _server);
    return _cache.run<String?>(
      key: readQueryKey(serverKey, 'setting', 'websiteDir'),
      ttl: ReadQueryTtl.metadata,
      load: () async => (await (await ensureApi()).getWebsiteDir()).data,
    );
  }
}
