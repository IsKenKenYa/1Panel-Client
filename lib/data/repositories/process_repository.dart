import 'dart:async';

import 'package:kenpanel_cache/read_query_cache.dart';
import 'package:onepanel_client/api/v2/process_v2.dart';
import 'package:onepanel_client/core/cache/read_query_scope.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/core/network/process_ws_client.dart';
import 'package:onepanel_client/data/models/process_detail_models.dart';
import 'package:onepanel_client/data/models/process_models.dart';
import 'package:onepanel_client/data/models/process_ws_models.dart';

class ProcessRepository {
  ProcessRepository({
    ApiClientManager? clientManager,
    ProcessV2Api? api,
    ProcessWsClient? wsClient,
    ReadQueryCache? cache,
  })  : _clientManager = clientManager ?? ApiClientManager.instance,
        _api = api,
        _wsClient = wsClient ?? ProcessWsClient(),
        _cache = cache ?? ReadQueryCache.instance;

  final ApiClientManager _clientManager;
  final ProcessV2Api? _api;
  final ProcessWsClient _wsClient;
  final ReadQueryCache _cache;
  final StreamController<List<ProcessSummary>> _processController =
      StreamController<List<ProcessSummary>>.broadcast();

  StreamSubscription<dynamic>? _processSubscription;

  String _key(String serverKey, String resource) =>
      readQueryKey(serverKey, 'process', resource);

  Future<void> _invalidate() async {
    _cache.invalidatePrefix(_key(await readQueryServerKey(), ''));
  }

  Future<ProcessV2Api> _ensureApi() async {
    return _api ?? await _clientManager.getProcessApi();
  }

  Future<ProcessDetail> getProcessDetail(int pid) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<ProcessDetail>(
      key: _key(serverKey, 'detail|$pid'),
      ttl: const Duration(seconds: 3),
      load: () async {
        final api = await _ensureApi();
        final response = await api.getProcessByPid(pid);
        if (response.data == null) {
          throw Exception('Process detail unavailable');
        }
        return response.data!;
      },
    );
  }

  Future<void> stopProcess(int pid) async {
    final api = await _ensureApi();
    await api.stopProcess(ProcessStopRequest(pid: pid));
    await _invalidate();
  }

  Future<List<ListeningProcess>> getListeningProcesses() async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<ListeningProcess>>(
      key: _key(serverKey, 'listening'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _ensureApi();
        final response = await api.getListeningProcesses();
        return response.data ?? const <ListeningProcess>[];
      },
    );
  }

  Stream<List<ProcessSummary>> watchProcesses() => _processController.stream;

  Future<void> connectProcesses(ProcessWsMessage message) async {
    _processSubscription ??= _wsClient.messages.map((dynamic event) {
      return (event as List<dynamic>? ?? const <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .map(ProcessSummary.fromJson)
          .toList(growable: false);
    }).listen(_processController.add, onError: _processController.addError);
    await _wsClient.send(message.toJson());
  }

  Future<void> closeProcesses() async {
    final subscription = _processSubscription;
    _processSubscription = null;
    await Future.wait<void>(
        [if (subscription != null) subscription.cancel(), _wsClient.close()]);
  }
}
