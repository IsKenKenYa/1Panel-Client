import 'package:onepanel_client/core/services/orchestration/orchestration_service.dart';
import '../../../../data/models/common_models.dart';
import '../../../../data/models/container_models.dart'; // For ImagePull
import '../../../../data/models/docker_models.dart';
import '../../../../data/repositories/page_result_fallbacks.dart';
import 'orchestration_provider_base.dart';

class DockerImageProvider extends OrchestrationProviderBase {
  DockerImageProvider({OrchestrationService? service})
      : _service = service ?? OrchestrationService();

  final OrchestrationService _service;

  List<DockerImage> _images = [];

  List<DockerImage> get images => _images;

  List<ContainerRepo> _repos = const <ContainerRepo>[];

  List<ContainerRepo> get repos => _repos;

  Future<void> loadRepos() async {
    try {
      _repos = await _service.loadRepos();
      notifyListeners();
    } catch (e) {
      recordError(e);
    }
  }

  Future<void> onServerChanged({bool reload = false}) async {
    _images = [];
    resetStateForServer();
    if (reload) {
      await loadImages();
    }
  }

  Future<void> loadImages() {
    return runLoad(() async {
      _images = await _service.loadImages();
    });
  }

  Future<bool> pullImage(String image, {String? tag}) {
    return runMutation(
      action: () => _service.pullImage(ImagePull(image: image, tag: tag)),
      reload: loadImages,
    );
  }

  Future<bool> removeImage(String imageId, {bool force = false}) {
    return runMutation(
      action: () => _service.removeImage(imageId, force: force),
      reload: loadImages,
    );
  }

  Future<bool> buildImage(ImageBuild request) {
    return runMutation(
      action: () => _service.buildImage(request),
      reload: loadImages,
    );
  }

  Future<bool> loadImage(ImageLoad request) {
    return runMutation(
      action: () => _service.loadImage(request),
      reload: loadImages,
    );
  }

  Future<bool> saveImage(ImageSave request) {
    return runMutation(action: () => _service.saveImage(request));
  }

  Future<bool> tagImage(ImageTag request) {
    return runMutation(
      action: () => _service.tagImage(request),
      reload: loadImages,
    );
  }

  Future<bool> pushImage(ImagePush request) {
    return runMutation(action: () => _service.pushImage(request));
  }

  Future<PageResult<Map<String, dynamic>>> searchImages(String keyword) async {
    try {
      return await _service.searchImages(
        SearchWithPage(info: keyword, page: 1, pageSize: 20),
      );
    } catch (e) {
      recordError(e);
      return emptyPageResult<Map<String, dynamic>>();
    }
  }
}
