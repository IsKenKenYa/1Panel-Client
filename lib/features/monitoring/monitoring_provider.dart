import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:onepanel_client/core/config/api_config.dart';
import 'package:onepanel_client/core/presentation/safe_change_notifier.dart';
import 'package:onepanel_client/core/utils/error_message_utils.dart';
import '../../data/models/monitoring_runtime_models.dart';
import '../../data/models/monitor_models.dart';
import '../../core/services/monitoring/monitoring_service.dart';
import 'data/datasources/monitor_local_datasource.dart';
import '../../core/services/logger/logger_service.dart';

part 'monitoring_provider_load_part.dart';
part 'monitoring_provider_settings_part.dart';

const String _monitoringProviderPackage =
    'features.monitoring.monitoring_provider';

/// 监控数据状态
class MonitoringData {
  final bool isLoading;
  final bool isRefreshing;
  final String? error;
  final MonitorMetricsSnapshot? currentMetrics;
  final MonitorTimeSeries? cpuTimeSeries;
  final MonitorTimeSeries? memoryTimeSeries;
  final MonitorTimeSeries? loadTimeSeries;
  final MonitorTimeSeries? ioTimeSeries;
  final MonitorTimeSeries? networkTimeSeries;
  final List<MonitorGpuInfo> gpuInfo;
  final MonitorSetting? settings;
  final List<String> ioOptions;
  final List<String> networkOptions;
  final String selectedIO;
  final String selectedNetwork;
  final DateTime? lastUpdated;

  bool get hasData =>
      currentMetrics?.hasData == true ||
      cpuTimeSeries?.data.isNotEmpty == true ||
      memoryTimeSeries?.data.isNotEmpty == true ||
      loadTimeSeries?.data.isNotEmpty == true ||
      ioTimeSeries?.data.isNotEmpty == true ||
      networkTimeSeries?.data.isNotEmpty == true ||
      gpuInfo.isNotEmpty;

  const MonitoringData({
    this.isLoading = false,
    this.isRefreshing = false,
    this.error,
    this.currentMetrics,
    this.cpuTimeSeries,
    this.memoryTimeSeries,
    this.loadTimeSeries,
    this.ioTimeSeries,
    this.networkTimeSeries,
    this.gpuInfo = const [],
    this.settings,
    this.ioOptions = const ['all'],
    this.networkOptions = const ['all'],
    this.selectedIO = 'all',
    this.selectedNetwork = 'all',
    this.lastUpdated,
  });

  MonitoringData copyWith({
    bool? isLoading,
    bool? isRefreshing,
    String? error,
    MonitorMetricsSnapshot? currentMetrics,
    MonitorTimeSeries? cpuTimeSeries,
    MonitorTimeSeries? memoryTimeSeries,
    MonitorTimeSeries? loadTimeSeries,
    MonitorTimeSeries? ioTimeSeries,
    MonitorTimeSeries? networkTimeSeries,
    List<MonitorGpuInfo>? gpuInfo,
    MonitorSetting? settings,
    List<String>? ioOptions,
    List<String>? networkOptions,
    String? selectedIO,
    String? selectedNetwork,
    DateTime? lastUpdated,
  }) {
    return MonitoringData(
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      error: error,
      currentMetrics: currentMetrics ?? this.currentMetrics,
      cpuTimeSeries: cpuTimeSeries ?? this.cpuTimeSeries,
      memoryTimeSeries: memoryTimeSeries ?? this.memoryTimeSeries,
      loadTimeSeries: loadTimeSeries ?? this.loadTimeSeries,
      ioTimeSeries: ioTimeSeries ?? this.ioTimeSeries,
      networkTimeSeries: networkTimeSeries ?? this.networkTimeSeries,
      gpuInfo: gpuInfo ?? this.gpuInfo,
      settings: settings ?? this.settings,
      ioOptions: ioOptions ?? this.ioOptions,
      networkOptions: networkOptions ?? this.networkOptions,
      selectedIO: selectedIO ?? this.selectedIO,
      selectedNetwork: selectedNetwork ?? this.selectedNetwork,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}

/// 监控数据Provider
///
/// 用于MonitoringPage的状态管理
/// 实现了增量拉取和生命周期感知
class MonitoringProvider extends ChangeNotifier with SafeChangeNotifier {
  MonitoringProvider({
    ApiConfig? server,
    MonitoringService? service,
    MonitorLocalDataSource? dataSource,
  })  : _service = service ??
            (server == null
                ? MonitoringService()
                : MonitoringService.forServer(server)),
        _dataSource = dataSource ?? MonitorLocalDataSource(server: server);

  MonitoringProvider.forSettings(ApiConfig server)
      : _service = MonitoringService.forServer(server, requireSettings: true),
        _dataSource = MonitorLocalDataSource(server: server);

  final MonitoringService _service;
  final MonitorLocalDataSource _dataSource;
  Timer? _refreshTimer;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  MonitoringData _data = const MonitoringData();

  // 自动刷新设置
  Duration _refreshInterval = const Duration(seconds: 5);
  bool _autoRefreshEnabled = false;
  Duration _gpuRefreshInterval = const Duration(seconds: 30);
  bool _gpuAutoRefreshEnabled = true;
  DateTime? _lastGpuRefreshAt;
  int _maxDataPoints = 1000; // 默认增加点数，支持更平滑的曲线
  int _queryRevision = 0;
  CancelToken _historyCancellation = CancelToken();
  ({int revision, Future<void> completion})? _polling;
  final _visiblePages = <Object>{};
  bool get _pageVisible => _visiblePages.isNotEmpty;
  bool? _online;
  bool _opened = false;
  bool _optionsLoaded = false;
  String? _selectedIO;
  String? _selectedNetwork;

  // 时间范围设置
  Duration _timeRange = const Duration(hours: 1);
  DateTime? _customStartTime;
  DateTime? _customEndTime;

  // 增量更新状态
  DateTime? _lastFetchTime;
  bool _cacheLoaded = false;
  final _reportedErrors = <String, String>{};
  String? get _pollError =>
      _reportedErrors['加载监控数据'] ?? _reportedErrors['加载GPU信息'];
  final Map<String, List<MonitorDataPoint>> _rawTimeSeries = {
    'cpu': [],
    'memory': [],
    'load': [],
    'io': [],
    'network': [],
  };

  MonitoringData get data => _data;
  Duration get refreshInterval => _refreshInterval;
  bool get autoRefreshEnabled => _autoRefreshEnabled;
  Duration get gpuRefreshInterval => _gpuRefreshInterval;
  bool get gpuAutoRefreshEnabled => _gpuAutoRefreshEnabled;
  int get maxDataPoints => _maxDataPoints;
  Duration get timeRange => _timeRange;
  DateTime? get customStartTime => _customStartTime;
  DateTime? get customEndTime => _customEndTime;

  @override
  void dispose() {
    _stopTimer();
    _historyCancellation.cancel();
    _connectivitySubscription?.cancel();
    super.dispose();
  }
}
