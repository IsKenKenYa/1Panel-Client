class ServerMetricsSnapshot {
  const ServerMetricsSnapshot({
    this.cpuPercent,
    this.memoryPercent,
    this.diskPercent,
    this.load,
    this.loadPercent,
    this.cpuCores,
    this.memoryUsedBytes,
    this.memoryTotalBytes,
    this.diskUsedBytes,
    this.diskTotalBytes,
    this.diskMountPath,
    this.uptimeSeconds,
    this.netBytesSent,
    this.netBytesRecv,
    this.containersTotal,
    this.containersRunning,
    this.containersStopped,
    this.imagesCount,
    this.containerCpuPercent,
    this.containerMemoryUsedBytes,
    this.containerMemoryLimitBytes,
    this.engineVersion,
    this.panelVersion,
    this.isReachable,
    this.latencyMs,
  });

  final double? cpuPercent;
  final double? memoryPercent;
  final double? diskPercent;
  final double? load;
  final double? loadPercent;
  final int? cpuCores;
  final int? memoryUsedBytes;
  final int? memoryTotalBytes;
  final int? diskUsedBytes;
  final int? diskTotalBytes;
  final String? diskMountPath;
  final int? uptimeSeconds;
  final int? netBytesSent;
  final int? netBytesRecv;

  /// 容器管理面板（如 DPanel）专有的 Docker 引擎与容器摘要。
  final int? containersTotal;
  final int? containersRunning;
  final int? containersStopped;
  final int? imagesCount;
  final double? containerCpuPercent;
  final int? containerMemoryUsedBytes;
  final int? containerMemoryLimitBytes;
  final String? engineVersion;
  final String? panelVersion;

  /// 面板是否可达，null 表示尚无探测结果。
  final bool? isReachable;

  /// 健康探测往返耗时（毫秒）；探测失败时为 null。
  final int? latencyMs;

  bool get hasLatency => latencyMs != null;

  bool get hasDockerSummary =>
      containersTotal != null ||
      containersRunning != null ||
      imagesCount != null ||
      engineVersion != null;

  bool get hasAnyMetrics =>
      cpuPercent != null ||
      memoryPercent != null ||
      diskPercent != null ||
      load != null ||
      loadPercent != null ||
      hasDockerSummary;

  @override
  bool operator ==(Object other) =>
      other is ServerMetricsSnapshot &&
      cpuPercent == other.cpuPercent &&
      memoryPercent == other.memoryPercent &&
      diskPercent == other.diskPercent &&
      load == other.load &&
      loadPercent == other.loadPercent &&
      cpuCores == other.cpuCores &&
      memoryUsedBytes == other.memoryUsedBytes &&
      memoryTotalBytes == other.memoryTotalBytes &&
      diskUsedBytes == other.diskUsedBytes &&
      diskTotalBytes == other.diskTotalBytes &&
      diskMountPath == other.diskMountPath &&
      uptimeSeconds == other.uptimeSeconds &&
      netBytesSent == other.netBytesSent &&
      netBytesRecv == other.netBytesRecv &&
      containersTotal == other.containersTotal &&
      containersRunning == other.containersRunning &&
      containersStopped == other.containersStopped &&
      imagesCount == other.imagesCount &&
      containerCpuPercent == other.containerCpuPercent &&
      containerMemoryUsedBytes == other.containerMemoryUsedBytes &&
      containerMemoryLimitBytes == other.containerMemoryLimitBytes &&
      engineVersion == other.engineVersion &&
      panelVersion == other.panelVersion &&
      isReachable == other.isReachable &&
      latencyMs == other.latencyMs;

  @override
  int get hashCode => Object.hashAll([
    cpuPercent,
    memoryPercent,
    diskPercent,
    load,
    loadPercent,
    cpuCores,
    memoryUsedBytes,
    memoryTotalBytes,
    diskUsedBytes,
    diskTotalBytes,
    diskMountPath,
    uptimeSeconds,
    netBytesSent,
    netBytesRecv,
    containersTotal,
    containersRunning,
    containersStopped,
    imagesCount,
    containerCpuPercent,
    containerMemoryUsedBytes,
    containerMemoryLimitBytes,
    engineVersion,
    panelVersion,
    isReachable,
    latencyMs,
  ]);

  ServerMetricsSnapshot copyWith({
    double? cpuPercent,
    double? memoryPercent,
    double? diskPercent,
    double? load,
    double? loadPercent,
    int? cpuCores,
    int? memoryUsedBytes,
    int? memoryTotalBytes,
    int? diskUsedBytes,
    int? diskTotalBytes,
    String? diskMountPath,
    int? uptimeSeconds,
    int? netBytesSent,
    int? netBytesRecv,
    int? containersTotal,
    int? containersRunning,
    int? containersStopped,
    int? imagesCount,
    double? containerCpuPercent,
    int? containerMemoryUsedBytes,
    int? containerMemoryLimitBytes,
    String? engineVersion,
    String? panelVersion,
    bool? isReachable,
    int? latencyMs,
  }) {
    return ServerMetricsSnapshot(
      cpuPercent: cpuPercent ?? this.cpuPercent,
      memoryPercent: memoryPercent ?? this.memoryPercent,
      diskPercent: diskPercent ?? this.diskPercent,
      load: load ?? this.load,
      loadPercent: loadPercent ?? this.loadPercent,
      cpuCores: cpuCores ?? this.cpuCores,
      memoryUsedBytes: memoryUsedBytes ?? this.memoryUsedBytes,
      memoryTotalBytes: memoryTotalBytes ?? this.memoryTotalBytes,
      diskUsedBytes: diskUsedBytes ?? this.diskUsedBytes,
      diskTotalBytes: diskTotalBytes ?? this.diskTotalBytes,
      diskMountPath: diskMountPath ?? this.diskMountPath,
      uptimeSeconds: uptimeSeconds ?? this.uptimeSeconds,
      netBytesSent: netBytesSent ?? this.netBytesSent,
      netBytesRecv: netBytesRecv ?? this.netBytesRecv,
      containersTotal: containersTotal ?? this.containersTotal,
      containersRunning: containersRunning ?? this.containersRunning,
      containersStopped: containersStopped ?? this.containersStopped,
      imagesCount: imagesCount ?? this.imagesCount,
      containerCpuPercent: containerCpuPercent ?? this.containerCpuPercent,
      containerMemoryUsedBytes:
          containerMemoryUsedBytes ?? this.containerMemoryUsedBytes,
      containerMemoryLimitBytes:
          containerMemoryLimitBytes ?? this.containerMemoryLimitBytes,
      engineVersion: engineVersion ?? this.engineVersion,
      panelVersion: panelVersion ?? this.panelVersion,
      isReachable: isReachable ?? this.isReachable,
      latencyMs: latencyMs ?? this.latencyMs,
    );
  }
}
