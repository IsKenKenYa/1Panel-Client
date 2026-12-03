import 'package:onepanel_client/api/v2/vm_v2.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/core/network/network_exceptions.dart';

class VMRepository {
  VMRepository({
    ApiClientManager? clientManager,
    VMV2Api? api,
  })  : _clientManager = clientManager ?? ApiClientManager.instance,
        _api = api;

  final ApiClientManager _clientManager;
  VMV2Api? _api;

  /// 取虚拟机客户端。未配置服务器时 [ApiClientManager] 抛出
  /// [NoServerConfiguredException]，调用方按类型处理即可。
  Future<VMV2Api> ensureApi() async {
    return _api ??= await _clientManager.getVMApi();
  }

  void resetForServerChange() {
    _api = null;
  }
}
