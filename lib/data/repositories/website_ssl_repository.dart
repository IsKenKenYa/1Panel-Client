import 'dart:typed_data';

import 'package:dio/dio.dart' show FormData, MultipartFile;
import 'package:onepanel_client/api/v2/ssl_v2.dart';
import 'package:onepanel_client/data/models/paged_query.dart';
import 'package:onepanel_client/api/v2/website_v2.dart';
import 'package:onepanel_client/core/cache/read_query_cache.dart';
import 'package:onepanel_client/core/cache/read_query_scope.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/data/models/ssl_models.dart';

class WebsiteSslRepository {
  WebsiteSslRepository({
    SSLV2Api? sslApi,
    WebsiteV2Api? websiteApi,
    ReadQueryCache? cache,
  })  : _sslApi = sslApi,
        _websiteApi = websiteApi,
        _cache = cache ?? ReadQueryCache.instance;

  SSLV2Api? _sslApi;
  WebsiteV2Api? _websiteApi;
  final ReadQueryCache _cache;

  // API has no "get all" endpoint; 50 is a safe upper bound for these low-cardinality lists.
  static const int _defaultPage = 1;
  static const int _defaultPageSize = 50;

  Future<SSLV2Api> _ensureSslApi() async {
    _sslApi ??= await ApiClientManager.instance.getSslApi();
    return _sslApi!;
  }

  Future<WebsiteV2Api> _ensureWebsiteApi() async {
    _websiteApi ??= await ApiClientManager.instance.getWebsiteApi();
    return _websiteApi!;
  }

  String _key(String serverKey, String resource) =>
      readQueryKey(serverKey, 'websiteSsl', resource);

  Future<void> _invalidate() async {
    _cache.invalidatePrefix(_key(await readQueryServerKey(), ''));
  }

  Future<List<WebsiteSSL>> searchCertificates({
    int page = 1,
    int pageSize = PagedQuery.searchPageSize,
    String order = 'descending',
    String orderBy = 'expire_date',
    String? domain,
    String? acmeAccountId,
  }) async {
    final api = await _ensureSslApi();
    final response = await api.searchWebsiteSSL(
      WebsiteSSLSearch(
        page: page,
        pageSize: pageSize,
        order: order,
        orderBy: orderBy,
        domain: domain,
        acmeAccountId: acmeAccountId,
      ),
    );
    return response.data?.items ?? const <WebsiteSSL>[];
  }

  Future<List<WebsiteSSL>> listCertificates({
    String order = 'descending',
    String orderBy = 'expire_date',
    String? domain,
    String? acmeAccountId,
  }) async {
    final api = await _ensureSslApi();
    final response = await api.listWebsiteSSL(
      WebsiteSSLSearch(
        page: 1,
        pageSize: 1000,
        order: order,
        orderBy: orderBy,
        domain: domain,
        acmeAccountId: acmeAccountId,
      ),
    );
    return response.data ?? const <WebsiteSSL>[];
  }

  Future<WebsiteSSL?> getCertificateDetail(int id) async {
    final api = await _ensureSslApi();
    final response = await api.getWebsiteSSLById(id);
    return response.data;
  }

  Future<WebsiteSSL?> getBoundCertificate(int websiteId) async {
    final api = await _ensureSslApi();
    try {
      final response = await api.getWebsiteSSLByWebsiteId(websiteId);
      return response.data;
    } catch (_) {
      return null;
    }
  }

  Future<WebsiteHttpsConfig> getHttpsConfig(int websiteId) async {
    final api = await _ensureWebsiteApi();
    return api.getWebsiteHttps(websiteId);
  }

  Future<WebsiteHttpsConfig> updateHttpsConfig({
    required int websiteId,
    required WebsiteHttpsUpdateRequest request,
  }) async {
    final api = await _ensureWebsiteApi();
    return api.updateWebsiteHttps(websiteId: websiteId, request: request);
  }

  Future<void> createCertificate(WebsiteSSLCreate request) async {
    final api = await _ensureSslApi();
    await api.createWebsiteSSL(request);
  }

  Future<void> applyCertificate(WebsiteSSLApply request) async {
    final api = await _ensureSslApi();
    await api.applySSL(request);
  }

  Future<List<Map<String, dynamic>>> resolveCertificate(
    WebsiteSSLResolve request,
  ) async {
    final api = await _ensureSslApi();
    final response = await api.resolveWebsiteSSL(request);
    return response.data!;
  }

  Future<void> updateCertificate(WebsiteSSLUpdate request) async {
    final api = await _ensureSslApi();
    await api.updateWebsiteSSL(request);
  }

  Future<void> uploadCertificate(WebsiteSSLUpload request) async {
    final api = await _ensureSslApi();
    await api.uploadSSL(request);
  }

  Future<void> uploadCertificateFiles({
    required Uint8List certificateBytes,
    required String certificateFileName,
    required Uint8List privateKeyBytes,
    required String privateKeyFileName,
    String? description,
  }) async {
    final api = await _ensureSslApi();
    final formData = FormData.fromMap(<String, dynamic>{
      'type': 'upload',
      if (description != null && description.isNotEmpty)
        'description': description,
      'certificateFile': MultipartFile.fromBytes(
        certificateBytes,
        filename: certificateFileName,
      ),
      'privateKeyFile': MultipartFile.fromBytes(
        privateKeyBytes,
        filename: privateKeyFileName,
      ),
    });
    await api.uploadSSLFile(formData);
  }

  Future<void> deleteCertificate(int id) async {
    final api = await _ensureSslApi();
    await api.deleteWebsiteSSL([id]);
  }

  Future<String?> downloadCertificate(int id) async {
    final api = await _ensureSslApi();
    final response = await api.downloadSSLFile(id);
    return response.data;
  }

