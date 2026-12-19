import 'package:kenpanel_cache/read_query_cache.dart';
import 'package:onepanel_client/api/v2/website_v2.dart';
import 'package:onepanel_client/core/cache/read_query_scope.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/data/models/website_models.dart';

class WebsiteDomainRepository {
  WebsiteDomainRepository({
    WebsiteV2Api? api,
    ReadQueryCache? cache,
  })  : _api = api,
        _cache = cache ?? ReadQueryCache.instance;

  final ReadQueryCache _cache;
  WebsiteV2Api? _api;

  String _key(String serverKey, String resource) =>
      readQueryKey(serverKey, 'website_domain', resource);

  Future<void> _invalidate() async {
    final serverKey = await readQueryServerKey();
    _cache.invalidatePrefix(_key(serverKey, ''));
    _cache.invalidatePrefix(readQueryKey(serverKey, 'website_config', ''));
  }

  Future<WebsiteV2Api> _ensureApi() async {
    _api ??= await ApiClientManager.instance.getWebsiteApi();
    return _api!;
  }

  Future<List<WebsiteDomain>> getDomains(int websiteId) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<WebsiteDomain>>(
      key: _key(serverKey, 'list|$websiteId'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _ensureApi();
        return api.getWebsiteDomains(websiteId);
      },
    );
  }

  Future<void> addDomains({
    required int websiteId,
    required List<Map<String, dynamic>> domains,
  }) async {
    final api = await _ensureApi();
    await api.addWebsiteDomains(websiteId: websiteId, domains: domains);
    await _invalidate();
  }

  Future<void> updateDomain({
    required int id,
    String? domain,
    int? port,
    bool? ssl,
  }) async {
    final api = await _ensureApi();
    await api.updateWebsiteDomainSsl(
      id: id,
      domain: domain,
      port: port,
      ssl: ssl,
    );
    await _invalidate();
  }

  Future<void> deleteDomain(int id) async {
    final api = await _ensureApi();
    await api.deleteWebsiteDomain(id: id);
    await _invalidate();
  }
}
