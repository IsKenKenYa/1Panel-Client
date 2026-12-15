part of 'monitoring_provider.dart';

extension MonitoringProviderLoad on MonitoringProvider {
  String _normalizeMonitorOption(String? value, List<String> options) {
    if (options.isEmpty) {
      return 'all';
    }
    if (value != null && value.isNotEmpty && options.contains(value)) {
      return value;
    }

    for (final option in options) {
      if (option != 'all') {
        return option;
      }
    }
    return options.first;
  }

  bool _isCurrent(int revision) => !isDisposed && revision == _queryRevision;

  void _invalidateQuery() {
    _queryRevision++;
    _historyCancellation.cancel();
    _historyCancellation = CancelToken();
  }

  Future<void> _loadMonitorOptionsIfNeeded(int revision) async {
    if (_optionsLoaded) return;
    final (settings, ioOptions, networkOptions) = await (
      _service.getSetting(),
      _service.getIOOptions(),
      _service.getNetworkOptions(),
    ).wait;
    if (!_isCurrent(revision)) return;
    _optionsLoaded = settings != null;
    final safeIoOptions = ioOptions.isEmpty ? const ['all'] : ioOptions;
    final safeNetworkOptions =
        networkOptions.isEmpty ? const ['all'] : networkOptions;

    _data = _data.copyWith(
      settings: settings,
      ioOptions: safeIoOptions,
      networkOptions: safeNetworkOptions,
      selectedIO: _normalizeMonitorOption(
        _selectedIO ?? settings?.defaultIO,
        safeIoOptions,
      ),
      selectedNetwork: _normalizeMonitorOption(
        _selectedNetwork ?? settings?.defaultNetwork,
        safeNetworkOptions,
      ),
    );
  }

  Future<void> selectIOOption(String value) async {
    if (value == _data.selectedIO) {
      return;
    }
    _rawTimeSeries['io']!.clear();
    _selectedIO = value;
    _invalidateQuery();
    _lastFetchTime = null;
    _cacheLoaded = false;
    _data = _data.copyWith(
        selectedIO: value, ioTimeSeries: MonitorTimeSeries.empty('disk'));
    notifyListeners();
    await refreshByPolicy();
  }

  Future<void> selectNetworkOption(String value) async {
    if (value == _data.selectedNetwork) {
      return;
    }
    _rawTimeSeries['network']!.clear();
    _selectedNetwork = value;
    _invalidateQuery();
    _lastFetchTime = null;
    _cacheLoaded = false;
    _data = _data.copyWith(
        selectedNetwork: value,
        networkTimeSeries: MonitorTimeSeries.empty('networkIn'));
    notifyListeners();
    await refreshByPolicy();
  }

  void _recordError(
    String action,
    Object error, {
    StackTrace? stackTrace,
  }) {
    final message = ErrorMessageUtils.normalize(error);
    if (_reportedErrors[action] != message) {
      _reportedErrors[action] = message;
      appLogger.eWithPackage(_monitoringProviderPackage, '$action failed',
          error: error, stackTrace: stackTrace);
    }
    _data = _data.copyWith(
      isLoading: false,
      isRefreshing: false,
      error: _pollError ?? message,
    );
    notifyListeners();
  }

  void _initConnectivity() {
    _connectivitySubscription =
        Connectivity().onConnectivityChanged.listen((results) {
      final connected =
          results.any((result) => result != ConnectivityResult.none);
      final restored = connected && _online == false;
      _online = connected;
      if (restored && _pageVisible && _autoRefreshEnabled) {
        appLogger.iWithPackage(
          _monitoringProviderPackage,
          'Network restored, reloading monitoring data',
        );
        // 网络恢复，尝试重新加载数据并补全缺口
        unawaited(refreshByPolicy(silent: true));
      }
    });
  }

