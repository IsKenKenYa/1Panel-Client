import 'package:onepanel_client/core/utils/format_utils.dart';
import 'package:onepanel_client/data/models/common_models.dart';
import 'package:onepanel_client/data/models/dashboard_models.dart';
import 'package:onepanel_client/data/models/monitor_models.dart';
import 'package:onepanel_client/data/repositories/dashboard_repository.dart';
import 'package:onepanel_client/features/dashboard/models/dashboard_view_models.dart';

class DashboardService {
  DashboardService({DashboardRepository? repository})
      : _repository = repository ?? DashboardRepository();

  final DashboardRepository _repository;

  static const int _maxSpeedHistoryPoints = 24;

  Future<DashboardData> loadDashboardData({bool forceRefresh = false}) async {
    final baseData =
        await _repository.getDashboardBase(forceRefresh: forceRefresh);
    return _snapshotData(
      MonitorMetricsSnapshot.fromDashboard(
        baseData['currentInfo'] as Map<String, dynamic>? ?? const {},
      ),
      systemInfo: SystemInfo(
        hostname: baseData['hostname'] as String?,
        os: baseData['os'] as String?,
        platform: baseData['platform'] as String?,
        platformVersion: baseData['platformVersion'] as String?,
        kernelVersion: baseData['kernelVersion'] as String?,
        cpuCores: baseData['cpuCores'] as int?,
      ),
      metrics: DashboardMetrics.fromJson(baseData),
    );
  }

  Future<DashboardData> loadLiveData(DashboardData previous) async {
    return _snapshotData(
      await _repository.getCurrentSnapshot(),
      systemInfo: previous.systemInfo,
      metrics: previous.metrics,
      previous: previous,
    );
  }

  DashboardData _snapshotData(
    MonitorMetricsSnapshot snapshot, {
    required SystemInfo? systemInfo,
    required DashboardMetrics? metrics,
    DashboardData? previous,
  }) {
    final memoryPercent = snapshot.memoryPercent;
    final memoryUsed = snapshot.memoryUsed;
    final memoryTotal = snapshot.memoryTotal;
    final disk =
        snapshot.diskData.where((d) => d.path == '/').firstOrNull ??
        snapshot.diskData.firstOrNull;
    final uptime = snapshot.uptime;
    final now = snapshot.timestamp;
    final prevTime = previous?.lastUpdated;
    final elapsedSeconds = (now != null && prevTime != null)
        ? now.difference(prevTime).inMilliseconds / 1000.0
        : 0.0;

    double? uploadSpeed;
    double? downloadSpeed;
    var uploadHistory = previous?.uploadSpeedHistory ?? const <NetworkSpeedPoint>[];
    var downloadHistory =
        previous?.downloadSpeedHistory ?? const <NetworkSpeedPoint>[];

    if (now != null && prevTime != null && elapsedSeconds >= 0.5) {
      if (snapshot.netBytesSent != null && previous?.netBytesSent != null) {
        if (snapshot.netBytesSent! >= previous!.netBytesSent!) {
          uploadSpeed =
              (snapshot.netBytesSent! - previous.netBytesSent!) / elapsedSeconds;
        } else {
          // 计数器重置（例如主机重启）时归零，避免保留旧速率或出现尖峰。
          uploadSpeed = 0.0;
        }
        uploadHistory = _appendSpeedPoint(
          uploadHistory,
          NetworkSpeedPoint(time: now, bytesPerSecond: uploadSpeed),
        );
      }
      if (snapshot.netBytesRecv != null && previous?.netBytesRecv != null) {
        if (snapshot.netBytesRecv! >= previous!.netBytesRecv!) {
          downloadSpeed =
              (snapshot.netBytesRecv! - previous.netBytesRecv!) / elapsedSeconds;
        } else {
          downloadSpeed = 0.0;
        }
        downloadHistory = _appendSpeedPoint(
          downloadHistory,
          NetworkSpeedPoint(time: now, bytesPerSecond: downloadSpeed),
        );
      }
    } else if (previous != null && elapsedSeconds < 0.5) {
      uploadSpeed = snapshot.netBytesSent != null ? previous.uploadSpeedBytesPerSec : null;
      downloadSpeed = snapshot.netBytesRecv != null ? previous.downloadSpeedBytesPerSec : null;
    }

    return DashboardData(
      systemInfo: systemInfo,
      metrics: metrics,
      cpuPercent: snapshot.cpuPercent,
      memoryPercent: memoryPercent,
      diskPercent: snapshot.diskPercent,
      load: snapshot.load1,
      load5: snapshot.load5,
      load15: snapshot.load15,
      loadUsagePercent: snapshot.loadUsagePercent,
      memoryUsage: memoryPercent != null
          ? '${memoryPercent.toStringAsFixed(1)}%'
          : (memoryUsed != null && memoryTotal != null
              ? '${formatBytes(memoryUsed, format: ByteSizeFormat.fixedGB)} / '
                  '${formatBytes(memoryTotal, format: ByteSizeFormat.fixedGB)}'
              : '--'),
      diskUsage: disk == null
          ? '--'
          : '${formatBytes(disk.used, format: ByteSizeFormat.fixedGB)} / '
              '${formatBytes(disk.total, format: ByteSizeFormat.fixedGB)}',
      uptime: uptime != null ? _formatUptime(uptime) : '--',
      uptimeSeconds: uptime,
      netBytesSent: snapshot.netBytesSent,
      netBytesRecv: snapshot.netBytesRecv,
      uploadSpeedBytesPerSec: uploadSpeed,
      downloadSpeedBytesPerSec: downloadSpeed,
      uploadSpeedHistory: uploadHistory,
      downloadSpeedHistory: downloadHistory,
      disks: snapshot.diskData,
      lastUpdated: now,
    );
  }

