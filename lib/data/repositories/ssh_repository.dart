import 'dart:async';
import 'dart:convert';

import 'package:onepanel_client/api/v2/ssh_v2.dart';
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
  })  : _clientManager = clientManager ?? ApiClientManager.instance,
        _api = api,
        _server = null,
        _wsClient = wsClient ?? ProcessWsClient();

  /// 绑定指定服务器的仓库，供设置页按服务器读取本地 SSH 连接。
  SSHRepository.forServer(ApiConfig server)
      : _clientManager = ApiClientManager.instance,
        _server = server,
        _wsClient = ProcessWsClient();

  final ApiClientManager _clientManager;
  final ApiConfig? _server;
  SshV2Api? _api;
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
    final api = await _ensureApi();
    final response = await api.getSshInfo();
    if (response.data == null) {
      throw Exception('SSH info unavailable');
    }
    return response.data!;
  }

  Future<void> operateSsh(String operation) async {
    final api = await _ensureApi();
    await api.operateSsh(SshOperateRequest(operation: operation));
  }

  Future<void> updateSsh(SshUpdateRequest request) async {
    final api = await _ensureApi();
    await api.updateSsh(request);
  }

  Future<String> loadSshFile([String name = 'sshdConf']) async {
    final api = await _ensureApi();
    final response = await api.loadSshFile(SshFileLoadRequest(name: name));
    return response.data ?? '';
  }

  Future<void> updateSshFile(SshFileUpdateRequest request) async {
    final api = await _ensureApi();
    await api.updateSshFile(request);
  }

  Future<PageResult<SshCertInfo>> searchCerts(
      SshCertSearchRequest request) async {
    final api = await _ensureApi();
    final response = await api.searchSshCerts(request);
    return response.data ?? emptyPageResult<SshCertInfo>();
  }

  Future<void> createCert(SshCertOperate request) async {
    final api = await _ensureApi();
    await api.createSshCert(_encodeCert(request));
  }

  Future<void> updateCert(SshCertOperate request) async {
    final api = await _ensureApi();
    await api.updateSshCert(_encodeCert(request));
  }

  Future<void> deleteCerts(List<int> ids, {bool forceDelete = false}) async {
    final api = await _ensureApi();
    await api.deleteSshCerts(ForceDelete(ids: ids, forceDelete: forceDelete));
  }

  Future<void> syncCerts() async {
    final api = await _ensureApi();
    await api.syncSshCerts();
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
    final api = await _ensureApi();
    final response = await api.getSshConn();
    return response.data ?? const SshLocalConnectionInfo();
  }

  Future<void> saveLocalConnection(SSHConnectionSave request) async {
    final api = await _ensureApi();
    await api.saveSshConn(request);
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
