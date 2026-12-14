part of 'containers_provider.dart';

extension ContainersProviderLoad on ContainersProvider {
  /// 加载容器数据
  Future<void> loadContainers() async {
    _containersState = _containersState.copyWith(
      isLoading: true,
      clearError: true,
    );
    notifyListeners();

    try {
      await _ensureService();

      final containers = await _service!.listContainers();

      // 计算统计
      int running = 0, stopped = 0, paused = 0;
      for (final container in containers) {
        switch (container.state.toLowerCase()) {
          case 'running':
            running++;
            break;
          case 'exited':
          case 'stopped':
            stopped++;
            break;
          case 'paused':
            paused++;
            break;
        }
      }

      _data = _data.copyWith(
        containers: containers,
        containerStats: _data.containerStats.copyWith(
          total: containers.length,
          running: running,
          stopped: stopped,
          paused: paused,
        ),
        lastUpdated: DateTime.now(),
      );
      _containersState = _containersState.copyWith(
        isLoading: false,
        clearError: true,
      );
    } catch (e) {
      _data = _data.copyWith(
        containers: const [],
        containerStats: const ContainersOverviewStats(),
      );
      _containersState = _containersState.copyWith(
        isLoading: false,
        error: '加载容器失败: $e',
      );
    }
    notifyListeners();
  }

  /// 加载镜像数据
  Future<void> loadImages() async {
    _imagesState = _imagesState.copyWith(
      isLoading: true,
      clearError: true,
    );
    notifyListeners();

    try {
      await _ensureService();

      final images = await _service!.listImages();

      // 计算统计（简化处理，实际应该根据是否被使用来判断）
      _data = _data.copyWith(
        images: images,
        // All images marked as "used" because the API doesn't expose which
        // images are referenced by containers.
        imageStats: ImageStats(
          total: images.length,
          used: images.length,
          unused: 0,
        ),
        lastUpdated: DateTime.now(),
      );
      _imagesState = _imagesState.copyWith(
        isLoading: false,
        clearError: true,
      );
    } catch (e) {
      _imagesState = _imagesState.copyWith(
        isLoading: false,
        error: '加载镜像失败: $e',
      );
    }
    notifyListeners();
  }

  /// 加载所有数据
  ///
  /// [forceRefresh] 为 true 时绕过只读缓存，供下拉刷新与手动刷新入口使用。
  Future<void> loadAll({bool forceRefresh = false}) async {
    _data = _data.copyWith(isLoading: true, error: null);
    _containersState =
        _containersState.copyWith(isLoading: true, clearError: true);
    _imagesState = _imagesState.copyWith(isLoading: true, clearError: true);
    _reposState = _reposState.copyWith(isLoading: true, clearError: true);
    _templatesState =
        _templatesState.copyWith(isLoading: true, clearError: true);
    _configState = _configState.copyWith(isLoading: true, clearError: true);
    _overviewState = _overviewState.copyWith(isLoading: true, clearError: true);
    notifyListeners();

    try {
      await _ensureService();
      var containers = const <ContainerInfo>[];
      var images = const <ContainerImage>[];
      var repos = const <ContainerRepo>[];
      var templates = const <ContainerTemplate>[];
      ContainerStatus? status;
      var daemonJson = '';

      // Each section is loaded independently so a failure in one doesn't block others.
      try {
        containers = await _service!.listContainers();
        _containersState = _containersState.copyWith(
          isLoading: false,
          clearError: true,
        );
      } catch (e) {
        _containersState = _containersState.copyWith(
          isLoading: false,
          error: '加载容器失败: $e',
        );
      }

      try {
        images = await _service!.listImages();
        _imagesState = _imagesState.copyWith(
          isLoading: false,
          clearError: true,
        );
      } catch (e) {
        _imagesState = _imagesState.copyWith(
          isLoading: false,
          error: '加载镜像失败: $e',
        );
      }

      try {
        repos = await _service!.listRepos();
        _reposState = _reposState.copyWith(
          isLoading: false,
          clearError: true,
        );
      } catch (e) {
        _reposState = _reposState.copyWith(
          isLoading: false,
          error: 'Load repos failed: $e',
        );
      }

      try {
        templates = await _service!.listTemplates();
        _templatesState = _templatesState.copyWith(
          isLoading: false,
          clearError: true,
        );
      } catch (e) {
        _templatesState = _templatesState.copyWith(
          isLoading: false,
          error: 'Load templates failed: $e',
        );
      }

      try {
        status = await _service!.getContainerStatus();
        _overviewState = _overviewState.copyWith(
          isLoading: false,
          clearError: true,
        );
      } catch (e) {
        _overviewState = _overviewState.copyWith(
          isLoading: false,
          error: 'Load status failed: $e',
        );
      }

      // Compose and stats are optional enrichments; their failure must not prevent
      // the primary container/image/repo/template data from displaying.
      int composeTotal = 0, composeRunning = 0;
      try {
        final composePage =
            await _service!.listComposesPage(forceRefresh: forceRefresh);
        composeTotal = composePage.total;
        composeRunning = composePage.items
            .where((c) => c.status?.toLowerCase() == 'running')
            .length;
      } catch (error) {
        appLogger.dWithPackage(
          'features.containers',
          '汇总编排统计失败，保持默认值: $error',
        );
      }

      double totalCpu = 0.0, totalMemPct = 0.0;
      int totalMemBytes = 0;
      try {
        final statsList = await _service!.listContainerStats();
        for (final s in statsList) {
          totalCpu += s.cpuPercent;
          totalMemPct += s.memoryPercent;
          totalMemBytes += s.memoryUsage;
        }
      } catch (error) {
        appLogger.dWithPackage(
          'features.containers',
          '汇总容器资源统计失败，保持默认值: $error',
        );
      }

      try {
        daemonJson = await _service!.getDaemonJson();
        _configState = _configState.copyWith(
          isLoading: false,
          clearError: true,
        );
      } catch (e) {
        _configState = _configState.copyWith(
          isLoading: false,
          error: 'Load daemon config failed: $e',
        );
      }

      // 计算统计
      int running = 0, stopped = 0, paused = 0;
      for (final container in containers) {
        switch (container.state.toLowerCase()) {
          case 'running':
            running++;
            break;
          case 'exited':
          case 'stopped':
            stopped++;
            break;
          case 'paused':
            paused++;
            break;
        }
      }

      _data = _data.copyWith(
        containers: containers,
        images: images,
        repos: repos,
        templates: templates,
        daemonJson: daemonJson,
        status: status,
        containerStats: ContainersOverviewStats(
          total: containers.length,
          running: running,
          stopped: stopped,
          paused: paused,
          composeTotal: composeTotal,
          composeRunning: composeRunning,
          totalCpuPercent: totalCpu,
          totalMemoryPercent: totalMemPct,
          totalMemoryUsageBytes: totalMemBytes,
        ),
        // Image used/unused counts are a simplification; the API doesn't expose
        // which images are referenced by containers, so all are marked "used".
        imageStats: ImageStats(
          total: images.length,
          used: images.length,
          unused: 0,
        ),
        isLoading: false,
        lastUpdated: DateTime.now(),
      );
    } catch (e) {
      if (e is NetworkException) {
        _data = ContainersData(
          isLoading: false,
          error: e.message,
        );
      } else {
        _data = ContainersData(
          isLoading: false,
          error: '加载数据失败: $e',
        );
      }

      _containersState = _containersState.copyWith(isLoading: false);
      _imagesState = _imagesState.copyWith(isLoading: false);
      _reposState = _reposState.copyWith(isLoading: false);
      _templatesState = _templatesState.copyWith(isLoading: false);
      _configState = _configState.copyWith(isLoading: false);
      _overviewState = _overviewState.copyWith(isLoading: false);
    }
    notifyListeners();
  }

