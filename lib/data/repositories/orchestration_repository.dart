import 'dart:convert';

import 'package:kenpanel_cache/read_query_cache.dart';
import 'package:onepanel_client/api/v2/compose_v2.dart';
import 'package:onepanel_client/api/v2/container_v2.dart';
import 'package:onepanel_client/core/cache/read_query_scope.dart';
import 'package:onepanel_client/data/models/paged_query.dart';
import 'package:onepanel_client/core/network/api_client_manager.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/container_models.dart';
import 'package:onepanel_client/data/models/docker_models.dart';
import 'package:onepanel_client/data/repositories/page_result_fallbacks.dart';

class OrchestrationRepository {
  OrchestrationRepository({
    ApiClientManager? clientManager,
    ReadQueryCache? cache,
  })  : _clientManager = clientManager ?? ApiClientManager.instance,
        _cache = cache ?? ReadQueryCache.instance;

  final ApiClientManager _clientManager;
  final ReadQueryCache _cache;

  String _key(String serverKey, String resource) =>
      readQueryKey(serverKey, 'orchestration', resource);

  Future<void> _invalidate() async {
    _cache.invalidatePrefix(_key(await readQueryServerKey(), ''));
  }

  Future<ComposeV2Api> _getComposeApi() => _clientManager.getComposeApi();

  Future<ContainerV2Api> _getContainerApi() => _clientManager.getContainerApi();