  void setPageVisible(Object page, bool visible) {
    if (isDisposed) return;
    final wasVisible = _pageVisible;
    if (visible) {
      _visiblePages.add(page);
    } else {
      _visiblePages.remove(page);
    }
    if (_pageVisible == wasVisible) return;
    _stopTimer();
    if (!_pageVisible) {
      _connectivitySubscription?.cancel();
      _online = null;
      _invalidateQuery();
      _data = _data.copyWith(
        isLoading: false,
        isRefreshing: false,
        error: _data.error,
      );
      return;
    }
    if (!_opened) {
      _opened = true;
      _autoRefreshEnabled = true;
    }
    _initConnectivity();
    if (_autoRefreshEnabled) _startTimer();
    final lastFetch = _lastFetchTime;
    if (lastFetch == null ||
        (_autoRefreshEnabled &&
            _customEndTime == null &&
            DateTime.now().difference(lastFetch) >= _refreshInterval)) {
      unawaited(refreshByPolicy(silent: _data.lastUpdated != null));
    } else if (_autoRefreshEnabled &&
        _online == true &&
        _lastGpuRefreshAt == null) {
      unawaited(_refreshGpuInfoByPolicy());
    }
  }

  void _clearRawData() {
    for (var key in _rawTimeSeries.keys) {
      _rawTimeSeries[key]!.clear();
    }
  }

  Future<void> _saveToStorage(
    Map<String, MonitorTimeSeries> data,
    int revision,
  ) async {
    for (var entry in data.entries) {
      if (!_isCurrent(revision)) return;
      if (entry.value.data.isEmpty) continue;
      await _dataSource.savePoints(_storageKey(entry.key), entry.value.data);
    }
  }

  String _storageKey(String metric) {
    final device = switch (metric) {
      'io' => _data.selectedIO,
      'network' => _data.selectedNetwork,
      _ => null,
    };
    return device == null
        ? metric
        : '$metric-${base64.encode(utf8.encode(device))}';
  }

  Future<void> _loadFromStorage(DateTime now, int revision) async {
    final start = _customStartTime ?? now.subtract(_timeRange);
    final end = _customEndTime ?? now;

    for (var key in _rawTimeSeries.keys) {
      final points = await _dataSource.getPoints(_storageKey(key), start, end);
      if (!_isCurrent(revision)) return;
      if (points.isNotEmpty) {
        _rawTimeSeries[key] = points;
      }
    }
  }

  /// 加载所有监控数据
  Future<void> load({bool silent = false}) async {
    final revision = _queryRevision;
    if (!silent) {
      _data = _data.copyWith(isLoading: true, error: null);
      notifyListeners();
    } else {
      _data = _data.copyWith(isRefreshing: true, error: _data.error);
    }

    try {
      var online = _pageVisible ? _online : null;
      if (online == null) {
        final connectivity = await Connectivity().checkConnectivity();
        if (!_isCurrent(revision)) return;
        online = (_pageVisible ? _online : null) ??
            connectivity.any((value) => value != ConnectivityResult.none);
        _online = online;
      }
      if (!_isCurrent(revision)) return;
      if (online) await _loadMonitorOptionsIfNeeded(revision);
      if (!_isCurrent(revision)) return;

      final now = DateTime.now();
      final start =
          _customStartTime ?? _lastFetchTime ?? now.subtract(_timeRange);
      final initial = !_cacheLoaded;
      if (initial) {
        _clearRawData();
        await _loadFromStorage(now, revision);
        if (!_isCurrent(revision)) return;
        _cacheLoaded = true;
      }

      if (!online) {
        _updateDisplayData(now: now, changed: initial ? null : const {});
        return;
      }

      final result = await _service.getMonitorData(
        cancelToken: _historyCancellation,
        io: _data.selectedIO,
        network: _data.selectedNetwork,
        duration: _timeRange,
        startTime: start,
        endTime: _customEndTime ?? now,
      );
      if (!_isCurrent(revision)) return;
      await _saveToStorage(result.timeSeries, revision);
      if (!_isCurrent(revision)) return;
      final changed = <String>{};
      for (final entry in _rawTimeSeries.entries) {
        final points = result.timeSeries[entry.key]?.data;
        if (points != null && mergeMonitorPoints(entry.value, points)) {
          changed.add(entry.key);
        }
      }
      _reportedErrors.remove('加载监控数据');
      _lastFetchTime = now;
      _updateDisplayData(
          currentMetrics: result.current, changed: initial ? null : changed);
    } catch (e, stackTrace) {
      if (!_isCurrent(revision)) return;
      if (!_data.hasData &&
          _lastFetchTime == null &&
          _rawTimeSeries.values.any((points) => points.isNotEmpty)) {
        _updateDisplayData();
      }
      _recordError('加载监控数据', e, stackTrace: stackTrace);
    }
  }

