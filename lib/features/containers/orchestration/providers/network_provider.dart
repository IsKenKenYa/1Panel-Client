import 'package:onepanel_client/core/services/orchestration/orchestration_service.dart';
import '../../../../data/models/container_models.dart';
import '../../../../data/models/docker_models.dart';
import 'orchestration_provider_base.dart';

class NetworkProvider extends OrchestrationProviderBase {
  NetworkProvider({OrchestrationService? service})
      : _service = service ?? OrchestrationService();

  final OrchestrationService _service;

  List<DockerNetwork> _networks = [];

  List<DockerNetwork> get networks => _networks;

  Future<void> onServerChanged({bool reload = false}) async {
    _networks = [];
    resetStateForServer();
    if (reload) {
      await loadNetworks();
    }
  }

  Future<void> loadNetworks() {
    return runLoad(() async {
      _networks = await _service.loadNetworks();
    });
  }

  Future<bool> createNetwork(NetworkCreate request) {
    return runMutation(
      action: () => _service.createNetwork(request),
      reload: loadNetworks,
    );
  }

  Future<bool> removeNetwork(String networkId) {
    return runMutation(
      action: () => _service.removeNetwork(networkId),
      reload: loadNetworks,
    );
  }
}
