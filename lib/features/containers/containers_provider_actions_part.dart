part of 'containers_provider.dart';

extension ContainersProviderActions on ContainersProvider {
  /// 启动容器
  Future<bool> startContainer(String containerId) async {
    try {
      await _ensureService();
      await _service!.startContainer(containerId);
      await loadContainers(); // 刷新列表
      return true;
    } catch (e) {
      _data = _data.copyWith(error: '启动容器失败: $e');
      notifyListeners();
      return false;
    }
  }

  /// 停止容器
  Future<bool> stopContainer(String containerId) async {
    try {
      await _ensureService();
      await _service!.stopContainer(containerId);
      await loadContainers(); // 刷新列表
      return true;
    } catch (e) {
      _data = _data.copyWith(error: '停止容器失败: $e');
      notifyListeners();
      return false;
    }
  }

  /// 强制停止容器 (Kill)
  Future<bool> killContainer(String containerId) async {
    try {
      await _ensureService();
      await _service!.killContainer(containerId);
      await loadContainers(); // 刷新列表
      return true;
    } catch (e) {
      _data = _data.copyWith(error: '强制停止容器失败: $e');
      notifyListeners();
      return false;
    }
  }

  /// 重启容器
  Future<bool> restartContainer(String containerId) async {
    try {
      await _ensureService();
      await _service!.restartContainer(containerId);
      await loadContainers(); // 刷新列表
      return true;
    } catch (e) {
      _data = _data.copyWith(error: '重启容器失败: $e');
      notifyListeners();
      return false;
    }
  }

  /// 删除容器
  Future<bool> deleteContainer(String containerId) async {
    try {
      await _ensureService();
      await _service!.removeContainer(containerId);
      await loadContainers(); // 刷新列表
      return true;
    } catch (e) {
      _data = _data.copyWith(error: '删除容器失败: $e');
      notifyListeners();
      return false;
    }
  }

  Future<bool> createContainer(ContainerOperate request) async {
    try {
      await _ensureService();
      await _service!.createContainer(request);
      await loadContainers();
      return true;
    } catch (e) {
      _data = _data.copyWith(error: '创建容器失败: $e');
      notifyListeners();
      return false;
    }
  }

  Future<bool> renameContainer(String name, String newName) async {
    try {
      await _ensureService();
      await _service!
          .renameContainer(ContainerRename(name: name, newName: newName));
      await loadContainers();
      return true;
    } catch (e) {
      _data = _data.copyWith(error: e.toString());
      notifyListeners();
      return false;
    }
  }

  Future<bool> upgradeContainer(ContainerUpgrade request) async {
    try {
      await _ensureService();
      await _service!.upgradeContainer(request);
      await loadContainers();
      return true;
    } catch (e) {
      _data = _data.copyWith(error: e.toString());
      notifyListeners();
      return false;
    }
  }

  Future<bool> commitContainer(ContainerCommit request) async {
    try {
      await _ensureService();
      await _service!.commitContainer(request);
      // Committing creates a new image, not a container, so refresh images.
      await loadImages();
      return true;
    } catch (e) {
      _data = _data.copyWith(error: e.toString());
      notifyListeners();
      return false;
    }
  }

  Future<ContainerPruneReport?> pruneContainers(ContainerPrune request) async {
    try {
      await _ensureService();
      final result = await _service!.pruneContainers(request);
      await loadAll();
      return result;
    } catch (e) {
      _data = _data.copyWith(error: e.toString());
      notifyListeners();
      return null;
    }
  }

  Future<bool> updateContainer(ContainerOperate request) async {
    try {
      await _ensureService();
      await _service!.updateContainer(request);
      await loadContainers();
      return true;
    } catch (e) {
      _data = _data.copyWith(error: e.toString());
      notifyListeners();
      return false;
    }
  }

  Future<bool> cleanContainerLog(String name) async {
    try {
      await _ensureService();
      await _service!.cleanContainerLog(name);
      return true;
    } catch (e) {
      _data = _data.copyWith(error: e.toString());
      notifyListeners();
      return false;
    }
  }

  /// 删除镜像
  Future<bool> deleteImage(String imageName) async {
    try {
      await _ensureService();
      await _service!.removeImage(imageName);
      await loadImages(); // 刷新列表
      return true;
    } catch (e) {
      _data = _data.copyWith(error: '删除镜像失败: $e');
      notifyListeners();
      return false;
    }
  }

  /// 创建仓库
  Future<bool> createRepo(ContainerRepoOperate request) async {
    try {
      await _ensureService();
      await _service!.createRepo(request);
      await loadRepos();
      return true;
    } catch (e) {
      _data = _data.copyWith(error: 'Create repo failed: $e');
      notifyListeners();
      return false;
    }
  }

  /// 更新仓库
  Future<bool> updateRepo(ContainerRepoOperate request) async {
    try {
      await _ensureService();
      await _service!.updateRepo(request);
      await loadRepos();
      return true;
    } catch (e) {
      _data = _data.copyWith(error: 'Update repo failed: $e');
      notifyListeners();
      return false;
    }
  }

  /// 删除仓库
  Future<bool> deleteRepo(List<int> ids) async {
    try {
      await _ensureService();
      await _service!.deleteRepo(ids);
      await loadRepos();
      return true;
    } catch (e) {
      _data = _data.copyWith(error: 'Delete repo failed: $e');
      notifyListeners();
      return false;
    }
  }

  /// 创建模板
  Future<bool> createTemplate(ContainerTemplateOperate request) async {
    try {
      await _ensureService();
      await _service!.createTemplate(request);
      await loadTemplates();
      return true;
    } catch (e) {
      _data = _data.copyWith(error: 'Create template failed: $e');
      notifyListeners();
      return false;
    }
  }

  /// 更新模板
  Future<bool> updateTemplate(ContainerTemplateOperate request) async {
    try {
      await _ensureService();
      await _service!.updateTemplate(request);
      await loadTemplates();
      return true;
    } catch (e) {
      _data = _data.copyWith(error: 'Update template failed: $e');
      notifyListeners();
      return false;
    }
  }

  /// 删除模板
  Future<bool> deleteTemplate(List<int> ids) async {
    try {
      await _ensureService();
      await _service!.deleteTemplate(ids);
      await loadTemplates();
      return true;
    } catch (e) {
      _data = _data.copyWith(error: 'Delete template failed: $e');
      notifyListeners();
      return false;
    }
  }

  /// 更新Daemon配置
  Future<bool> updateDaemonJson(String content) async {
    try {
      await _ensureService();
      await _service!.updateDaemonJson(content);
      await loadConfig();
      return true;
    } catch (e) {
      _data = _data.copyWith(error: 'Update daemon config failed: $e');
      notifyListeners();
      return false;
    }
  }
}
