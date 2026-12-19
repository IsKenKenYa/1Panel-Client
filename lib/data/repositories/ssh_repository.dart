import 'dart:async';
import 'dart:convert';

import 'package:kenpanel_cache/read_query_cache.dart';
import 'package:onepanel_client/api/v2/ssh_v2.dart';
import 'package:onepanel_client/core/cache/read_query_scope.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/core/network/process_ws_client.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/repositories/page_result_fallbacks.dart';
import 'package:onepanel_client/data/models/process_models.dart';
import 'package:onepanel_client/data/models/ssh_cert_models.dart';
import 'package:onepanel_client/data/models/ssh_log_models.dart';
import 'package:onepanel_client/data/models/ssh_session_models.dart';
import 'package:onepanel_client/data/models/ssh_settings_models.dart';

class SSHRepository {
  SSHRepository({
    ApiClientManager? clientManager,
    SshV2Api? api,
    ProcessWsClient? wsClient,
    ReadQueryCache? cache,
  })  : _clientManager = clientManager ?? ApiClientManager.instance,
        _api = api,
        _server = null,
        _wsClient = wsClient ?? ProcessWsClient(),
        _cache = cache ?? ReadQueryCache.instance;

  /// 绑定指定服务器的仓库，供设置页按服务器读取本地 SSH 连接。
  SSHRepository.forServer(ApiConfig server, {ReadQueryCache? cache})
      : _clientManager = ApiClientManager.instance,
        _server = server,
        _wsClient = ProcessWsClient(),
        _cache = cache ?? ReadQueryCache.instance;

  final ApiClientManager _clientManager;
  final ApiConfig? _server;
  final ReadQueryCache _cache;
  SshV2Api? _api;

  String _key(String serverKey, String resource) =>
      readQueryKey(serverKey, 'ssh', resource);

  Future<void> _invalidate() async {
    _cache.invalidatePrefix(
      _key(await readQueryServerKey(server: _server), ''),
    );
  }
  final ProcessWsClient _wsClient;
  final StreamController<List<SshSessionInfo>> _sessionController =
      StreamController<List<SshSessionInfo>>.broadcast();

  StreamSubscription<dynamic>? _sessionSubscription;

  Future<SshV2Api> _ensureApi() async {
    final server = _server;
    _api ??= server == null
        ? await _clientManager.getSshApi()
        : SshV2Api(await _clientManager.getClientForServer(server));
    return _api!;
  }

  Future<SshInfo> getSshInfo() async {
    final serverKey = await readQueryServerKey(server: _server);
    return _cache.run<SshInfo>(
      key: _key(serverKey, 'info'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _ensureApi();
        final response = await api.getSshInfo();
        if (response.data == null) {
          throw Exception('SSH info unavailable');
        }
        return response.data!;
      },
    );
  }

  Future<void> operateSsh(String operation) async {
    final api = await _ensureApi();
    await api.operateSsh(SshOperateRequest(operation: operation));
    await _invalidate();
  }

  Future<void> updateSsh(SshUpdateRequest request) async {
    final api = await _ensureApi();
    await api.updateSsh(request);
    await _invalidate();
  }

  Future<String> loadSshFile([String name = 'sshdConf']) async {
    final serverKey = await readQueryServerKey(server: _server);
    return _cache.run<String>(
      key: _key(serverKey, 'file|$name'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await _ensureApi();
        final response = await api.loadSshFile(SshFileLoadRequest(name: name));
        return response.data ?? '';
      },
    );
  }

  Future<void> updateSshFile(SshFileUpdateRequest request) async {
    final api = await _ensureApi();
    await api.updateSshFile(request);
    await _invalidate();
  }

  Future<PageResult<SshCertInfo>> searchCerts(
      SshCertSearchRequest request) async {
    final serverKey = await readQueryServerKey(server: _server);
    return _cache.run<PageResult<SshCertInfo>>(
      key: _key(serverKey, 'certs|${jsonEncode(request.toJson())}'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _ensureApi();
        final response = await api.searchSshCerts(request);
        return response.data ?? emptyPageResult<SshCertInfo>();
      },
    );
  }