  Future<List<int>> downloadCertificateBytes(int id) async {
    final api = await _ensureSslApi();
    return api.downloadSSLBytes(id);
  }

  Future<List<Map<String, dynamic>>> loadDnsAccounts({
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<Map<String, dynamic>>>(
      key: _key(serverKey, 'dnsAccounts'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async {
        final api = await _ensureWebsiteApi();
        return api.searchDnsAccounts({
          'page': _defaultPage,
          'pageSize': _defaultPageSize,
        });
      },
    );
  }

  Future<void> createDnsAccount({
    required String name,
    required String type,
    required Map<String, dynamic> authorization,
  }) async {
    final api = await _ensureWebsiteApi();
    await api.createDnsAccount({
      'name': name,
      'type': type,
      'authorization': authorization,
    });
    await _invalidate();
  }

  Future<void> updateDnsAccount({
    required int id,
    required String name,
    required String type,
    required Map<String, dynamic> authorization,
  }) async {
    final api = await _ensureWebsiteApi();
    await api.updateDnsAccount({
      'id': id,
      'name': name,
      'type': type,
      'authorization': authorization,
    });
    await _invalidate();
  }

  Future<void> deleteDnsAccount(int id) async {
    final api = await _ensureWebsiteApi();
    await api.deleteDnsAccount(id);
    await _invalidate();
  }

  Future<List<Map<String, dynamic>>> loadAcmeAccounts({
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<Map<String, dynamic>>>(
      key: _key(serverKey, 'acmeAccounts'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async {
        final api = await _ensureWebsiteApi();
        return api.searchAcmeAccounts({
          'page': _defaultPage,
          'pageSize': _defaultPageSize,
        });
      },
    );
  }

  Future<void> createAcmeAccount({
    required String email,
    String type = 'letsencrypt',
    String keyType = '2048',
    bool useProxy = false,
    String? eabKid,
    String? eabHmacKey,
    String? caDirUrl,
    bool useEab = false,
  }) async {
    final api = await _ensureWebsiteApi();
    await api.createAcmeAccount({
      'email': email,
      'type': type,
      'keyType': keyType,
      'useProxy': useProxy,
      if (eabKid != null && eabKid.isNotEmpty) 'eabKid': eabKid,
      if (eabHmacKey != null && eabHmacKey.isNotEmpty) 'eabHmacKey': eabHmacKey,
      // API expects 'caDirURL' (capital URL), not 'caDirUrl'.
      if (caDirUrl != null && caDirUrl.isNotEmpty) 'caDirURL': caDirUrl,
      // API expects 'useEAB' (all-caps EAB), not 'useEab'.
      'useEAB': useEab,
    });
    await _invalidate();
  }

  Future<void> updateAcmeAccount({
    required int id,
    required bool useProxy,
  }) async {
    final api = await _ensureWebsiteApi();
    await api.updateAcmeAccount({
      'id': id,
      'useProxy': useProxy,
    });
    await _invalidate();
  }

  Future<void> deleteAcmeAccount(int id) async {
    final api = await _ensureWebsiteApi();
    await api.deleteAcmeAccount(id);
    await _invalidate();
  }

  Future<List<Map<String, dynamic>>> loadCertificateAuthorities({
    bool forceRefresh = false,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<Map<String, dynamic>>>(
      key: _key(serverKey, 'certificateAuthorities'),
      ttl: ReadQueryTtl.metadata,
      forceRefresh: forceRefresh,
      load: () async {
        final api = await _ensureWebsiteApi();
        return api.searchCertificateAuthorities({
          'page': _defaultPage,
          'pageSize': _defaultPageSize,
        });
      },
    );
  }

  Future<void> createCertificateAuthority({
    required String name,
    required String commonName,
    required String country,
    required String organization,
    required String keyType,
    String? organizationUint,
    String? province,
    String? city,
  }) async {
    final api = await _ensureWebsiteApi();
    await api.createCertificateAuthority({
      'name': name,
      'commonName': commonName,
      'country': country,
      'organization': organization,
      'keyType': keyType,
      if (organizationUint != null && organizationUint.isNotEmpty)
        'organizationUint': organizationUint,
      if (province != null && province.isNotEmpty) 'province': province,
      if (city != null && city.isNotEmpty) 'city': city,
    });
    await _invalidate();
  }

  Future<Map<String, dynamic>> getCertificateAuthority(int id) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<Map<String, dynamic>>(
      key: _key(serverKey, 'certificateAuthority|$id'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await _ensureWebsiteApi();
        return api.getCertificateAuthority(id);
      },
    );
  }

  Future<void> deleteCertificateAuthority(int id) async {
    final api = await _ensureWebsiteApi();
    await api.deleteCertificateAuthority(id);
    await _invalidate();
  }

  Future<void> obtainCertificateByAuthority({
    required int id,
    required String domains,
    String keyType = '2048',
    int time = 1,
    String unit = 'year',
  }) async {
    final api = await _ensureWebsiteApi();
    await api.obtainCertificateByAuthority({
      'id': id,
      'domains': domains,
      'keyType': keyType,
      'time': time,
      'unit': unit,
    });
    await _invalidate();
  }

  Future<void> renewCertificateByAuthority(int sslId) async {
    final api = await _ensureWebsiteApi();
    await api.renewCertificateByAuthority(sslId);
    await _invalidate();
  }

  Future<String> downloadCertificateAuthorityFile(int id) async {
    final api = await _ensureWebsiteApi();
    return api.downloadCertificateAuthorityFile(id);
  }

  Future<List<int>> downloadCertificateAuthorityBytes(int id) async {
    final api = await _ensureWebsiteApi();
    return api.downloadCertificateAuthorityBytes(id);
  }
}