  /// 加载配置
  Future<void> loadConfig() async {
    _configState = _configState.copyWith(
      isLoading: true,
      clearError: true,
    );
    notifyListeners();

    try {
      await _ensureService();
      final config = await _service!.getDaemonJson();
      _data = _data.copyWith(daemonJson: config);
      _configState = _configState.copyWith(
        isLoading: false,
        clearError: true,
      );
      notifyListeners();
    } catch (e) {
      _configState = _configState.copyWith(
        isLoading: false,
        error: 'Load daemon config failed: $e',
      );
      notifyListeners();
      // 忽略配置加载错误，避免阻断其他功能
      appLogger.wWithPackage(
        'features.containers.containers_provider',
        'Load config failed',
        error: e,
      );
    }
  }

  Future<void> loadStatus() async {
    _overviewState = _overviewState.copyWith(
      isLoading: true,
      clearError: true,
    );
    notifyListeners();

    try {
      await _ensureService();
      final status = await _service!.getContainerStatus();
      _data = _data.copyWith(status: status, lastUpdated: DateTime.now());
      _overviewState = _overviewState.copyWith(
        isLoading: false,
        clearError: true,
      );
    } catch (e) {
      _overviewState = _overviewState.copyWith(
        isLoading: false,
        error: 'Load status failed: $e',
      );
    }
    notifyListeners();
  }

  /// 加载仓库列表
  Future<void> loadRepos() async {
    _reposState = _reposState.copyWith(
      isLoading: true,
      clearError: true,
    );
    notifyListeners();

    try {
      await _ensureService();
      final repos = await _service!.listRepos();
      _data = _data.copyWith(repos: repos);
      _reposState = _reposState.copyWith(
        isLoading: false,
        clearError: true,
      );
      notifyListeners();
    } catch (e) {
      _reposState = _reposState.copyWith(
        isLoading: false,
        error: 'Load repos failed: $e',
      );
      notifyListeners();
    }
  }

  /// 加载模板列表
  Future<void> loadTemplates() async {
    _templatesState = _templatesState.copyWith(
      isLoading: true,
      clearError: true,
    );
    notifyListeners();

    try {
      await _ensureService();
      final templates = await _service!.listTemplates();
      _data = _data.copyWith(templates: templates);
      _templatesState = _templatesState.copyWith(
        isLoading: false,
        clearError: true,
      );
      notifyListeners();
    } catch (e) {
      _templatesState = _templatesState.copyWith(
        isLoading: false,
        error: 'Load templates failed: $e',
      );
      notifyListeners();
    }
  }
}
