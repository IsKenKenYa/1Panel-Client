import 'package:flutter/foundation.dart';
import 'package:onepanel_client/core/network/network_exceptions.dart';
import 'package:onepanel_client/core/presentation/safe_change_notifier.dart';
import 'package:onepanel_client/core/services/logger/logger_service.dart';
import '../../data/models/container_models.dart';
import '../../data/models/container_extension_models.dart';
import 'package:onepanel_client/core/services/containers/container_service.dart';

part 'containers_provider_load_part.dart';
part 'containers_provider_actions_part.dart';

/// 容器统计数据
class ContainersOverviewStats {
  final int total;
  final int running;
  final int stopped;
  final int paused;

  // Compose 统计
  final int composeTotal;
  final int composeRunning;

  // 全局资源占用（来自 /containers/list/stats 聚合）
  final double totalCpuPercent;
  final double totalMemoryPercent;
  final int totalMemoryUsageBytes;

  const ContainersOverviewStats({
    this.total = 0,
    this.running = 0,
    this.stopped = 0,
    this.paused = 0,
    this.composeTotal = 0,
    this.composeRunning = 0,
    this.totalCpuPercent = 0.0,
    this.totalMemoryPercent = 0.0,
    this.totalMemoryUsageBytes = 0,
  });

  ContainersOverviewStats copyWith({
    int? total,
    int? running,
    int? stopped,
    int? paused,
    int? composeTotal,
    int? composeRunning,
    double? totalCpuPercent,
    double? totalMemoryPercent,
    int? totalMemoryUsageBytes,
  }) {
    return ContainersOverviewStats(
      total: total ?? this.total,
      running: running ?? this.running,
      stopped: stopped ?? this.stopped,
      paused: paused ?? this.paused,
      composeTotal: composeTotal ?? this.composeTotal,
      composeRunning: composeRunning ?? this.composeRunning,
      totalCpuPercent: totalCpuPercent ?? this.totalCpuPercent,
      totalMemoryPercent: totalMemoryPercent ?? this.totalMemoryPercent,
      totalMemoryUsageBytes: totalMemoryUsageBytes ?? this.totalMemoryUsageBytes,
    );
  }
}

/// 镜像统计数据
class ImageStats {
  final int total;
  final int used;
  final int unused;

  const ImageStats({
    this.total = 0,
    this.used = 0,
    this.unused = 0,
  });
}

class SectionLoadState {
  final bool isLoading;
  final String? error;

  const SectionLoadState({
    this.isLoading = false,
    this.error,
  });

  SectionLoadState copyWith({
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return SectionLoadState(
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// 容器数据状态
class ContainersData {
  final List<ContainerInfo> containers;
  final List<ContainerImage> images;
  final List<ContainerRepo> repos;
  final List<ContainerTemplate> templates;
  final String daemonJson;
  final ContainerStatus? status;
  final ContainersOverviewStats containerStats;
  final ImageStats imageStats;
  final bool isLoading;
  final String? error;
  final DateTime? lastUpdated;

  const ContainersData({
    this.containers = const [],
    this.images = const [],
    this.repos = const [],
    this.templates = const [],
    this.daemonJson = '',
    this.status,
    this.containerStats = const ContainersOverviewStats(),
    this.imageStats = const ImageStats(),
    this.isLoading = false,
    this.error,
    this.lastUpdated,
  });

  ContainersData copyWith({
    List<ContainerInfo>? containers,
    List<ContainerImage>? images,
    List<ContainerRepo>? repos,
    List<ContainerTemplate>? templates,
    String? daemonJson,
    ContainerStatus? status,
    ContainersOverviewStats? containerStats,
    ImageStats? imageStats,
    bool? isLoading,
    String? error,
    DateTime? lastUpdated,
  }) {
    return ContainersData(
      containers: containers ?? this.containers,
      images: images ?? this.images,
      repos: repos ?? this.repos,
      templates: templates ?? this.templates,
      daemonJson: daemonJson ?? this.daemonJson,
      status: status ?? this.status,
      containerStats: containerStats ?? this.containerStats,
      imageStats: imageStats ?? this.imageStats,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}

/// 容器管理状态管理器
class ContainersProvider extends ChangeNotifier with SafeChangeNotifier {
  ContainersProvider({ContainerService? service}) : _service = service;

  ContainerService? _service;

  ContainersData _data = const ContainersData();
  SectionLoadState _overviewState = const SectionLoadState();
  SectionLoadState _containersState = const SectionLoadState();
  SectionLoadState _reposState = const SectionLoadState();
  SectionLoadState _templatesState = const SectionLoadState();
  SectionLoadState _configState = const SectionLoadState();
  SectionLoadState _imagesState = const SectionLoadState();

  ContainersData get data => _data;
  SectionLoadState get overviewState => _overviewState;
  SectionLoadState get containersState => _containersState;
  SectionLoadState get reposState => _reposState;
  SectionLoadState get templatesState => _templatesState;
  SectionLoadState get configState => _configState;
  SectionLoadState get imagesState => _imagesState;

  Future<void> _ensureService() async {
    _service ??= ContainerService();
  }

  Future<void> onServerChanged() async {
    await _ensureService();
    _service!.resetForServerChange();
    _data = const ContainersData();
    _overviewState = const SectionLoadState();
    _containersState = const SectionLoadState();
    _reposState = const SectionLoadState();
    _templatesState = const SectionLoadState();
    _configState = const SectionLoadState();
    _imagesState = const SectionLoadState();
    notifyListeners();
    await loadAll();
  }

  /// 刷新数据
  Future<void> refresh() async {
    await loadAll(forceRefresh: true);
  }

  /// 清除错误
  void clearError() {
    _data = _data.copyWith(error: null);
    _overviewState = _overviewState.copyWith(clearError: true);
    _containersState = _containersState.copyWith(clearError: true);
    _reposState = _reposState.copyWith(clearError: true);
    _templatesState = _templatesState.copyWith(clearError: true);
    _configState = _configState.copyWith(clearError: true);
    _imagesState = _imagesState.copyWith(clearError: true);
    notifyListeners();
  }
}