  Future<void> createCert(SshCertOperate request) async {
    final api = await _ensureApi();
    await api.createSshCert(_encodeCert(request));
    await _invalidate();
  }

  Future<void> updateCert(SshCertOperate request) async {
    final api = await _ensureApi();
    await api.updateSshCert(_encodeCert(request));
    await _invalidate();
  }

  Future<void> deleteCerts(List<int> ids, {bool forceDelete = false}) async {
    final api = await _ensureApi();
    await api.deleteSshCerts(ForceDelete(ids: ids, forceDelete: forceDelete));
    await _invalidate();
  }

  Future<void> syncCerts() async {
    final api = await _ensureApi();
    await api.syncSshCerts();
    await _invalidate();
  }

  Future<PageResult<SshLogEntry>> searchLogs(
      SshLogSearchRequest request) async {
    final api = await _ensureApi();
    final response = await api.searchSshLogs(request);
    return response.data ?? emptyPageResult<SshLogEntry>();
  }

  Future<String> exportLogs(SshLogSearchRequest request) async {
    final api = await _ensureApi();
    final response = await api.exportSshLogs(request);
    return response.data ?? '';
  }

  Future<void> cleanLogs() async {
    final api = await _ensureApi();
    await api.cleanSshLog();
  }

  Future<SshLocalConnectionInfo> getLocalConnection() async {
    final serverKey = await readQueryServerKey(server: _server);
    return _cache.run<SshLocalConnectionInfo>(
      key: _key(serverKey, 'localConn'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await _ensureApi();
        final response = await api.getSshConn();
        return response.data ?? const SshLocalConnectionInfo();
      },
    );
  }

  Future<void> saveLocalConnection(SSHConnectionSave request) async {
    final api = await _ensureApi();
    await api.saveSshConn(request);
    await _invalidate();
  }

  Future<bool> checkLocalConnection([SshLocalConnectionInfo? request]) async {
    final api = await _ensureApi();
    final response = await api.checkSshInfo(request: request);
    return response.data ?? false;
  }

  Future<void> updateLocalConnectionVisibility({
    required bool visible,
    bool withReset = false,
  }) async {
    final api = await _ensureApi();
    await api.setDefaultSshConn(
      SshDefaultConnectionVisibilityUpdate(
        withReset: withReset,
        defaultConn: visible ? 'Enable' : 'Disable',
      ),
    );
    await _invalidate();
  }

  Stream<List<SshSessionInfo>> watchSessions() => _sessionController.stream;

  Future<void> connectSessions(SshSessionQuery query) async {
    _sessionSubscription ??= _wsClient.messages.map((dynamic event) {
      return (event as List<dynamic>? ?? const <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .map(SshSessionInfo.fromJson)
          .toList(growable: false);
    }).listen(_sessionController.add, onError: _sessionController.addError);
    await _wsClient.send(query.toJson());
  }

  Future<void> disconnectSession(int pid) async {
    final processApi = await _clientManager.getProcessApi();
    await processApi.stopProcess(ProcessStopRequest(pid: pid));
  }

  Future<void> closeSessions() async {
    final subscription = _sessionSubscription;
    _sessionSubscription = null;
    await Future.wait<void>(
        [if (subscription != null) subscription.cancel(), _wsClient.close()]);
  }

  SshCertOperate _encodeCert(SshCertOperate request) {
    String encodeIfNeeded(String value) {
      if (value.isEmpty) return value;
      return base64.encode(utf8.encode(value));
    }

    return SshCertOperate(
      id: request.id,
      name: request.name,
      mode: request.mode,
      encryptionMode: request.encryptionMode,
      passPhrase: encodeIfNeeded(request.passPhrase),
      publicKey: encodeIfNeeded(request.publicKey),
      privateKey: encodeIfNeeded(request.privateKey),
      description: request.description,
    );
  }
}