  List<NetworkSpeedPoint> _appendSpeedPoint(
    List<NetworkSpeedPoint> history,
    NetworkSpeedPoint point,
  ) {
    final next = [...history, point];
    if (next.length <= _maxSpeedHistoryPoints) {
      return List<NetworkSpeedPoint>.unmodifiable(next);
    }
    return List<NetworkSpeedPoint>.unmodifiable(
      next.sublist(next.length - _maxSpeedHistoryPoints),
    );
  }

  Future<({List<ProcessInfo> cpu, List<ProcessInfo> memory})>
      loadTopProcesses() async {
    final responses = await Future.wait([
      _repository.getTopCpuProcesses(),
      _repository.getTopMemoryProcesses(),
    ]);
    return (cpu: responses[0], memory: responses[1]);
  }

  Future<List<AppLauncherItem>> loadAppLaunchers() async {
    final items = await _repository.getAppLaunchers();
    return items
        .whereType<Map<String, dynamic>>()
        .map(AppLauncherItem.fromJson)
        .toList(growable: false);
  }

  Future<List<AppLauncherOption>> loadAppLauncherOptions() async {
    final items = await _repository.getAppLauncherOptions();
    return items
        .whereType<Map<String, dynamic>>()
        .map(AppLauncherOption.fromJson)
        .toList(growable: false);
  }

  Future<NodeInfo?> loadCurrentNode() async {
    final data = await _repository.getCurrentNode();
    if (data.isEmpty) return null;
    return NodeInfo.fromJson(data);
  }

  Future<void> updateAppLauncherShow({
    required String key,
    required bool show,
  }) {
    return _repository.updateAppLauncherShow(key: key, show: show);
  }

  Future<List<QuickJumpOption>> loadQuickOptions() async {
    final items = await _repository.getQuickOptions();
    return items
        .whereType<Map<String, dynamic>>()
        .map(QuickJumpOption.fromJson)
        .toList(growable: false);
  }

  Future<void> updateQuickChange(List<String> enabledKeys) {
    return _repository.updateQuickChange(enabledKeys);
  }

  Future<void> restartSystem() => _repository.runSystemCommand('system');

  Future<void> shutdownSystem() => _repository.runSystemCommand('shutdown');

  String _formatUptime(int seconds) {
    final days = seconds ~/ 86400;
    final hours = (seconds % 86400) ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;

    if (days > 0) return '$days天 $hours小时';
    if (hours > 0) return '$hours小时 $minutes分钟';
    return '$minutes分钟';
  }
}
