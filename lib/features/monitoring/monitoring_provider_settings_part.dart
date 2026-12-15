part of 'monitoring_provider.dart';

extension MonitoringProviderSettings on MonitoringProvider {
  void invalidateMonitorSettings() {
    if (isDisposed) return;
    _invalidateQuery();
    _optionsLoaded = false;
    _lastFetchTime = null;
    _cacheLoaded = false;
    if (_pageVisible) unawaited(refreshByPolicy());
  }

  /// 设置刷新间隔
  void setRefreshInterval(Duration interval) {
    _refreshInterval = interval;
    if (_autoRefreshEnabled && _pageVisible) {
      _startTimer();
    }
    notifyListeners();
  }

  /// 设置GPU自动刷新开关
  void setGpuAutoRefreshEnabled(bool enabled) {
    _gpuAutoRefreshEnabled = enabled;
    if (enabled) {
      _lastGpuRefreshAt = null;
      if (_pageVisible) unawaited(_refreshGpuInfoByPolicy());
    }
    notifyListeners();
  }

  /// 设置GPU自动刷新间隔
  void setGpuRefreshInterval(Duration interval) {
    if (interval <= Duration.zero) {
      return;
    }
    _gpuRefreshInterval = interval;
    notifyListeners();
  }

  /// 原子更新GPU刷新策略
  void updateGpuRefreshPolicy({
    required bool enabled,
    required Duration interval,
  }) {
    if (interval > Duration.zero) {
      _gpuRefreshInterval = interval;
    }
    _gpuAutoRefreshEnabled = enabled;
    if (enabled) {
      _lastGpuRefreshAt = null;
      if (_pageVisible) unawaited(_refreshGpuInfoByPolicy());
    }
    notifyListeners();
  }

  /// 设置最大数据点数量
  void setMaxDataPoints(int count) {
    if (count < 2) throw RangeError.range(count, 2, null);
    if (_maxDataPoints == count) return;
    _maxDataPoints = count;
    // 触发UI刷新，使用新的点数限制重新过滤数据
    _updateDisplayData();
  }

  /// 设置时间范围
  void setTimeRange(Duration range) {
    _invalidateQuery();
    _timeRange = range;
    _customStartTime = null;
    _customEndTime = null;
    // 时间范围变更，重置增量状态，重新全量拉取
    _lastFetchTime = null;
    _cacheLoaded = false;
    _clearRawData();
    if (_pageVisible && _autoRefreshEnabled) _startTimer();
    if (_pageVisible) unawaited(refreshByPolicy(silent: false));
    notifyListeners();
  }

  /// 设置自定义时间范围
  void setCustomTimeRange(DateTime startTime, DateTime endTime) {
    _invalidateQuery();
    _stopTimer();
    _customStartTime = startTime;
    _customEndTime = endTime;
    _timeRange = endTime.difference(startTime);
    _lastFetchTime = null;
    _cacheLoaded = false;
    _clearRawData();
    if (_pageVisible) unawaited(refreshByPolicy(silent: false));
    notifyListeners();
  }

  /// 启用/禁用自动刷新
  void toggleAutoRefresh(bool enabled) {
    _autoRefreshEnabled = enabled;
    if (enabled && _pageVisible) {
      _startTimer();
      unawaited(refreshByPolicy(silent: true));
    } else {
      _stopTimer();
    }
    notifyListeners();
  }

  void _startTimer() {
    _stopTimer();
    if (_customEndTime != null) return;
    appLogger.dWithPackage(
      _monitoringProviderPackage,
      'Auto refresh started: ${_refreshInterval.inSeconds}s',
    );
    _refreshTimer = Timer.periodic(_refreshInterval, (_) {
      unawaited(refreshByPolicy(silent: true));
    });
  }

  Future<void> _refreshGpuInfoByPolicy() async {
    if (!_gpuAutoRefreshEnabled || _online != true) {
      return;
    }
    final now = DateTime.now();
    final lastRefreshAt = _lastGpuRefreshAt;
    if (lastRefreshAt != null &&
        now.difference(lastRefreshAt) < _gpuRefreshInterval) {
      return;
    }
    _lastGpuRefreshAt = now;
    await loadGPUInfo();
  }

  void _stopTimer() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
  }

  /// 加载监控设置
  Future<bool> loadSettings({bool reloadDevices = true}) async {
    try {
      final (settings, ioOptions, networkOptions) = await (
        _service.getSetting(),
        reloadDevices ? _service.getIOOptions() : Future.value(_data.ioOptions),
        reloadDevices
            ? _service.getNetworkOptions()
            : Future.value(_data.networkOptions),
      ).wait;
      if (settings == null || settings.enabled == null) {
        throw const FormatException('Missing monitor settings');
      }
      _data = _data.copyWith(
        settings: settings,
        ioOptions: ioOptions,
        networkOptions: networkOptions,
        selectedIO: _normalizeMonitorOption(settings.defaultIO, ioOptions),
        selectedNetwork: _normalizeMonitorOption(
          settings.defaultNetwork,
          networkOptions,
        ),
      );
      notifyListeners();
      return true;
    } catch (e, stackTrace) {
      _recordError('加载监控设置', e, stackTrace: stackTrace);
      return false;
    }
  }

  /// 更新监控设置
  Future<bool> updateSettings({
    int? interval,
    int? retention,
    bool? enabled,
    String? defaultIO,
    String? defaultNetwork,
  }) async {
    try {
      return await _service.updateSetting(
        interval: interval,
        retention: retention,
        enabled: enabled,
        defaultIO: defaultIO,
        defaultNetwork: defaultNetwork,
      );
    } catch (e, stackTrace) {
      _recordError('更新监控设置', e, stackTrace: stackTrace);
      return false;
    }
  }

  /// 清理监控数据
  Future<bool> cleanData() async {
    try {
      return await _service.cleanData();
    } catch (e, stackTrace) {
      _recordError('清理监控数据', e, stackTrace: stackTrace);
      return false;
    }
  }
}