  Future<List<ComposeProject>> loadComposes({
    int page = 1,
    int pageSize = PagedQuery.defaultPageSize,
  }) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<ComposeProject>>(
      key: _key(serverKey, 'composes|$page|$pageSize'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _getComposeApi();
        final response = await api.listComposes(page: page, pageSize: pageSize);
        return response.data?.items ?? const <ComposeProject>[];
      },
    );
  }

  Future<void> createCompose(ContainerComposeCreate compose) async {
    final api = await _getComposeApi();
    await api.createCompose(compose);
    await _invalidate();
  }

  Future<void> upCompose(ComposeProject compose) async {
    final api = await _getComposeApi();
    await api.upCompose(compose);
    await _invalidate();
  }

  Future<void> downCompose(ComposeProject compose) async {
    final api = await _getComposeApi();
    await api.downCompose(compose);
    await _invalidate();
  }

  Future<void> startCompose(ComposeProject compose) async {
    final api = await _getComposeApi();
    await api.startCompose(compose);
    await _invalidate();
  }

  Future<void> stopCompose(ComposeProject compose) async {
    final api = await _getComposeApi();
    await api.stopCompose(compose);
    await _invalidate();
  }

  Future<void> restartCompose(ComposeProject compose) async {
    final api = await _getComposeApi();
    await api.restartCompose(compose);
    await _invalidate();
  }

  Future<void> deleteCompose(
    ComposeProject compose, {
    bool force = false,
    bool withFile = false,
  }) async {
    final api = await _getComposeApi();
    await api.deleteCompose(compose, force: force, withFile: withFile);
    await _invalidate();
  }

  Future<void> updateCompose(ContainerComposeUpdateRequest request) async {
    final api = await _getComposeApi();
    await api.updateCompose(request);
    await _invalidate();
  }

  Future<void> testCompose(ContainerComposeCreate request) async {
    final api = await _getComposeApi();
    await api.testCompose(request);
  }

  Future<void> cleanComposeLog(ContainerComposeLogCleanRequest request) async {
    final api = await _getComposeApi();
    await api.cleanComposeLog(request);
    await _invalidate();
  }

  /// 置顶或取消置顶编排项目。
  Future<void> pinCompose(String name, {required bool pinned}) async {
    final api = await _getComposeApi();
    await api.pinCompose(ComposePin(name: name, isPinned: pinned));
    await _invalidate();
  }

  Future<List<DockerImage>> loadImages() async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<DockerImage>>(
      key: _key(serverKey, 'images'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _getContainerApi();
        final response = await api.getAllImages();
        return (response.data ?? const <Map<String, dynamic>>[])
            .map(DockerImage.fromJson)
            .toList(growable: false);
      },
    );
  }

  Future<List<ContainerRepo>> loadRepos() async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<ContainerRepo>>(
      key: _key(serverKey, 'repos'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await _getContainerApi();
        final response = await api.getRepos();
        return response.data ?? const <ContainerRepo>[];
      },
    );
  }

  Future<void> pullImage(ImagePull request) async {
    final api = await _getContainerApi();
    await api.pullImage(request);
    await _invalidate();
  }

  Future<void> removeImage(String imageId, {bool force = false}) async {
    final api = await _getContainerApi();
    await api.removeImage(<String>[imageId], force: force);
    await _invalidate();
  }

  Future<void> buildImage(ImageBuild request) async {
    final api = await _getContainerApi();
    await api.buildImage(request);
    await _invalidate();
  }

  Future<void> loadImage(ImageLoad request) async {
    final api = await _getContainerApi();
    await api.loadImage(request);
    await _invalidate();
  }

  Future<void> saveImage(ImageSave request) async {
    final api = await _getContainerApi();
    await api.saveImage(request);
  }

  Future<void> tagImage(ImageTag request) async {
    final api = await _getContainerApi();
    await api.tagImage(request);
    await _invalidate();
  }

  Future<void> pushImage(ImagePush request) async {
    final api = await _getContainerApi();
    await api.pushImage(request);
  }

  Future<PageResult<Map<String, dynamic>>> searchImages(
    SearchWithPage request,
  ) async {
    final serverKey = await readQueryServerKey();
    return _cache.run<PageResult<Map<String, dynamic>>>(
      key: _key(serverKey, 'searchImages|${jsonEncode(request.toJson())}'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _getContainerApi();
        final response = await api.searchImages(request);
        return response.data ?? emptyPageResult<Map<String, dynamic>>();
      },
    );
  }

  Future<List<DockerNetwork>> loadNetworks() async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<DockerNetwork>>(
      key: _key(serverKey, 'networks'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _getContainerApi();
        final response = await api.getNetworkOptions();
        return (response.data ?? const <Map<String, dynamic>>[])
            .map(DockerNetwork.fromJson)
            .toList(growable: false);
      },
    );
  }

  Future<void> createNetwork(NetworkCreate request) async {
    final api = await _getContainerApi();
    await api.createNetwork(request);
    await _invalidate();
  }

  Future<void> removeNetwork(String networkId) async {
    final api = await _getContainerApi();
    await api.deleteNetwork(<String>[networkId]);
    await _invalidate();
  }

  Future<List<DockerVolume>> loadVolumes() async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<DockerVolume>>(
      key: _key(serverKey, 'volumes'),
      ttl: ReadQueryTtl.list,
      load: () async {
        final api = await _getContainerApi();
        final response = await api.getVolumeOptions();
        return (response.data ?? const <Map<String, dynamic>>[])
            .map(DockerVolume.fromJson)
            .toList(growable: false);
      },
    );
  }

  Future<void> createVolume(VolumeCreate request) async {
    final api = await _getContainerApi();
    await api.createVolume(request);
    await _invalidate();
  }

  Future<void> removeVolume(String volumeName) async {
    final api = await _getContainerApi();
    await api.deleteVolume(<String>[volumeName]);
    await _invalidate();
  }

  Future<List<ContainerTemplate>> loadTemplates() async {
    final serverKey = await readQueryServerKey();
    return _cache.run<List<ContainerTemplate>>(
      key: _key(serverKey, 'templates'),
      ttl: ReadQueryTtl.metadata,
      load: () async {
        final api = await _getContainerApi();
        final response = await api.getTemplates();
        return response.data ?? const <ContainerTemplate>[];
      },
    );
  }

  Future<void> createTemplate(ContainerTemplateOperate request) async {
    final api = await _getContainerApi();
    await api.createTemplate(request);
    await _invalidate();
  }

  Future<void> updateTemplate(ContainerTemplateOperate request) async {
    final api = await _getContainerApi();
    await api.updateTemplate(request);
    await _invalidate();
  }

  Future<void> deleteTemplates(List<int> ids) async {
    final api = await _getContainerApi();
    await api.deleteTemplate(BatchDelete(ids: ids));
    await _invalidate();
  }
}
