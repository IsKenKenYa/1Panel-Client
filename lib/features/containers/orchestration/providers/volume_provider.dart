import 'package:onepanel_client/core/services/orchestration/orchestration_service.dart';
import '../../../../data/models/container_docker_models.dart';
import '../../../../data/models/docker_models.dart';
import 'orchestration_provider_base.dart';

class VolumeProvider extends OrchestrationProviderBase {
  VolumeProvider({OrchestrationService? service})
      : _service = service ?? OrchestrationService();

  final OrchestrationService _service;

  List<DockerVolume> _volumes = [];

  List<DockerVolume> get volumes => _volumes;

  Future<void> onServerChanged({bool reload = false}) async {
    _volumes = [];
    resetStateForServer();
    if (reload) {
      await loadVolumes();
    }
  }

  Future<void> loadVolumes() {
    return runLoad(() async {
      _volumes = await _service.loadVolumes();
    });
  }

  Future<bool> createVolume(VolumeCreate request) {
    return runMutation(
      action: () => _service.createVolume(request),
      reload: loadVolumes,
    );
  }

  Future<bool> removeVolume(String volumeName) {
    return runMutation(
      action: () => _service.removeVolume(volumeName),
      reload: loadVolumes,
    );
  }
}