  void _updateDisplayData(
      {MonitorMetricsSnapshot? currentMetrics,
      DateTime? now,
      Set<String>? changed}) {
    now ??= DateTime.now();
    final start = _customStartTime ?? now.subtract(_timeRange);
    final end = _customEndTime ?? now;
    MonitorTimeSeries project(
        String key, String name, MonitorTimeSeries? previous) {
      final points = _rawTimeSeries[key]!;
      final expired = points.isNotEmpty && points.first.time.isBefore(start);
      final previousEnd = _customEndTime ?? _data.lastUpdated;
      final hadFutureSamples = points.isNotEmpty &&
          previousEnd != null &&
          points.last.time.isAfter(previousEnd);
      if (previous != null &&
          changed != null &&
          !changed.contains(key) &&
          !expired &&
          !hadFutureSamples) {
        return previous;
      }
      if (expired) {
        final first = points.indexWhere((point) => !point.time.isBefore(start));
        points.removeRange(0, first < 0 ? points.length : first);
      }
      final visible = points.isEmpty || !points.last.time.isAfter(end)
          ? points
          : points.takeWhile((point) => !point.time.isAfter(end)).toList();
      return MonitorTimeSeries.fromPoints(name, visible,
          limit: _maxDataPoints == 1000 ? null : _maxDataPoints);
    }

    _data = _data.copyWith(
      currentMetrics: currentMetrics,
      cpuTimeSeries: project('cpu', 'cpu', _data.cpuTimeSeries),
      memoryTimeSeries: project('memory', 'memory', _data.memoryTimeSeries),
      loadTimeSeries: project('load', 'load', _data.loadTimeSeries),
      ioTimeSeries: project('io', 'disk', _data.ioTimeSeries),
      networkTimeSeries:
          project('network', 'networkIn', _data.networkTimeSeries),
      isLoading: false,
      isRefreshing: false,
      error: _pollError,
      lastUpdated: now,
    );

    notifyListeners();
  }

  /// 刷新数据
  Future<void> refresh() => refreshByPolicy();

  /// 按策略刷新（主监控 + 可选GPU）
  Future<void> refreshByPolicy({bool silent = true}) {
    if (isDisposed) return Future.value();
    final revision = _queryRevision;
    final active = _polling;
    if (active != null && active.revision == revision) return active.completion;

    final completion = Future<void>.microtask(() async {
      try {
        if (!_isCurrent(revision)) return;
        await load(silent: silent);
        if (_isCurrent(revision) && (!_opened || _pageVisible)) {
          await _refreshGpuInfoByPolicy();
        }
      } finally {
        if (_polling?.revision == revision) _polling = null;
      }
    });
    _polling = (revision: revision, completion: completion);
    return completion;
  }

  /// 清除错误
  void clearError() {
    _data = _data.copyWith(error: null);
    notifyListeners();
  }

  /// 加载GPU信息
  Future<void> loadGPUInfo() async {
    final revision = _queryRevision;
    try {
      final gpuInfo = await _service.getGPUInfo();
      if (!_isCurrent(revision) ||
          !_gpuAutoRefreshEnabled ||
          (_opened && !_pageVisible)) {
        return;
      }
      _reportedErrors.remove('加载GPU信息');
      if (listEquals(gpuInfo, _data.gpuInfo) && _data.error == _pollError) {
        return;
      }
      _data = _data.copyWith(gpuInfo: gpuInfo, error: _pollError);
      notifyListeners();
    } catch (e, stackTrace) {
      if (_isCurrent(revision) && _gpuAutoRefreshEnabled) {
        _recordError('加载GPU信息', e, stackTrace: stackTrace);
      }
    }
  }
}
