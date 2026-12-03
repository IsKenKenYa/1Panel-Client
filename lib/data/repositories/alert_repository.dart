import 'package:onepanel_client/api/v2/alert_v2.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/core/network/network_exceptions.dart';

class AlertRepository {
  AlertRepository({
    ApiClientManager? clientManager,
    AlertV2Api? api,
  })  : _clientManager = clientManager ?? ApiClientManager.instance,
        _api = api;

  final ApiClientManager _clientManager;
  AlertV2Api? _api;

  /// 取告警客户端。未配置服务器时 [ApiClientManager] 抛出
  /// [NoServerConfiguredException]，调用方按类型处理即可。
  Future<AlertV2Api> ensureApi() async {
    return _api ??= await _clientManager.getAlertApi();
  }

  void resetForServerChange() {
    _api = null;
  }
}
