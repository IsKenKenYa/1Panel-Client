import 'package:onepanel_client/api/v2/compose_v2.dart';
import 'package:onepanel_client/api/v2/container_v2.dart';
import 'package:onepanel_client/data/models/paged_query.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/container_models.dart';
import 'package:onepanel_client/data/models/docker_models.dart';
import 'package:onepanel_client/data/repositories/page_result_fallbacks.dart';

class OrchestrationRepository {
  OrchestrationRepository({ApiClientManager? clientManager})
      : _clientManager = clientManager ?? ApiClientManager.instance;

  final ApiClientManager _clientManager;

  Future<ComposeV2Api> _getComposeApi() => _clientManager.getComposeApi();

  Future<ContainerV2Api> _getContainerApi() => _clientManager.getContainerApi();

  Future<List<ComposeProject>> loadComposes({
    int page = 1,
    int pageSize = PagedQuery.defaultPageSize,
  }) async {
    final api = await _getComposeApi();
    final response = await api.listComposes(page: page, pageSize: pageSize);
    return response.data?.items ?? const <ComposeProject>[];
  }

  Future<void> createCompose(ContainerComposeCreate compose) async {
    final api = await _getComposeApi();
    await api.createCompose(compose);
  }

  Future<void> upCompose(ComposeProject compose) async {
    final api = await _getComposeApi();
    await api.upCompose(compose);
  }

  Future<void> downCompose(ComposeProject compose) async {
    final api = await _getComposeApi();
    await api.downCompose(compose);
  }

  Future<void> startCompose(ComposeProject compose) async {
    final api = await _getComposeApi();
    await api.startCompose(compose);
  }

  Future<void> stopCompose(ComposeProject compose) async {
    final api = await _getComposeApi();
    await api.stopCompose(compose);
  }

  Future<void> restartCompose(ComposeProject compose) async {
    final api = await _getComposeApi();
    await api.restartCompose(compose);
  }

  Future<void> deleteCompose(
    ComposeProject compose, {
    bool force = false,
    bool withFile = false,
  }) async {
    final api = await _getComposeApi();
    await api.deleteCompose(compose, force: force, withFile: withFile);
  }

  Future<void> updateCompose(ContainerComposeUpdateRequest request) async {
    final api = await _getComposeApi();
    await api.updateCompose(request);
  }

  Future<void> testCompose(ContainerComposeCreate request) async {
    final api = await _getComposeApi();
    await api.testCompose(request);
  }

  Future<void> cleanComposeLog(ContainerComposeLogCleanRequest request) async {
    final api = await _getComposeApi();
    await api.cleanComposeLog(request);
  }

  /// 置顶或取消置顶编排项目。
  Future<void> pinCompose(String name, {required bool pinned}) async {
    final api = await _getComposeApi();
    await api.pinCompose(ComposePin(name: name, isPinned: pinned));
  }

  Future<List<DockerImage>> loadImages() async {
    final api = await _getContainerApi();
    final response = await api.getAllImages();
    return (response.data ?? const <Map<String, dynamic>>[])
        .map(DockerImage.fromJson)
        .toList(growable: false);
  }

  Future<List<ContainerRepo>> loadRepos() async {
    final api = await _getContainerApi();
    final response = await api.getRepos();
    return response.data ?? const <ContainerRepo>[];
  }

  Future<void> pullImage(ImagePull request) async {
    final api = await _getContainerApi();
    await api.pullImage(request);
  }

  Future<void> removeImage(String imageId, {bool force = false}) async {
    final api = await _getContainerApi();
    await api.removeImage(<String>[imageId], force: force);
  }

  Future<void> buildImage(ImageBuild request) async {
    final api = await _getContainerApi();
    await api.buildImage(request);
  }

  Future<void> loadImage(ImageLoad request) async {
    final api = await _getContainerApi();
    await api.loadImage(request);
  }

  Future<void> saveImage(ImageSave request) async {
    final api = await _getContainerApi();
    await api.saveImage(request);
  }

  Future<void> tagImage(ImageTag request) async {
    final api = await _getContainerApi();
    await api.tagImage(request);
  }

  Future<void> pushImage(ImagePush request) async {
    final api = await _getContainerApi();
    await api.pushImage(request);
  }

  Future<PageResult<Map<String, dynamic>>> searchImages(
    SearchWithPage request,
  ) async {
    final api = await _getContainerApi();
    final response = await api.searchImages(request);
    return response.data ?? emptyPageResult<Map<String, dynamic>>();
  }

  Future<List<DockerNetwork>> loadNetworks() async {
    final api = await _getContainerApi();
    final response = await api.getNetworkOptions();
    return (response.data ?? const <Map<String, dynamic>>[])
        .map(DockerNetwork.fromJson)
        .toList(growable: false);
  }

  Future<void> createNetwork(NetworkCreate request) async {
    final api = await _getContainerApi();
    await api.createNetwork(request);
  }

  Future<void> removeNetwork(String networkId) async {
    final api = await _getContainerApi();
    await api.deleteNetwork(<String>[networkId]);
  }

  Future<List<DockerVolume>> loadVolumes() async {
    final api = await _getContainerApi();
    final response = await api.getVolumeOptions();
    return (response.data ?? const <Map<String, dynamic>>[])
        .map(DockerVolume.fromJson)
        .toList(growable: false);
  }

  Future<void> createVolume(VolumeCreate request) async {
    final api = await _getContainerApi();
    await api.createVolume(request);
  }

  Future<void> removeVolume(String volumeName) async {
    final api = await _getContainerApi();
    await api.deleteVolume(<String>[volumeName]);
  }

  Future<List<ContainerTemplate>> loadTemplates() async {
    final api = await _getContainerApi();
    final response = await api.getTemplates();
    return response.data ?? const <ContainerTemplate>[];
  }

  Future<void> createTemplate(ContainerTemplateOperate request) async {
    final api = await _getContainerApi();
    await api.createTemplate(request);
  }

  Future<void> updateTemplate(ContainerTemplateOperate request) async {
    final api = await _getContainerApi();
    await api.updateTemplate(request);
  }

  Future<void> deleteTemplates(List<int> ids) async {
    final api = await _getContainerApi();
    await api.deleteTemplate(BatchDelete(ids: ids));
  }
}
