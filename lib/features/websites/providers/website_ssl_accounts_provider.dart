import 'package:flutter/foundation.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import 'package:onepanel_client/core/presentation/safe_change_notifier.dart';
import 'package:onepanel_client/data/repositories/website_ssl_repository.dart';

class WebsiteSslAccountsProvider extends ChangeNotifier
    with SafeChangeNotifier {
  WebsiteSslAccountsProvider({WebsiteSslRepository? repository})
      : _repository = repository;

  WebsiteSslRepository? _repository;

  bool isLoading = false;
  bool get isOperating => _operationKeys.isNotEmpty;

  String? error;
  String? operationError;

  final Set<String> _operationKeys = <String>{};

  List<Map<String, dynamic>> dnsAccounts = const <Map<String, dynamic>>[];
  List<Map<String, dynamic>> acmeAccounts = const <Map<String, dynamic>>[];
  List<Map<String, dynamic>> certificateAuthorities =
      const <Map<String, dynamic>>[];

  Future<void> _ensureRepository() async {
    _repository ??= WebsiteSslRepository();
  }

  Future<void> load({bool forceRefresh = false}) async {
    isLoading = true;
    error = null;
    operationError = null;
    notifyListeners();
    try {
      await _ensureRepository();
      final results = await Future.wait([
        _repository!.loadDnsAccounts(forceRefresh: forceRefresh),
        _repository!.loadAcmeAccounts(forceRefresh: forceRefresh),
        _repository!.loadCertificateAuthorities(forceRefresh: forceRefresh),
      ]);
      dnsAccounts = results[0];
      acmeAccounts = results[1];
      certificateAuthorities = results[2];
    } catch (e) {
      error = ErrorMessageUtils.userFacingMessage(e);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createDnsAccount({
    required String name,
    required String type,
    required Map<String, dynamic> authorization,
  }) {
    return _runMutation(
      key: 'dns:create',
      action: () => _repository!.createDnsAccount(
        name: name,
        type: type,
        authorization: authorization,
      ),
    );
  }

  Future<bool> updateDnsAccount({
    required int id,
    required String name,
    required String type,
    required Map<String, dynamic> authorization,
  }) {
    return _runMutation(
      key: 'dns:update:$id',
      action: () => _repository!.updateDnsAccount(
        id: id,
        name: name,
        type: type,
        authorization: authorization,
      ),
    );
  }

  Future<bool> deleteDnsAccount(int id) {
    return _runMutation(
      key: 'dns:delete:$id',
      action: () => _repository!.deleteDnsAccount(id),
    );
  }

  Future<bool> createAcmeAccount({
    required String email,
    String type = 'letsencrypt',
    String keyType = '2048',
    bool useProxy = false,
    String? eabKid,
    String? eabHmacKey,
    String? caDirUrl,
    bool useEab = false,
  }) {
    return _runMutation(
      key: 'acme:create',
      action: () => _repository!.createAcmeAccount(
        email: email,
        type: type,
        keyType: keyType,
        useProxy: useProxy,
        eabKid: eabKid,
        eabHmacKey: eabHmacKey,
        caDirUrl: caDirUrl,
        useEab: useEab,
      ),
    );
  }

  Future<bool> updateAcmeAccount({
    required int id,
    required bool useProxy,
  }) {
    return _runMutation(
      key: 'acme:update:$id',
      action: () => _repository!.updateAcmeAccount(
        id: id,
        useProxy: useProxy,
      ),
    );
  }

  Future<bool> deleteAcmeAccount(int id) {
    return _runMutation(
      key: 'acme:delete:$id',
      action: () => _repository!.deleteAcmeAccount(id),
    );
  }

  Future<bool> createCertificateAuthority({
    required String name,
    required String commonName,
    required String country,
    required String organization,
    required String keyType,
    String? organizationUint,
    String? province,
    String? city,
  }) {
    return _runMutation(
      key: 'ca:create',
      action: () => _repository!.createCertificateAuthority(
        name: name,
        commonName: commonName,
        country: country,
        organization: organization,
        keyType: keyType,
        organizationUint: organizationUint,
        province: province,
        city: city,
      ),
    );
  }

  Future<bool> deleteCertificateAuthority(int id) {
    return _runMutation(
      key: 'ca:delete:$id',
      action: () => _repository!.deleteCertificateAuthority(id),
    );
  }

  Future<bool> obtainCertificateByAuthority({
    required int id,
    required String domains,
    String keyType = '2048',
    int time = 1,
    String unit = 'year',
  }) {
    return _runMutation(
      key: 'ca:obtain:$id',
      action: () => _repository!.obtainCertificateByAuthority(
        id: id,
        domains: domains,
        keyType: keyType,
        time: time,
        unit: unit,
      ),
      // Certificate issuance is async on the server; reloading now would show stale state.
      reload: false,
    );
  }

  Future<bool> renewCertificateByAuthority(int sslId) {
    return _runMutation(
      key: 'ca:renew:$sslId',
      action: () => _repository!.renewCertificateByAuthority(sslId),
      // Certificate renewal is async on the server; reloading now would show stale state.
      reload: false,
    );
  }

  Future<String?> downloadCertificateAuthorityFile(int id) async {
    final key = 'ca:download:$id';
    await _ensureRepository();
    operationError = null;
    _operationKeys.add(key);
    notifyListeners();
    try {
      return await _repository!.downloadCertificateAuthorityFile(id);
    } catch (e) {
      operationError = ErrorMessageUtils.userFacingMessage(e);
      return null;
    } finally {
      _operationKeys.remove(key);
      notifyListeners();
    }
  }

  // API responses may return id as int, num, or String depending on serialization path.
  int? resolveAccountId(Map<String, dynamic> item) {
    final raw = item['id'];
    if (raw is int) {
      return raw;
    }
    if (raw is num) {
      return raw.toInt();
    }
    if (raw is String) {
      return int.tryParse(raw);
    }
    return null;
  }

  // 1Panel API returns inconsistent key casing across endpoints (sslID vs sslId vs SSLId);
  // probe all known variants to find the SSL ID regardless of which endpoint produced the map.
  int? resolveCertificateSslId(Map<String, dynamic> item) {
    final keys = <String>[
      'sslID',
      'SSLID',
      'sslId',
      'SSLId',
      'websiteSSLId',
      'websiteSSLID',
    ];
    for (final key in keys) {
      final raw = item[key];
      if (raw is int) {
        return raw;
      }
      if (raw is num) {
        return raw.toInt();
      }
      if (raw is String) {
        final parsed = int.tryParse(raw);
        if (parsed != null) {
          return parsed;
        }
      }
    }
    return null;
  }

  Future<bool> _runMutation({
    required String key,
    required Future<void> Function() action,
    bool reload = true,
  }) async {
    await _ensureRepository();
    operationError = null;
    _operationKeys.add(key);
    notifyListeners();
    try {
      await action();
      if (reload) {
        await load();
      }
      return true;
    } catch (e) {
      operationError = ErrorMessageUtils.userFacingMessage(e);
      notifyListeners();
      return false;
    } finally {
      _operationKeys.remove(key);
      notifyListeners();
    }
  }
}
